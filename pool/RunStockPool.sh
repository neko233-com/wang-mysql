#!/usr/bin/env bash
# Explicit stock0 Linux amd64 guest client on matching cached ARM64 MariaDB,
# private shared loopback namespace (no host port/network external access).
set -euo pipefail
umask 077
cd "$(dirname "$0")/..";root="$PWD";compiler="${WANG_GATE_COMPILER:-wang}";pin="${1:-local}"
[[ "$pin" == local || "$pin" =~ ^[0-9a-f]{40}$ ]]||{ echo 'usage: RunStockPool.sh local|<reviewed public root+pool commit>' >&2;exit 2; }
scratch=$(mktemp -d /tmp/wang-mysql-stock-pool.XXXXXX);cid="";client_cid="$scratch/client.cid"
cleanup(){ if [[ -s "$client_cid" ]];then docker --context kiri rm -f "$(cat "$client_cid")" >/dev/null 2>&1||true;fi;if [[ -n "$cid" ]]&&[[ $(docker --context kiri inspect --format '{{index .Config.Labels "wang.fixture"}}' "$cid" 2>/dev/null||true) == mysql-stock-pool ]];then docker --context kiri stop --time 3 "$cid" >/dev/null 2>&1||true;fi;rm -rf -- "$scratch"; }
trap cleanup EXIT HUP INT TERM
mkdir "$scratch/app" "$scratch/run" "$scratch/empty-path"
unset WANG_TLS_STATIC_ARCHIVE WANG_TLS_UNWIND_ARCHIVE
if [[ "$pin" == local ]];then
 cp src/Lib.wang "$scratch/app/Mysql.wang";sed 's/^import Mysql;/import "Mysql.wang" as Mysql;/' pool/src/Lib.wang > "$scratch/app/Pool.wang"
 sed -e 's/^import Mysql;/import "Mysql.wang" as Mysql;/' -e 's/^import MysqlPool;/import "Pool.wang" as MysqlPool;/' pool/integration/PoolSession.wang > "$scratch/app/Main.wang"
 CWANG=0 "$compiler" check "$scratch/app/Main.wang" --ownership
 env PATH="$scratch/empty-path" CWANG=0 "$compiler" build-bin "$scratch/app/Main.wang" --backend native --no-plugins --target linux -o "$scratch/run"
else
 cd "$scratch/app";export WANG_HOME="$scratch/cache"
 git -C "$root" show "$pin:pool/integration/PoolSession.wang" > Main.wang
 cat > wang.toml <<'MANIFEST'
[package]
name = "wang-mysql-stock-pool-gate"
version = "0.1.0"
entry = "Main.wang"
[dependencies]
Mysql = { git = "https://github.com/neko233-com/wang-mysql", branch = "main" }
MysqlPool = { git_package = { origin = "https://github.com/neko233-com/wang-mysql", branch = "main", subdir = "pool" } }
MANIFEST
 CWANG=0 "$compiler" get . --install Mysql --commit "$pin" --install MysqlPool --commit "$pin" --reachable
 python3 -B -c 'import sys,tomllib;d=tomllib.load(open("wang.lock","rb"));r={x["name"]:x for x in d["packages"]};assert d["version"]==3 and set(r)=={"Mysql","MysqlPool"} and all(x["git"]=="https://github.com/neko233-com/wang-mysql" and x["commit"]==sys.argv[1] for x in r.values()) and not r["Mysql"].get("subdir") and r["MysqlPool"]["subdir"]=="pool";print("exact root+pool two-row v3 lock")' "$pin"
 before=$(shasum -a256 wang.lock|cut -d' ' -f1);export GIT_ALLOW_PROTOCOL=none
 CWANG=0 "$compiler" check . --ownership;CWANG=0 "$compiler" build-bin . --backend native --no-plugins --target linux -o "$scratch/run";mv "$scratch/run/wang-mysql-stock-pool-gate" "$scratch/run/Main"
 [[ "$before" == "$(shasum -a256 wang.lock|cut -d' ' -f1)" ]];echo "OFFLINE_MYSQL_POOL_LOCK_SHA256 $before"
