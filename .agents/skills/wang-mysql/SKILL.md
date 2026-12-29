---
name: wang-mysql
description: "Build parameterized MySQL statements and use the Wang plaintext MySQL/MariaDB wire client."
---

<!-- wang-library-agent-skill:v1 -->
# wang-mysql

Use the exact package API, not a guessed standard-library equivalent.

- Package: `wang-mysql`, manifest version `0.1.0`, entry `src/lib.wang`.
- Source revision: `cc832c6ec34205ca97277fe2047d7d3aef6ab748` (reviewed source, not a release tag).
- Catalog source evidence: `cc832c6ec34205ca97277fe2047d7d3aef6ab748` (historical proof may differ from the source revision).
- Declared dependency aliases: none. Preserve a checked lock and the configured shared cache.
- Read `wang.toml`, `src/lib.wang`, and `README.md` before implementing a consumer; exact signatures and limitations live there. Relative imports are case-sensitive.
- For a new consumer, the named-ref descriptor is `mysql = { git = "https://github.com/neko233-com/wang-mysql", branch = "main" }` under `[dependencies]`. Verify the resolved commit against the source you reviewed and retain its exact lock. Import with `import mysql;`. Do not silently update an existing lock.

## Choose the API

`Config`, `Connect`, `BuildPreparedExecute`, `TextParameter`, `NullParameter`, `Select`, `ConnectLocalNative`, `ExecPrepared`, `Begin`, `Commit`, `Rollback`, `Close`

- Use trusted SQL templates and prepared parameters for untrusted values; keep SQL and parameter descriptors separate.
- Read connection, transaction and error contracts from source before dispatch.
- Prefer ConnectLocalNative on a trusted literal 127.0.0.1:port for bounded checked native-password DML; inspect Connected/Error/State and BoundedDmlResult.UnknownOutcome or numerical ServerErrorCode. Explicit Begin/Commit/Rollback require verified status; never replay an uncertain COMMIT or EXECUTE. Run disposable integration/RunBoundedDml.sh only.

## Boundaries

- No TLS or full SHA-2 interoperability claim; previous MariaDB local proof is scoped, not arbitrary production server acceptance.
- Local weak native-password challenge only, no TLS/server identity or modern Oracle auth. Legacy DNS/query APIs can trap; bounded session does not implement prepared result sets, implicit commit/rollback guarantees or exactly-once.

## Local validation

- Start with `wang check .`; run only the affected existing test group(s): `tests/BoundedSession.test.wang`, `tests/Mysql.test.wang`.
- Example from repo root: `wang test tests/BoundedSession.test.wang --strict -j 1` and `wang test tests/BoundedSession.test.wang --strict --native -j 1`. These are commands, not new verification receipts. Use only the changed test group during development; use explicit synthetic/local service fixtures and remove only owned scratch processes/files.
- If the checked compiler or dependency rejects older syntax, migrate intentionally with tests; never disable ownership to hide a diagnostic. Do not claim TLS, live service, platform or production acceptance beyond actual evidence.
