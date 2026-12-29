#!/usr/bin/env bash
# Exact public same-snapshot root+TLS child; official stock0 independent SHA2 protocol gate.
set -euo pipefail
umask 077
cd "$(dirname "$0")/.."; root="$PWD"; pin="${1:-}"
[[ "$pin" =~ ^[0-9a-f]{40}$ && "${CWANG-}" == 0 && -z "${WANG_TLS_STATIC_ARCHIVE-}" && -z "${WANG_TLS_UNWIND_ARCHIVE-}" ]] || { echo 'need explicit CWANG=0, no external TLS archives, reviewed source pin' >&2; exit 2; }
compiler="$(command -v "${WANG_GATE_COMPILER:-wang}")";[[ "$compiler" == /* && -x "$compiler" ]]; scratch=$(mktemp -d /tmp/wang-mysql-sha2.XXXXXX); client_cid="$scratch/client.cid"; cleanup(){ if [[ -s "$client_cid" ]];then local c; c=$(cat "$client_cid"); if [[ $(docker --context kiri inspect --format '{{index .Config.Labels "wang.fixture"}}' "$c" 2>/dev/null||true) == mysql-sha2 ]];then docker --context kiri rm -f "$c" >/dev/null 2>&1||true;fi;fi;rm -rf -- "$scratch"; }; trap cleanup EXIT HUP INT TERM
export WANG_HOME="$scratch/cache" GIT_ALLOW_PROTOCOL=https GIT_TERMINAL_PROMPT=0
mkdir "$scratch/app" "$scratch/home" "$scratch/git-only"; ln -s "$(command -v git)" "$scratch/git-only/git"; cd "$scratch/app"; git -C "$root" show "$pin:tls/tests/CachingSha2Gate.wang" > Main.wang; git -C "$root" show "$pin:tls/tests/CachingSha2Gate.go" > "$scratch/CachingSha2Gate.go"
cat > wang.toml <<'MANIFEST'
[package]
name = "wang-mysql-sha2-gate"
version = "0.1.0"
entry = "Main.wang"
[dependencies]
mysql = { git = "https://github.com/neko233-com/wang-mysql", branch = "main" }
mysql_tls = { git_package = { origin = "https://github.com/neko233-com/wang-mysql", branch = "main", subdir = "tls" } }
MANIFEST
CWANG=0 HOME="$scratch/home" GIT_CONFIG_NOSYSTEM=1 "$compiler" get . --install mysql_tls --commit "$pin" --reachable
python3 -B -c 'import sys,tomllib; d=tomllib.load(open("wang.lock","rb")); rows={r["name"]:r for r in d["packages"]};assert d["version"]==3 and set(rows)=={"mysql","mysql_tls"} and rows["mysql_tls"]["subdir"]=="tls" and all(r["commit"]==sys.argv[1] and r["git"]=="https://github.com/neko233-com/wang-mysql" for r in rows.values());print("exact cold same-snapshot MySQL root+TLS")' "$pin"
before=$(shasum -a256 wang.lock|cut -d' ' -f1); export GIT_ALLOW_PROTOCOL=none
env -i CWANG=0 PATH="$scratch/git-only" HOME="$scratch/home" WANG_HOME="$scratch/cache" GIT_ALLOW_PROTOCOL=none GIT_CONFIG_NOSYSTEM=1 GIT_TERMINAL_PROMPT=0 "$compiler" check . --ownership
if [[ "${WANG_GATE_CHECK_ONLY:-0}" != 1 ]]; then
 mkdir -p "$scratch/run/client"; env -i CWANG=0 PATH="$scratch/git-only" HOME="$scratch/home" WANG_HOME="$scratch/cache" GIT_ALLOW_PROTOCOL=none GIT_CONFIG_NOSYSTEM=1 GIT_TERMINAL_PROMPT=0 "$compiler" build-bin . --backend native --no-plugins --target x86_64-unknown-linux-musl -o "$scratch/run/client"; file "$scratch/run/client/wang-mysql-sha2-gate" | grep "statically linked"; shasum -a256 "$compiler" "$scratch/run/client/wang-mysql-sha2-gate"
 if [[ "${WANG_GATE_COMPILE_ONLY:-0}" == 1 ]];then [[ "$before" == $(shasum -a256 wang.lock|cut -d' ' -f1) ]]; echo "OFFLINE_LOCK_SHA256 $before";exit 0;fi
 GOOS=linux GOARCH=amd64 CGO_ENABLED=0 GOTOOLCHAIN=local go build -o "$scratch/run/sha2-gate" "$scratch/CachingSha2Gate.go"
 (
 cd "$scratch/run"
 openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -days 1 -sha256 -subj '/CN=Ephemeral MySQL SHA2 TLS CA' -addext 'basicConstraints=critical,CA:TRUE' -addext 'keyUsage=critical,keyCertSign,cRLSign' -keyout ca.key -out ca.pem >/dev/null 2>&1
 openssl req -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -subj '/CN=localhost' -keyout server.key -out server.csr >/dev/null 2>&1
 printf 'basicConstraints=critical,CA:FALSE\nkeyUsage=critical,digitalSignature\nextendedKeyUsage=serverAuth\nsubjectAltName=DNS:localhost,IP:127.0.0.1\n' > server.ext
 openssl x509 -req -in server.csr -CA ca.pem -CAkey ca.key -set_serial 1 -days 1 -sha256 -extfile server.ext -out server.pem >/dev/null 2>&1
 openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -days 1 -sha256 -subj '/CN=Ephemeral Wrong CA' -addext 'basicConstraints=critical,CA:TRUE' -addext 'keyUsage=critical,keyCertSign,cRLSign' -keyout wrong.key -out wrong.pem >/dev/null 2>&1
 openssl x509 -in ca.pem -outform DER -out ca.der; openssl x509 -in wrong.pem -outform DER -out wrong.der; rm ca.key ca.pem wrong.key wrong.pem server.csr server.ext
 # No Oracle server, external network, or existing DB. Idle Kiri only.
 [[ -z "$(docker --context kiri ps -q)" ]]; sleep 2; [[ -z "$(docker --context kiri ps -q)" ]]
 [[ $(docker --context kiri image inspect ubuntu:24.04 --format '{{.Id}} {{.Architecture}}') == 'sha256:6226d003cc97b3276d3822186efd8a17356b0c186e7210dd1fd8fc71d2ec1969 amd64' ]]
 docker --context kiri run --rm --pull never --cidfile "$client_cid" --platform linux/amd64 --network none --memory 256m --cpus 1 --pids-limit 128 --label wang.fixture=mysql-sha2 --mount type=bind,src="$scratch/run",dst=/bench,readonly --workdir /bench ubuntu:24.04 timeout -k 3s 45s /bench/sha2-gate /bench/client/wang-mysql-sha2-gate
 )
fi
[[ "$before" == $(shasum -a256 wang.lock|cut -d' ' -f1) ]]; echo "OFFLINE_LOCK_SHA256 $before"
