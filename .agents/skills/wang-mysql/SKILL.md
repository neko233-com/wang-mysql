---
name: wang-mysql
description: "Build parameterized MySQL statements and use the Wang plaintext MySQL/MariaDB wire client."
---

<!-- wang-library-agent-skill:v1 -->
# wang-mysql

Use the exact package API, not a guessed standard-library equivalent.

- Package: `wang-mysql`, manifest version `0.1.0`, entry `src/lib.wang`.
- Source revision: `fcc01ba823f7bb498413afe1b55e785828f21a7a` (reviewed source, not a release tag).
- Catalog source evidence: `fcc01ba823f7bb498413afe1b55e785828f21a7a` (historical proof may differ from the source revision).
- Declared dependency aliases: none. Preserve a checked lock and the configured shared cache.
- Read `wang.toml`, `src/lib.wang`, and `README.md` before implementing a consumer; exact signatures and limitations live there. Relative imports are case-sensitive.
- For a new consumer, the named-ref descriptor is `mysql = { git = "https://github.com/neko233-com/wang-mysql", branch = "main" }` under `[dependencies]`. Verify the resolved commit against the source you reviewed and retain its exact lock. Import with `import mysql;`. Do not silently update an existing lock.

## Choose the API

`Config`, `Connect`, `BuildPreparedExecute`, `TextParameter`, `NullParameter`, `Select`, `ConnectLocalNative`, `ExecPrepared`, `Begin`, `Commit`, `Rollback`, `Close`, `QueryPrepared`, `DecodePreparedColumn`, `DecodePreparedRow`, `DecimalParameter`, `BytesParameter`, `QueryPreparedTyped`, `DecodePreparedTypedRow`

- Use trusted SQL templates and prepared parameters for untrusted values; keep SQL and parameter descriptors separate.
- Read connection, transaction and error contracts from source before dispatch.
- Prefer ConnectLocalNative on a trusted literal 127.0.0.1:port for bounded checked native-password DML; inspect Connected/Error/State and BoundedDmlResult.UnknownOutcome or numerical ServerErrorCode. Explicit Begin/Commit/Rollback require verified status; never replay an uncertain COMMIT or EXECUTE. Run disposable integration/RunBoundedDml.sh only.
- Use QueryPrepared for trusted SELECT templates with bounded column/row caps, typed binds and exact JSON scalar row access; inspect UnknownOutcome and never retry automatically. Run integration/RunPreparedSelect.sh only against its own disposable MariaDB fixture.
- Use DecimalParameter(value,precision,scale) for exact fixed-scale text and BytesParameter(bytes) for raw BLOB; QueryPreparedTyped exposes PreparedValue.Kind and raw Data, exact Decimal Text and NULL distinctly. Legacy QueryPrepared uses exact DECIMAL strings and lowercase hex for bytes, not UTF8. Run integration/RunPreparedTypes.sh only against its disposable MariaDB.

## Boundaries

- No TLS or full SHA-2 interoperability claim; previous MariaDB local proof is scoped, not arbitrary production server acceptance.
- Local weak native-password challenge only, no TLS/server identity or modern Oracle auth. Legacy DNS/query APIs can trap. Typed SELECT supports signed/representable unsigned integer, selected UTF8, exact DECIMAL and raw binary charset values; rejects unsupported float/date/enum/set/unknown metadata, unsigned overflow or partial result. Server target schema/SQL mode may convert values; no exactly-once or implicit commit guarantee.

## Local validation

- Start with `wang check .`; run only the affected existing test group(s): `tests/BoundedSession.test.wang`, `tests/Mysql.test.wang`, `tests/PreparedRows.test.wang`, `tests/PreparedTypes.test.wang`.
- Example from repo root: `wang test tests/BoundedSession.test.wang --strict -j 1` and `wang test tests/BoundedSession.test.wang --strict --native -j 1`. These are commands, not new verification receipts. Use only the changed test group during development; use explicit synthetic/local service fixtures and remove only owned scratch processes/files.
- If the checked compiler or dependency rejects older syntax, migrate intentionally with tests; never disable ownership to hide a diagnostic. Do not claim TLS, live service, platform or production acceptance beyond actual evidence.
