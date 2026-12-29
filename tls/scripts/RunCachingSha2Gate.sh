#!/usr/bin/env bash
# Exact public same-snapshot root+TLS child; synthetic independent SHA2 protocol gate.
set -euo pipefail
umask 077
cd "$(dirname "$0")/.."; root="$PWD"; pin="${1:-}"
[[ "$pin" =~ ^[0-9a-f]{40}$ ]] || { echo 'usage: RunCachingSha2Gate.sh <reviewed exact public source>' >&2; exit 2; }
compiler="${WANG_GATE_COMPILER:-wang}"; scratch=$(mktemp -d /tmp/wang-mysql-sha2.XXXXXX); trap 'rm -rf -- "$scratch"' EXIT HUP INT TERM
export WANG_HOME="$scratch/home" GIT_ALLOW_PROTOCOL=https
mkdir "$scratch/app"; cd "$scratch/app"; cp "$root/tests/CachingSha2Gate.wang" Main.wang
cat > wang.toml <<'MANIFEST'
[package]
name = "wang-mysql-sha2-gate"
version = "0.1.0"
entry = "Main.wang"
[dependencies]
mysql = { git = "https://github.com/neko233-com/wang-mysql", branch = "main" }
mysql_tls = { git_package = { origin = "https://github.com/neko233-com/wang-mysql", branch = "main", subdir = "tls" } }
MANIFEST
"$compiler" get . --install mysql_tls --commit "$pin" --reachable
python3 -B -c 'import sys,tomllib; d=tomllib.load(open("wang.lock","rb")); rows={r["name"]:r for r in d["packages"]};assert d["version"]==3 and set(rows)=={"mysql","mysql_tls"} and rows["mysql_tls"]["subdir"]=="tls" and all(r["commit"]==sys.argv[1] and r["git"]=="https://github.com/neko233-com/wang-mysql" for r in rows.values());print("exact cold same-snapshot MySQL root+TLS")' "$pin"
before=$(shasum -a256 wang.lock|cut -d' ' -f1); export GIT_ALLOW_PROTOCOL=none
"$compiler" check . --ownership
if [[ "${WANG_GATE_CHECK_ONLY:-0}" != 1 ]]; then
 : "${WANG_TLS_STATIC_ARCHIVE:?Supply reviewed explicit native TLS static archive}"
 export WANG_TLS_UNWIND_ARCHIVE="${WANG_TLS_UNWIND_ARCHIVE:-$(rustc --print target-libdir --target x86_64-unknown-linux-musl)/self-contained/libunwind.a}"
 mkdir -p "$scratch/run/client"; "$compiler" build-bin . --backend native --no-plugins --target x86_64-unknown-linux-musl -o "$scratch/run/client"; file "$scratch/run/client/wang-mysql-sha2-gate"; shasum -a256 "$scratch/run/client/wang-mysql-sha2-gate" "$WANG_TLS_STATIC_ARCHIVE"
 GOOS=linux GOARCH=amd64 CGO_ENABLED=0 GOTOOLCHAIN=local go build -o "$scratch/run/sha2-gate" "$root/tests/CachingSha2Gate.go"
 (
 cd "$scratch/run"
 openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -days 1 -sha256 -subj '/CN=Ephemeral MySQL SHA2 TLS CA' -addext 'basicConstraints=critical,CA:TRUE' -addext 'keyUsage=critical,keyCertSign,cRLSign' -keyout ca.key -out ca.pem >/dev/null 2>&1
 openssl req -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -subj '/CN=localhost' -keyout server.key -out server.csr >/dev/null 2>&1
 printf 'basicConstraints=critical,CA:FALSE\nkeyUsage=critical,digitalSignature\nextendedKeyUsage=serverAuth\nsubjectAltName=DNS:localhost,IP:127.0.0.1\n' > server.ext
 openssl x509 -req -in server.csr -CA ca.pem -CAkey ca.key -set_serial 1 -days 1 -sha256 -extfile server.ext -out server.pem >/dev/null 2>&1
 openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -days 1 -sha256 -subj '/CN=Ephemeral Wrong CA' -addext 'basicConstraints=critical,CA:TRUE' -addext 'keyUsage=critical,keyCertSign,cRLSign' -keyout wrong.key -out wrong.pem >/dev/null 2>&1
 openssl x509 -in ca.pem -outform DER -out ca.der; openssl x509 -in wrong.pem -outform DER -out wrong.der; rm ca.key ca.pem wrong.key wrong.pem server.csr server.ext
 # No Oracle server, external network, or existing DB. Idle Kiri only.
 docker --context kiri run --rm --pull never --platform linux/amd64 --network none --memory 256m --cpus 1 --pids-limit 128 --label wang.fixture=mysql-sha2 --mount type=bind,src="$scratch/run",dst=/bench,readonly --workdir /bench ubuntu:24.04 timeout -k 3s 45s /bench/sha2-gate /bench/client/wang-mysql-sha2-gate
 )
fi
[[ "$before" == $(shasum -a256 wang.lock|cut -d' ' -f1) ]]; echo "OFFLINE_LOCK_SHA256 $before"
