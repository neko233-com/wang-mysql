---
name: wang-mysql
description: "Build parameterized MySQL statements and use the Wang plaintext MySQL/MariaDB wire client."
---

<!-- wang-library-agent-skill:v1 -->
# wang-mysql

Use the exact package API, not a guessed standard-library equivalent.

- Package: `wang-mysql`, manifest version `0.1.0`, entry `src/lib.wang`.
- Source revision: `f807047bd29d505f8fca640988b25d5b63aa1ab1` (reviewed source, not a release tag).
- Catalog source evidence: `f807047bd29d505f8fca640988b25d5b63aa1ab1` (historical proof may differ from the source revision).
- Declared dependency aliases: none. Preserve a checked lock and the configured shared cache.
- Read `wang.toml`, `src/lib.wang`, and `README.md` before implementing a consumer; exact signatures and limitations live there. Relative imports are case-sensitive.
- For a new consumer, the named-ref descriptor is `mysql = { git = "https://github.com/neko233-com/wang-mysql", branch = "main" }` under `[dependencies]`. Verify the resolved commit against the source you reviewed and retain its exact lock. Import with `import mysql;`. Do not silently update an existing lock.

## Choose the API

`Config`, `Connect`, `BuildPreparedExecute`, `TextParameter`, `NullParameter`, `Select`, `ConnectLocalNative`, `ExecPrepared`, `Begin`, `Commit`, `Rollback`, `Close`, `QueryPrepared`, `DecodePreparedColumn`, `DecodePreparedRow`, `DecimalParameter`, `BytesParameter`, `QueryPreparedTyped`, `DecodePreparedTypedRow`, `AuthenticateNative`

- Use trusted SQL templates and prepared parameters for untrusted values; keep SQL and parameter descriptors separate.
- Read connection, transaction and error contracts from source before dispatch.
- Prefer ConnectLocalNative on a trusted literal 127.0.0.1:port for bounded checked native-password DML; inspect Connected/Error/State and BoundedDmlResult.UnknownOutcome or numerical ServerErrorCode. Explicit Begin/Commit/Rollback require verified status; never replay an uncertain COMMIT or EXECUTE. Run disposable integration/RunBoundedDml.sh only.
- Use QueryPrepared for trusted SELECT templates with bounded column/row caps, typed binds and exact JSON scalar row access; inspect UnknownOutcome and never retry automatically. Run integration/RunPreparedSelect.sh only against its own disposable MariaDB fixture.
- Use DecimalParameter(value,precision,scale) for exact fixed-scale text and BytesParameter(bytes) for raw BLOB; QueryPreparedTyped exposes PreparedValue.Kind and raw Data, exact Decimal Text and NULL distinctly. Legacy QueryPrepared uses exact DECIMAL strings and lowercase hex for bytes, not UTF8. Run integration/RunPreparedTypes.sh only against its disposable MariaDB.
- For verified TLS1.3 use the separate tls child (tls/README.md and tls/.agents/skills/wang-mysql-tls/SKILL.md), one exact same-repository application v3 root+child lock. ConnectTlsNative requires independently trusted endpoint/name/DER CA and mandatory SSLRequest, no auth before verified upgrade. The root transport interface is a trusted adapter seam, not encryption by itself. Shared tlsraw transport replacement verified actual TLS-only MariaDB11.8 local source; new exact cold same-snapshot proof also passed.

## Boundaries

- No TLS or full SHA-2 interoperability claim; previous MariaDB local proof is scoped, not arbitrary production server acceptance.
- Root local weak native-password challenge only, no TLS imports; optional tls child actual verified native Linux x64 TLS1.3 no ALPN and explicit SSLRequest, no downgrade or Oracle modern auth/other platform claim. Typed SELECT supports exact DECIMAL/raw binary and signed/representable unsigned integer, selected UTF8, no partial result; server schema may convert; no exactly-once.

## Local validation

- Start with `wang check .`; run only the affected existing test group(s): `tests/BoundedSession.test.wang`, `tests/Mysql.test.wang`, `tests/PreparedRows.test.wang`, `tests/PreparedTypes.test.wang`, `tests/TlsUpgradeContract.test.wang`.
- Example from repo root: `wang test tests/BoundedSession.test.wang --strict -j 1` and `wang test tests/BoundedSession.test.wang --strict --native -j 1`. These are commands, not new verification receipts. Use only the changed test group during development; use explicit synthetic/local service fixtures and remove only owned scratch processes/files.
- If the checked compiler or dependency rejects older syntax, migrate intentionally with tests; never disable ownership to hide a diagnostic. Do not claim TLS, live service, platform or production acceptance beyond actual evidence.

- Optional child `ConnectTlsCachingSha2` uses root `CachingSha2PasswordResponse`, `AuthenticateCachingSha2Tls` and exact mandatory trusted TLS before any modern auth. No plaintext/RSA/downgrade/replay, actual synthetic native21/21 (no real Oracle server); see `tls/.agents/skills/wang-mysql-tls/SKILL.md` and README. Root local native-password behavior unchanged.
