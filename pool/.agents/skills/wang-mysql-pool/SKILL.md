---
name: wang-mysql-pool
description: Use bounded private MySQL/MariaDB trusted loopback single-owner lease pool with exact reset and stock CWANG0 native proof.
---
# Wang MySQL pool

- `MysqlPool.NewLocalNativePool(address,user,password,database,identitySeed,capacity,timeoutMs,idleMs,maxReplyBytes)` returns opaque Pool. Trusted numeric loopback/legacy native password only, unique explicit CSPRNG32B hex seed, no raw Session/slot/generation or engine cast. Capacity1–64, no waiting/retry, explicit Close and Release. Checked CSPRNG Result; no seeded UUID fallback.
- `Acquire`, `IsActive`, `ReadyState`, `ExecutePrepared`, `QueryPreparedTyped`, `BeginTransaction`, `CommitTransaction`, `RollbackTransaction`, `Release`, `Sweep`, `Stats`, `Close`. Trusted bound SQL only; unknown attempted dispatch reconcile externally, never replay. Active/closed/unknown hard-close. Exact idle COM_RESET_CONNECTION, COM_INIT_DB original schema, fixed SET NAMES utf8mb4 collation under one deadline; minimum exact status2/zero affected/insert/warnings each; otherwise discarded. Check Reused/ResetUnknownOutcome, no generic rollback promise.
- Explicit stock `CWANG=0`; actual in-tree Linux amd64 ELF empty PATH, cached ARM64 MariaDB11.8.10 matching AArch64 Kiri host, private shared loopback, independent typed row and zero residual sessions. VM/WBC admission/reset focused passed; existing auth mock Channel receiver WBC issue tracked separately, no hidden hosted fallback. No TLS or general production claim. Separate TLS child now actual stock0 compiler-shipped provider; no pool TLS adapter established.
- Use reviewed exact root+pool same snapshot two-row v3 application lock. `bash RunLocalTests.sh` explicit stock0 VM/WBC and opaque compile checks; `bash RunStockPool.sh local|<exact-pin>` forces stock0, cached disposable DB only, `WANG_GATE_COMPILE_ONLY=1` no service. Never target existing user database.
- Exact source `381609fec934305ae151c9325acec0daf19e6703`; fresh two-row v3 lock `27dce8bce2b109832722e4d788904363cb119474a3f2acae640b4949add18348` unchanged after offline strict5/243/42 and stock0 static native link. No second live DB run.
- Historical stock0 auth mock Channel receiver red fixed on exact corrected compiler5ec2fda: current strict WBC TlsUpgradeContract1/1 and CachingSha2Tls2/2, no fallback.

- Canonical exact source dd07b34505df66126bf9314dad8a6205e20f7c27; current strict retirement compiler19f2689 CWANG=0 root ownership and 18/18 VM actual, optional children strict ownership clean and pool2/2. Previous live or native receipts remain historical.