fi
file "$scratch/run/Main";shasum -a256 "$compiler" "$scratch/run/Main"
if [[ "${WANG_GATE_COMPILE_ONLY:-0}" == 1 ]];then echo 'Cold/source strict/native stock link only; no DB';exit 0;fi
[[ -z "$(docker --context kiri ps -q)" ]];sleep 2;[[ -z "$(docker --context kiri ps -q)" ]]
[[ $(docker --context kiri image inspect mariadb:11 --format '{{.Architecture}} {{.Id}}') == 'arm64 sha256:62d42ac4884972da6934b96c5e106849f39ce141df1bdbf1b7fb594343d733f8' ]]
secret=$(openssl rand -hex 24);root_secret=$(openssl rand -hex 24)
cid=$(docker --context kiri run --rm --pull never -d --platform linux/arm64 --memory 384m --cpus 1 --pids-limit 128 --network none --label wang.fixture=mysql-stock-pool -e "MARIADB_ROOT_PASSWORD=$root_secret" -e MARIADB_DATABASE=wang mariadb:11 --innodb-buffer-pool-size=32M --max-connections=12 --skip-name-resolve)
[[ $(docker --context kiri inspect --format '{{index .Config.Labels "wang.fixture"}}' "$cid") == mysql-stock-pool ]]
ready=false;for _ in $(seq 1 120);do if docker --context kiri exec -e MYSQL_PWD="$root_secret" "$cid" mariadb-admin -uroot -h127.0.0.1 ping --silent >/dev/null 2>&1;then ready=true;break;fi;sleep .25;done
[[ "$ready" == true ]];docker --context kiri exec "$cid" mariadb --version | head -1
docker --context kiri exec -e MYSQL_PWD="$root_secret" "$cid" mariadb -uroot wang -e "CREATE TABLE pool_fixture(id VARCHAR(32) PRIMARY KEY,score BIGINT,price DECIMAL(30,10),payload BLOB,note VARCHAR(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci,nullable VARCHAR(64) NULL) ENGINE=InnoDB; CREATE USER 'pool_user'@'127.0.0.1' IDENTIFIED BY '$secret'; GRANT SELECT,INSERT,UPDATE,DELETE ON wang.* TO 'pool_user'@'127.0.0.1';"
seed_a=$(openssl rand -hex 32);seed_b=$(openssl rand -hex 32);seed_bad=$(openssl rand -hex 32)
docker --context kiri run --rm --pull never --cidfile "$client_cid" --platform linux/amd64 --memory 128m --cpus 1 --pids-limit 128 --network "container:$cid" --mount type=bind,src="$scratch/run",dst=/proof,readonly --workdir /proof --entrypoint /proof/Main blackengine-kiri-linux:local "$secret" "$seed_a" "$seed_b" "$seed_bad"
actual=$(docker --context kiri exec -e MYSQL_PWD="$root_secret" "$cid" mariadb -uroot --default-character-set=utf8mb4 -N -B wang -e 'SELECT id,score,CAST(price AS CHAR),HEX(payload),note,nullable IS NULL FROM pool_fixture ORDER BY id')
[[ "$actual" == $'final\t-9223372036854775808\t12345678901234567890.1234567890\t00FF80\t英雄茶'"');--"$'\t1' ]]
remaining=$(docker --context kiri exec -e MYSQL_PWD="$root_secret" "$cid" mariadb -uroot -N -B -e "SELECT COUNT(*) FROM information_schema.PROCESSLIST WHERE USER='pool_user'");[[ "$remaining" == 0 ]];echo 'Independent SQL exact one typed committed row and zero residual pooled sessions'
docker --context kiri stop --time 3 "$cid" >/dev/null;if docker --context kiri inspect "$cid" >/dev/null 2>&1;then exit 1;fi;cid="";echo 'Owned disposable MariaDB removed'
