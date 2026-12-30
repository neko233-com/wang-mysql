# wang-mysql-pool

Optional bounded single-owner MySQL/MariaDB local native-password pool over
the root recoverable typed prepared driver. Root remains independent. This
pool accepts only trusted numeric loopback; `mysql_native_password` is a
legacy weak challenge mechanism, not remote transport security. No TLS pool
claim until a distinct pool TLS adapter is implemented and proven; the separate TLS child now has actual stock0 provider proof.

```wang
import Mysql;
import MysqlPool;
const p=MysqlPool.NewLocalNativePool("127.0.0.1:3306",user,password,database,
    identitySeed,4,1500,30000,65536);
const lease=p.Acquire();
if(lease.Ok){
    const written=p.ExecutePrepared(lease,"UPDATE items SET score=? WHERE id=?",
        [Mysql.Int64Parameter(7),Mysql.Int64Parameter(42)]);
    if(!written.Ok&&written.UnknownOutcome){ /* reconcile, never replay */ }
    p.Release(lease);
}
p.Close();
```

- 1–64 slots, 1–60000ms operation timeout, 128B–4MiB reply cap,
  idle 0–600000ms (0 disables reuse). No wait/thread/queue or automatic retry.
  Caller independently supplies fresh unique CSPRNG32 bytes hex lowercase
  per pool (explicit checked `Crypto.SecureRandomBytes` Result on supported
  stock hosts, stop on failure). Only digest kept. A repeated seed is not
  guaranteed to distinguish pools. Credential reference dropped on Close,
  not guaranteed zeroization. Private immutable lease identity/index/generation,
  no raw Session or engine casts. Explicit Release/Close; single-owner only.
- `Acquire`, `IsActive`, `ReadyState`, `ExecutePrepared`, `QueryPreparedTyped`,
  `BeginTransaction`, `CommitTransaction`, `RollbackTransaction`, `Release`,
  `Sweep`, `Stats`, `Close`. No arbitrary SQL; use trusted bound DML/SELECT
  templates. A leased closed session remains leased until Release. Active or
  unknown transport sessions hard-close, no hidden rollback or replay.
- Only known synchronized idle may reuse after exact bounded
  `COM_RESET_CONNECTION` (0x1f), `COM_INIT_DB` original schema, fixed
  `SET NAMES utf8mb4 COLLATE utf8mb4_general_ci`, each minimal protocol-41
  OK status2/zero affected/insert-id/warnings, one absolute deadline for all
  three, no fallback. Legacy native and current TLS modern auth require
  autocommit status on admission. Any reset error/malformed/partial closes;
  `ReleaseResult.Reused=false` and `ResetUnknownOutcome` where appropriate.
  See official [MariaDB COM_RESET_CONNECTION](https://mariadb.com/docs/server/reference/clientserver-protocol/2-text-protocol/com_reset_connection)
  and [MySQL reset](https://dev.mysql.com/doc/c-api/5.7/en/mysql-reset-connection.html).
  Reset restores server state, but no actual temporary DDL fixture or
  generalized production server/version acceptance claimed.
- `NewTrustedPoolEngine` / `TrustedConnector` are explicit trusted adapter
  seam, not an authorization sandbox: stable configured auth/database/trust,
  return fresh authenticated unaliased bounded Session with exact timeout/cap;
  connector borrowed only at admission. Local Pool does not expose engine.

## Exact stock0 proof

Public-core default0 Wang1.0.10 compiler SHA256
`f53016a392856729590194a02263f88c58ca3fbe30e0b8d2163335134beb3e18`.
Current explicit `CWANG=0` strict5/242/43, pool admission2 and internal
exhaustion1 VM/WBC each, checked external field/forge/engine-cast refusal3;
root exact reset2/2 VM/WBC, native-password auth mock1/1 VM and modern caching
mock2/2 VM. Historical prior public auth mock WBC Channel receiver red
(`expected a Channel receiver`) reproduced; not claimed as passing, core
queued separately. No implicit hosted fallback.

Actual stock native Linux amd64 target ELF
`6ec25cbfde58c56de133c56b1fbfc0e1eab15cb783be8e5193552728f372214b`,
strict5/243/42, statically linked in-tree with **empty PATH**, no archive or
external compiler. Cached MariaDB11.8.10 ARM64 exact image
`sha256:62d42ac4884972da6934b96c5e106849f39ce141df1bdbf1b7fb594343d733f8`,
matching AArch64 Kiri daemon, server384MiB/1CPU + client128MiB/1CPU Linux
amd64 guest sharing disposable private loopback namespace network-none,
no published host port (not a physical x64 throughput test). Wrong auth
refused; two distinct backend PIDs, bound full/foreign/stale, same PID
reset clears user var/LAST_INSERT_ID, original DB and UTF8 charset/collation
restored, idle expiry, active close rollback, unknown row-cap close and new
PID, explicit prepared CRUD typed signed min/DECIMAL30,10/raw BLOB/UTF8/NULL.
Independent SQL exact one committed row and zero residual pool sessions;
owned database/scratch removed. No user DB, general TLS or multi-threaded
pool, physical x64 performance or other platform claim.

Reproduce `CWANG=0 WANG_GATE_COMPILER=wang bash RunLocalTests.sh` and
`WANG_GATE_COMPILER=wang bash RunStockPool.sh local` (script forces explicit
CWANG=0; own cached disposable server only). For exact installed package,
replace local with reviewed public root+pool commit and keep two-row
application v3 lock; `WANG_GATE_COMPILE_ONLY=1` stops before database.

Exact public source `381609fec934305ae151c9325acec0daf19e6703` cold install: two-row root/member v3 lock `27dce8bce2b109832722e4d788904363cb119474a3f2acae640b4949add18348` unchanged after Git-disabled strict ownership5/243/42 and CWANG=0 native Linux amd64 static link (`d356a175fb8209c20694cd3a9f5cf0a4b39dbeefbf3fbc68c232cc0a079ef1e7`, same compiler f53016a). Compile-only was intentional; no second database run.

Historical f53016a WBC auth mock Channel receiver red above is now resolved on exact corrected compiler SHA256 `5ec2fda24322fcf56de649e09d028f6e7f15494f4e92c37be44335e6d8d969b8`: current TlsUpgradeContract WBC1/1 and CachingSha2Tls WBC2/2, strict ownership, no hosted fallback or DB rerun.

Canonical source migration checked under CWANG=0 strict19f primary local root/child graph; historical live DB/native receipts are version-bound, not current peer qualification.
