---
name: wang-mysql
description: "Build parameterized MySQL statements and use the Wang plaintext MySQL/MariaDB wire client."
---

<!-- wang-library-agent-skill:v1 -->
# wang-mysql

Use the exact package API, not a guessed standard-library equivalent.

- Package: `wang-mysql`, manifest version `0.1.0`, entry `src/Lib.wang`.
- Source revision: `dd07b34505df66126bf9314dad8a6205e20f7c27` (reviewed source, not a release tag).
- Catalog source evidence: `381609fec934305ae151c9325acec0daf19e6703` (historical proof may differ from the source revision).
- Declared dependency aliases: none. Preserve a checked lock and the configured shared cache.
- Read `wang.toml`, `src/Lib.wang`, and `README.md` before implementing a consumer; exact signatures and limitations live there. Relative imports are case-sensitive.
- For a new consumer, the named-ref descriptor is `Mysql = { git = "https://github.com/neko233-com/wang-mysql", branch = "main" }` under `[dependencies]`. Verify the resolved commit against the source you reviewed and retain its exact lock. Import with `import Mysql;`. Do not silently update an existing lock.

## Choose the API

`Config`, `Connect`, `BuildPreparedExecute`, `TextParameter`, `NullParameter`, `Select`, `ConnectLocalNative`, `ExecPrepared`, `Begin`, `Commit`, `Rollback`, `Close`, `QueryPrepared`, `DecodePreparedColumn`, `DecodePreparedRow`, `DecimalParameter`, `BytesParameter`, `QueryPreparedTyped`, `DecodePreparedTypedRow`, `AuthenticateNative`, `CachingSha2PasswordResponse`, `ValidCachingSha2Options`, `AuthenticateCachingSha2Tls`, `ResetForReuse`

- Use trusted SQL templates and prepared parameters for untrusted values; keep SQL and parameter descriptors separate.
- Read connection, transaction and error contracts from source before dispatch.
- Prefer ConnectLocalNative on a trusted literal 127.0.0.1:port for bounded checked native-password DML; inspect Connected/Error/State and BoundedDmlResult.UnknownOutcome or numerical ServerErrorCode. Explicit Begin/Commit/Rollback require verified status; never replay an uncertain COMMIT or EXECUTE. Run disposable integration/RunBoundedDml.sh only.
- Use QueryPrepared for trusted SELECT templates with bounded column/row caps, typed binds and exact JSON scalar row access; inspect UnknownOutcome and never retry automatically. Run integration/RunPreparedSelect.sh only against its own disposable MariaDB fixture.
- Use DecimalParameter(value,precision,scale) for exact fixed-scale text and BytesParameter(bytes) for raw BLOB; QueryPreparedTyped exposes PreparedValue.Kind and raw Data, exact Decimal Text and NULL distinctly. Legacy QueryPrepared uses exact DECIMAL strings and lowercase hex for bytes, not UTF8. Run integration/RunPreparedTypes.sh only against its disposable MariaDB.
- For verified TLS1.3 use the separate tls child (tls/README.md and tls/.agents/skills/wang-mysql-tls/SKILL.md), one exact same-repository application v3 root+child lock. ConnectTlsNative requires independently trusted endpoint/name/DER CA and mandatory SSLRequest, no auth before verified upgrade. The root transport interface is a trusted adapter seam, not encryption by itself. Shared tlsraw transport replacement verified actual TLS-only MariaDB11.8 local source; new exact cold same-snapshot proof also passed.
- Optional tls child ConnectTlsCachingSha2 uses mandatory verified TLS1.3 SSLRequest then fast/full caching_sha2_password and at most one same-plugin switch; no credential response before trust, no RSA/fallback/replay. Actual independent synthetic protocol native Linux x64 21/21 and exact cold root+child strict graph; live Oracle MySQL unavailable, prior MariaDB native-password live proof separate.
- Optional pool child: exact same-source root/member v3 application lock; opaque single-owner lease with unique CSPRNG32B seed, capacity1–64, no waiting/replay/raw session escape. Root ResetForReuse requires exact idle COM_RESET_CONNECTION, original schema and fixed utf8mb4 collation under one deadline; otherwise close. Actual explicit CWANG=0 in-tree stock Linux amd64 target private disposable MariaDB11.8 and cold offline root/member proof; no TLS pool or multi-thread claim.
- Current official bundled stock0 TLS child actual: exact same-source root/member25c05db fresh Git-only offline lock c9c02fb1, compiler afc6a807, no external archive or user C toolchain. Independent SHA2 synthetic21/21 plus separate actual disposable TLS-only MariaDB11.8.10 ten sessions and typed row, no live Oracle, TLS pool, other platform or physical throughput claim. Prior external archive receipts historical; corrected stock0 WBC auth mocks1+2 actual on5ec2fda.

## Boundaries

- Modern caching_sha2_password TLS-only synthetic interoperability proof, not live Oracle MySQL; previous actual MariaDB local proof separate, no arbitrary production acceptance.
- Root local weak native-password challenge only, no TLS imports; optional tls child actual verified native Linux x64 TLS1.3 no ALPN and explicit SSLRequest, no downgrade or live Oracle/other platform claim. Typed SELECT supports exact DECIMAL/raw binary and signed/representable unsigned integer, selected UTF8, no partial result; server schema may convert; no exactly-once.

## Local validation

- Start with `wang check .`; run only the affected existing test group(s): `tests/BoundedSession.test.wang`, `tests/CachingSha2Tls.test.wang`, `tests/Mysql.test.wang`, `tests/PreparedRows.test.wang`, `tests/PreparedTypes.test.wang`, `tests/ResetSession.test.wang`, `tests/TlsUpgradeContract.test.wang`.
- Example from repo root: `wang test tests/BoundedSession.test.wang --strict -j 1` and `wang test tests/BoundedSession.test.wang --strict --native -j 1`. These are commands, not new verification receipts. Use only the changed test group during development; use explicit synthetic/local service fixtures and remove only owned scratch processes/files.
- If the checked compiler or dependency rejects older syntax, migrate intentionally with tests; never disable ownership to hide a diagnostic. Do not claim TLS, live service, platform or production acceptance beyond actual evidence.

- Canonical exact source dd07b34505df66126bf9314dad8a6205e20f7c27; current strict retirement compiler19f2689 CWANG=0 root ownership and 18/18 VM actual, optional children strict ownership clean and pool2/2. Previous live or native receipts remain historical.
