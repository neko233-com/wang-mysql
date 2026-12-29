// Independent synthetic Oracle MySQL protocol-10 caching_sha2_password peer.
// The fixture verifies wire sequence and sha256 independently; no live MySQL claim.
package main

import (
	"bytes"
	"context"
	"crypto/sha256"
	"crypto/tls"
	"encoding/hex"
	"fmt"
	"io"
	"net"
	"os"
	"os/exec"
	"time"
)

var nonce = []byte{1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20}
var nonce2 = []byte{21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40}

func fromHex(s string) []byte {
	b, e := hex.DecodeString(s)
	if e != nil {
		panic(e)
	}
	return b
}
func packet(c io.Writer, seq byte, p []byte) error {
	n := len(p)
	if n > 8192 {
		return fmt.Errorf("fixture payload cap")
	}
	var data = []byte{byte(n), byte(n >> 8), byte(n >> 16), seq}
	data = append(data, p...)
	_, e := c.Write(data)
	return e
}
func read(c io.Reader, seq byte) ([]byte, error) {
	h := make([]byte, 4)
	if _, e := io.ReadFull(c, h); e != nil {
		return nil, e
	}
	n := int(h[0]) + (int(h[1]) << 8) + (int(h[2]) << 16)
	if n > 8192 || h[3] != seq {
		return nil, fmt.Errorf("bad packet size/sequence")
	}
	data := make([]byte, n)
	_, e := io.ReadFull(c, data)
	return data, e
}
func greeting(mode string) []byte {
	p := append([]byte{10}, []byte("8.4.5")...)
	p = append(p, 0, 1, 0, 0, 0)
	p = append(p, nonce[:8]...)
	p = append(p, 0)
	if mode == "no_tls" {
		p = append(p, 0x0d, 0xa2)
	} else {
		p = append(p, 0x0d, 0xaa)
	}
	p = append(p, 0x2d, 2, 0, 8, 0)
	if mode == "malformed_greeting" {
		p = append(p, 16)
	} else {
		p = append(p, 21)
	}
	p = append(p, make([]byte, 10)...)
	p = append(p, nonce[8:]...)
	p = append(p, 0)
	if mode == "wrong_plugin" {
		p = append(p, []byte("mysql_native_password")...)
	} else {
		p = append(p, []byte("caching_sha2_password")...)
	}
	return append(p, 0)
}
func prefix() []byte { return append(fromHex("0daa0800000010002d"), make([]byte, 23)...) }
func challenge(password string, random []byte) []byte {
	if password == "" {
		return nil
	}
	a := sha256.Sum256([]byte(password))
	b := sha256.Sum256(a[:])
	c := sha256.Sum256(append(b[:], random...))
	out := make([]byte, 32)
	for i := range out {
		out[i] = a[i] ^ c[i]
	}
	return out
}
func response(password string) []byte {
	out := prefix()
	out = append(out, []byte("fixture")...)
	out = append(out, 0)
	proof := challenge(password, nonce)
	out = append(out, byte(len(proof)))
	out = append(out, proof...)
	out = append(out, []byte("wang")...)
	out = append(out, 0)
	out = append(out, []byte("caching_sha2_password")...)
	return append(out, 0)
}
func closeOnly(c net.Conn) error {
	_ = c.SetReadDeadline(time.Now().Add(400 * time.Millisecond))
	var b [1]byte
	n, e := c.Read(b[:])
	if n != 0 || e == nil {
		return fmt.Errorf("unexpected additional client bytes")
	}
	if v, ok := e.(net.Error); ok && v.Timeout() {
		return fmt.Errorf("client failed to close promptly")
	}
	return nil
}
func peer(raw *net.TCPConn, cfg *tls.Config, mode string) error {
	defer raw.Close()
	_ = raw.SetDeadline(time.Now().Add(4 * time.Second))
	if e := packet(raw, 0, greeting(mode)); e != nil {
		return e
	}
	if mode == "no_tls" || mode == "wrong_plugin" || mode == "malformed_greeting" || mode == "plaintext" {
		return closeOnly(raw)
	}
	ssl, e := read(raw, 1)
	if e != nil || !bytes.Equal(ssl, prefix()) {
		return fmt.Errorf("invalid SSLRequest or plaintext credential")
	}
	conn := tls.Server(raw, cfg)
	e = conn.Handshake()
	if mode == "wrong_ca" || mode == "wrong_name" {
		if e != nil {
			return nil
		}
		return fmt.Errorf("unexpected verified handshake")
	}
	if e != nil {
		return e
	}
	if conn.ConnectionState().Version != tls.VersionTLS13 || conn.ConnectionState().NegotiatedProtocol != "" {
		return fmt.Errorf("raw TLS mismatch")
	}
	actual, e := read(conn, 2)
	if e != nil {
		return e
	}
	password := "secret"
	if mode == "empty" {
		password = ""
	}
	if mode == "wrong_password" {
		password = "wrong-secret"
	}
	if !bytes.Equal(actual, response(password)) {
		return fmt.Errorf("exact handshake challenge mismatch")
	}
	ok := fromHex("00000002000000")
	fail := fromHex("ff1504")
	fail = append(fail, []byte("#28000denied")...)
	send := func(seq byte, p []byte) error { return packet(conn, seq, p) }
	switch mode {
	case "fast":
		if e = send(3, []byte{1, 3}); e != nil {
			return e
		}
		e = send(4, ok)
	case "direct_ok", "empty":
		e = send(3, ok)
	case "full", "repeat_full":
		if e = send(3, []byte{1, 4}); e != nil {
			return e
		}
		full, e := read(conn, 4)
		if e != nil || !bytes.Equal(full, append([]byte("secret"), 0)) {
			return fmt.Errorf("invalid full auth password framing")
		}
		if mode == "repeat_full" {
			if e = send(5, []byte{1, 4}); e != nil {
				return e
			}
			return closeOnly(conn)
		}
		e = send(5, ok)
	case "switch":
		sw := append([]byte{0xfe}, []byte("caching_sha2_password")...)
		sw = append(sw, 0)
		sw = append(sw, nonce2...)
		sw = append(sw, 0)
		if e = send(3, sw); e != nil {
			return e
		}
		p, e := read(conn, 4)
		if e != nil || !bytes.Equal(p, challenge("secret", nonce2)) {
			return fmt.Errorf("invalid switched challenge")
		}
		if e = send(5, []byte{1, 3}); e != nil {
			return e
		}
		e = send(6, ok)
	case "denied", "wrong_password":
		if e = send(3, fail); e != nil {
			return e
		}
		return closeOnly(conn)
	case "downgrade":
		sw := append([]byte{0xfe}, []byte("mysql_native_password")...)
		sw = append(sw, 0)
		sw = append(sw, nonce2...)
		sw = append(sw, 0)
		if e = send(3, sw); e != nil {
			return e
		}
		return closeOnly(conn)
	case "unknown_more":
		if e = send(3, []byte{1, 5}); e != nil {
			return e
		}
		return closeOnly(conn)
	case "oversized_more":
		if e = send(3, []byte{1, 4, 0}); e != nil {
			return e
		}
		return closeOnly(conn)
	case "fast_then_full":
		if e = send(3, []byte{1, 3}); e != nil {
			return e
		}
		if e = send(4, []byte{1, 4}); e != nil {
			return e
		}
		return closeOnly(conn)
	case "wrong_sequence":
		if e = send(4, []byte{1, 3}); e != nil {
			return e
		}
		return closeOnly(conn)
	case "timeout":
		time.Sleep(300 * time.Millisecond)
		return closeOnly(conn)
	default:
		return fmt.Errorf("unknown fixture mode")
	}
	if e != nil {
		return e
	}
	begin, e := read(conn, 0)
	if e != nil || !bytes.Equal(begin, append([]byte{3}, []byte("START TRANSACTION")...)) {
		return fmt.Errorf("post-auth BEGIN mismatch")
	}
	if e = send(1, fromHex("00000003000000")); e != nil {
		return e
	}
	commit, e := read(conn, 0)
	if e != nil || !bytes.Equal(commit, append([]byte{3}, []byte("COMMIT")...)) {
		return fmt.Errorf("post-auth COMMIT mismatch")
	}
	if e = send(1, ok); e != nil {
		return e
	}
	return closeOnly(conn)
}
func run(bin, mode string, cfg *tls.Config) error {
	listener, e := net.ListenTCP("tcp4", &net.TCPAddr{IP: net.IPv4(127, 0, 0, 1)})
	if e != nil {
		return e
	}
	defer listener.Close()
	noDial := mode == "invalid_options"
	_ = listener.SetDeadline(time.Now().Add(4 * time.Second))
	if noDial {
		_ = listener.SetDeadline(time.Now().Add(300 * time.Millisecond))
	}
	done := make(chan error, 1)
	go func() {
		c, e := listener.AcceptTCP()
		if noDial {
			if e == nil {
				c.Close()
				done <- fmt.Errorf("invalid options dialed")
			} else if v, ok := e.(net.Error); ok && v.Timeout() {
				done <- nil
			} else {
				done <- e
			}
			return
		}
		if e != nil {
			done <- e
			return
		}
		if e = peer(c, cfg, mode); e != nil {
			done <- e
			return
		}
		_ = listener.SetDeadline(time.Now().Add(80 * time.Millisecond))
		c, e = listener.AcceptTCP()
		if e == nil {
			c.Close()
			done <- fmt.Errorf("unexpected reconnect/replay")
			return
		}
		if v, ok := e.(net.Error); !ok || !v.Timeout() {
			done <- e
			return
		}
		done <- nil
	}()
	ca := "/bench/ca.der"
	if mode == "wrong_ca" {
		ca = "/bench/wrong.der"
	}
	ctx, cancel := context.WithTimeout(context.Background(), 6*time.Second)
	defer cancel()
	cmd := exec.CommandContext(ctx, bin, mode, listener.Addr().String(), ca)
	output, e := cmd.CombinedOutput()
	if e != nil {
		return fmt.Errorf("client %s failed: %v", mode, e)
	}
	if string(output) != "PASS "+mode+"\n" {
		return fmt.Errorf("unexpected receipt %s", mode)
	}
	if e = <-done; e != nil {
		return fmt.Errorf("%s: %w", mode, e)
	}
	fmt.Println(mode, "PASS")
	return nil
}
func main() {
	if len(os.Args) != 2 {
		panic("client argument")
	}
	cert, e := tls.LoadX509KeyPair("/bench/server.pem", "/bench/server.key")
	if e != nil {
		panic(e)
	}
	cfg := &tls.Config{Certificates: []tls.Certificate{cert}, MinVersion: tls.VersionTLS13, MaxVersion: tls.VersionTLS13}
	for _, mode := range []string{"fast", "full", "switch", "empty", "direct_ok", "wrong_ca", "wrong_name", "wrong_plugin", "no_tls", "malformed_greeting", "plaintext", "invalid_options", "denied", "wrong_password", "downgrade", "unknown_more", "repeat_full", "fast_then_full", "wrong_sequence", "oversized_more", "timeout"} {
		if e = run(os.Args[1], mode, cfg); e != nil {
			panic(e)
		}
	}
}
