#!/usr/bin/env bash
# Cached disposable MariaDB fixture only; never target a persistent database.
set -euo pipefail
umask 077
cd "$(dirname "$0")/.."
wangroot="$(cd "${WANG_ROOT:-../wang}" && pwd)"
scratch=$(mktemp -d /tmp/wang-mysql-types.XXXXXX)
cid=""
cleanup() {
  if [[ -n "$cid" ]]; then docker --context kiri stop --time 3 "$cid" >/dev/null 2>&1 || true; fi
  rm -rf "$scratch"
}
trap cleanup EXIT HUP INT TERM
cp -c "$wangroot/target/debug/wang" "$scratch/wang"
"$scratch/wang" check integration/PreparedTypes.wang --ownership
"$scratch/wang" build-bin integration/PreparedTypes.wang --no-plugins -o "$scratch/native-types"
"$scratch/wang" check integration/PreparedSelect.wang --ownership
"$scratch/wang" build-bin integration/PreparedSelect.wang --no-plugins -o "$scratch/native-select"
secret=$(openssl rand -hex 24)
# Only already cached ARM64 MariaDB; root credentials are synthetic/disposable.
cid=$(docker --context kiri run --rm --pull never -d --platform linux/arm64 --memory 384m --cpus 1 --pids-limit 128 \
  --label wang.fixture=prepared-types --publish 127.0.0.1::3306 \
  -e "MARIADB_ROOT_PASSWORD=$secret" -e MARIADB_DATABASE=wang mariadb:11 \
  --innodb-buffer-pool-size=32M --max-connections=12 --skip-name-resolve)
[[ $(docker --context kiri inspect --format '{{index .Config.Labels "wang.fixture"}}' "$cid") == prepared-types ]]
ready=false
for _ in $(seq 1 120); do
  if docker --context kiri exec -e MYSQL_PWD="$secret" "$cid" mariadb-admin -uroot -h127.0.0.1 ping --silent >/dev/null 2>&1; then ready=true; break; fi
  sleep 0.25
done
[[ "$ready" == true ]] || { echo 'disposable MariaDB failed to become ready' >&2; exit 1; }
endpoint=$(docker --context kiri port "$cid" 3306/tcp)
[[ "$endpoint" =~ ^127\.0\.0\.1:([0-9]+)$ ]] || { echo 'unexpected fixture forwarding' >&2; exit 1; }
port="${BASH_REMATCH[1]}"
docker --context kiri exec "$cid" mariadb --version | head -1
"$scratch/wang" run integration/PreparedTypes.wang -- "$port" "$secret"
"$scratch/native-types/wang-mysql" "$port" "$secret"
"$scratch/wang" run integration/PreparedSelect.wang -- "$port" "$secret"
"$scratch/native-select/wang-mysql" "$port" "$secret"
shasum -a 256 "$scratch/wang"
docker --context kiri stop --time 3 "$cid" >/dev/null
if docker --context kiri inspect "$cid" >/dev/null 2>&1; then echo 'fixture container cleanup not verified' >&2; exit 1; fi
cid=""
echo 'MariaDB disposable prepared types fixture removed'
