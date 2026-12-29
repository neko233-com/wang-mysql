#!/usr/bin/env bash
# Exact public cold-lock + actual stock0 isolated TLS-only MariaDB gate.
set -euo pipefail
umask 077
cd "$(dirname "$0")/.."
package_root="$PWD"
pin="${1:-}"
[[ "$pin" =~ ^[0-9a-f]{40}$ && "${CWANG-}" == 0 && -z "${WANG_TLS_STATIC_ARCHIVE-}" && -z "${WANG_TLS_UNWIND_ARCHIVE-}" ]] || { echo "need explicit CWANG=0, no external TLS archives, reviewed source pin" >&2; exit 2; }
compiler="$(command -v "${WANG_GATE_COMPILER:-wang}")"; [[ "$compiler" == /* && -x "$compiler" ]]
scratch=$(mktemp -d /tmp/wang-mysql-tls-gate.XXXXXX)
cid=""; client_cid="$scratch/client.cid"
cleanup() {
 if [[ -s "$client_cid" ]]; then local c; c=$(cat "$client_cid"); if [[ $(docker --context kiri inspect --format '{{index .Config.Labels "wang.fixture"}}' "$c" 2>/dev/null||true) == mysql-tls-raw-client ]];then docker --context kiri rm -f "$c" >/dev/null 2>&1 || true;fi; fi
 if [[ -n "$cid" && $(docker --context kiri inspect --format '{{index .Config.Labels "wang.fixture"}}' "$cid" 2>/dev/null||true) == mysql-tls-raw ]]; then docker --context kiri stop --time 3 "$cid" >/dev/null 2>&1 || true; fi
 rm -rf "$scratch"
}
trap cleanup EXIT HUP INT TERM
export WANG_HOME="$scratch/cache" GIT_ALLOW_PROTOCOL=https GIT_TERMINAL_PROMPT=0
mkdir "$scratch/app" "$scratch/run" "$scratch/dbcert" "$scratch/home" "$scratch/git-only"
ln -s "$(command -v git)" "$scratch/git-only/git"
git -C "$package_root" show "$pin:tls/tests/NativeGate.wang" > "$scratch/app/Main.wang"
cat > "$scratch/app/wang.toml" <<'MANIFEST'
[package]
name = "wang-mysql-tls-gate"
version = "0.1.0"
entry = "Main.wang"
[dependencies]
mysql = { git = "https://github.com/neko233-com/wang-mysql", branch = "main" }
mysql_tls = { git_package = { origin = "https://github.com/neko233-com/wang-mysql", branch = "main", subdir = "tls" } }
MANIFEST
cd "$scratch/app"
CWANG=0 HOME="$scratch/home" GIT_CONFIG_NOSYSTEM=1 "$compiler" get . --install mysql_tls --commit "$pin" --reachable
python3 -B -c 'import sys,tomllib; d=tomllib.load(open("wang.lock","rb")); rows={r["name"]:r for r in d["packages"]}; assert d["version"]==3 and set(rows)=={"mysql","mysql_tls"} and rows["mysql_tls"]["subdir"]=="tls" and all(r["commit"]==sys.argv[1] and r["git"]=="https://github.com/neko233-com/wang-mysql" for r in rows.values()); print("exact cold same-snapshot mysql+tls v3 lock",sys.argv[1])' "$pin"
before=$(shasum -a256 wang.lock|cut -d' ' -f1); export GIT_ALLOW_PROTOCOL=none
env -i CWANG=0 PATH="$scratch/git-only" HOME="$scratch/home" WANG_HOME="$scratch/cache" GIT_ALLOW_PROTOCOL=none GIT_CONFIG_NOSYSTEM=1 GIT_TERMINAL_PROMPT=0 "$compiler" check . --ownership
env -i CWANG=0 PATH="$scratch/git-only" HOME="$scratch/home" WANG_HOME="$scratch/cache" GIT_ALLOW_PROTOCOL=none GIT_CONFIG_NOSYSTEM=1 GIT_TERMINAL_PROMPT=0 "$compiler" build-bin . --backend native --no-plugins --target x86_64-unknown-linux-musl -o "$scratch/run"
file "$scratch/run/wang-mysql-tls-gate" | grep 'statically linked'
shasum -a256 "$compiler" "$scratch/run/wang-mysql-tls-gate"
[[ "$before" == $(shasum -a256 wang.lock|cut -d' ' -f1) ]]; echo "OFFLINE_LOCK_SHA256 $before"
if [[ "${WANG_GATE_COMPILE_ONLY:-0}" == 1 ]];then exit 0;fi
cd "$scratch"
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -days 1 -sha256 -subj '/CN=Ephemeral MySQL TLS Gate CA' -addext 'basicConstraints=critical,CA:TRUE' -addext 'keyUsage=critical,keyCertSign,cRLSign' -keyout ca.key -out dbcert/ca.pem >/dev/null 2>&1
openssl req -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -subj '/CN=localhost' -keyout dbcert/server.key -out server.csr >/dev/null 2>&1
printf 'basicConstraints=critical,CA:FALSE\nkeyUsage=critical,digitalSignature\nextendedKeyUsage=serverAuth\nsubjectAltName=DNS:localhost,IP:127.0.0.1\n' > server.ext
openssl x509 -req -in server.csr -CA dbcert/ca.pem -CAkey ca.key -set_serial 1 -days 1 -sha256 -extfile server.ext -out dbcert/server.pem >/dev/null 2>&1
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -days 1 -sha256 -subj '/CN=Untrusted MySQL TLS CA' -addext 'basicConstraints=critical,CA:TRUE' -addext 'keyUsage=critical,keyCertSign,cRLSign' -keyout bad.key -out bad.pem >/dev/null 2>&1
openssl x509 -in dbcert/ca.pem -outform DER -out run/ca.der
openssl x509 -in bad.pem -outform DER -out run/untrusted.der
rm ca.key bad.key bad.pem server.csr server.ext
# Synthetic ephemeral server key inside owner-only scratch; the DB runtime's
# unprivileged mysql user must be able to read the mounted copy. Client mount
# contains only public CA files and the client binary, never the server key.
chmod 755 dbcert; chmod 644 dbcert/*
secret=$(openssl rand -hex 24); root_secret=$(openssl rand -hex 24)
[[ -z "$(docker --context kiri ps -q)" ]]; sleep 2; [[ -z "$(docker --context kiri ps -q)" ]]
[[ $(docker --context kiri image inspect mariadb:11 --format '{{.Architecture}} {{.Id}}') == 'arm64 sha256:62d42ac4884972da6934b96c5e106849f39ce141df1bdbf1b7fb594343d733f8' ]]
cid=$(docker --context kiri run --rm --pull never -d --platform linux/arm64 --memory 384m --cpus 1 --pids-limit 128 --network none \
 --label wang.fixture=mysql-tls-raw -e "MARIADB_ROOT_PASSWORD=$root_secret" -e MARIADB_DATABASE=wang -e MARIADB_USER=fixture -e "MARIADB_PASSWORD=$secret" \
 --mount type=bind,src="$scratch/dbcert",dst=/tls,readonly mariadb:11 \
 --innodb-buffer-pool-size=32M --max-connections=12 --skip-name-resolve --ssl-ca=/tls/ca.pem --ssl-cert=/tls/server.pem --ssl-key=/tls/server.key --require-secure-transport=ON --tls-version=TLSv1.3)
[[ $(docker --context kiri inspect --format '{{index .Config.Labels "wang.fixture"}}' "$cid") == mysql-tls-raw ]]
ready=false
for _ in $(seq 1 120); do
 if docker --context kiri exec -e MYSQL_PWD="$secret" "$cid" mariadb -ufixture -h127.0.0.1 --ssl-ca=/tls/ca.pem --ssl-verify-server-cert wang -Nse 'SELECT 1' 2>/dev/null | grep -qx 1; then ready=true; break; fi
 sleep .25
done
[[ "$ready" == true ]] || { echo 'disposable MariaDB TLS readiness failed' >&2; exit 1; }
if docker --context kiri exec -e MYSQL_PWD="$secret" "$cid" mariadb -ufixture -h127.0.0.1 --skip-ssl wang -Nse 'SELECT 1' >/dev/null 2>&1; then echo 'plaintext incorrectly accepted' >&2; exit 1; fi
docker --context kiri exec -e MYSQL_PWD="$root_secret" "$cid" mariadb -uroot wang -Nse "CREATE TABLE secure_fixture(id BIGINT PRIMARY KEY, price DECIMAL(5,2), payload BLOB, name TEXT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci) ENGINE=InnoDB"
docker --context kiri exec "$cid" mariadb --version | head -1
docker --context kiri run --rm --pull never --cidfile "$client_cid" --platform linux/amd64 --label wang.fixture=mysql-tls-raw-client --memory 128m --cpus 1 --pids-limit 128 --network "container:$cid" \
 --mount type=bind,src="$scratch/run",dst=/proof,readonly --workdir /proof --entrypoint /proof/wang-mysql-tls-gate blackengine-kiri-linux:local "127.0.0.1:3306" "$secret" ca.der untrusted.der
actual=$(docker --context kiri exec -e MYSQL_PWD="$root_secret" "$cid" mariadb -uroot wang -Nse "SELECT CONCAT(COUNT(*),':',MAX(CAST(price AS CHAR)),':',MAX(HEX(payload))) FROM secure_fixture")
[[ "$actual" == '1:123.40:00FF78' ]]
docker --context kiri stop --time 3 "$cid" >/dev/null
if docker --context kiri inspect "$cid" >/dev/null 2>&1; then exit 1; fi
cid=""
echo 'Actual TLS-only MariaDB independent committed row and owned private loopback container cleanup verified'
