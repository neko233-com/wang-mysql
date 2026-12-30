# wang-mysql-tls

Read `.agents/skills/wang-mysql-tls/SKILL.md` before editing. This is an optional native Linux x64 package; preserve the root's TLS-free plaintext builds and immutable same-repository root/child lock. Never downgrade a failed TLS negotiation, log credentials, or target an existing database for tests. Use disposable Kiri proof only, no GitHub Actions or new image downloads.

<!-- wang-cwang-policy:v2 -->
## Native dependency policy

- Default validation and final acceptance for every official Wang library/feature, including optional TLS, H2, H3 and QUIC, require explicit `CWANG=0` with compiler-shipped verified target providers. No user-installed external archive, native library or C toolchain for official features. Prefer only affected VM/WBC or supported stock native tests.
- Never silently set `CWANG=1` or retry using a hosted toolchain after a stock failure. Unset transitional behavior or a link-only artifact is not proof of stock native execution. Report unsupported targets and actual gaps honestly.
- `CWANG=1` is restricted to an explicitly selected user-supplied foreign C ABI, dynamic library or external provider. Current official adapters that still need a separately supplied archive may have explicitly selected `CWANG=1` transitional compatibility receipts only; this is not final/default acceptance. Keep exact pins and do not broaden runtime/platform claims.
- This official optional native adapter must ultimately work in stock `CWANG=0` with compiler-owned target providers. Its current external-archive `CWANG=1` gate, if any, is transitional only; do not claim stock native, VM/WBC TLS or unstaged platforms until actually verified.
<!-- /wang-cwang-policy:v2 -->

Current verified bundled-provider gate: explicit `CWANG=0` native Linux amd64 musl; Git-only clean PATH permitted for locked source custody. No external TLS/unwind archive or C toolchain. SHA2 synthetic and disposable TLS-only MariaDB actual receipts are linked in README/SKILL; no live Oracle/TLS pool/wider platform claim.

- Use canonical PascalCase code-visible aliases Mysql, MysqlPool, MysqlTls and exact entry file paths; preserve Git origin/subdir/commit identity. No retired aliases.
