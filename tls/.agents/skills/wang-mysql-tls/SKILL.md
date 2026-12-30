---
name: wang-mysql-tls
description: Use explicit verified TLS1.3 native Linux x64 MySQL/MariaDB SSLRequest with the bounded root prepared DML/SELECT transport.
---

- Package `wang-mysql-tls` entry `src/Lib.wang`, parent `mysql` same repository snapshot. Install using a `git_package` subdir `tls`, explicit reviewed reachable commit and v3 application lock for both rows, no self-referential child lock. Root source seam is 524e6747a36e1c392fc0066e123ed58b98345938; optional shared tlsraw core d9bab37daee7e657938592608fd75c2f3614e76f or later. Read README and signatures.
- `ConnectTlsNative(address,trustedName,caDer,user,password,database,timeoutMs,maxReplyBytes)` requires explicit canonical numeric IPv4:port and independently trusted DNS/IPv4 SAN name, one DER CA, TLS1.3 with exact no ALPN. No DNS, trust bypass, downgrade, password before verified upgrade, modern Oracle auth or remote production guarantee.
- Returned `Mysql.BoundedSession` retains root transaction/typed prepared APIs and deadline/packet caps. Check Connected/Error, known vs UnknownOutcome; never replay uncertain SQL. Explicit Close on every owned path. Do not print credentials, auth responses, keys or SQL/values.
- Official compiler-shipped TLS provider actual stock `CWANG=0` on native `x86_64-unknown-linux-musl`; no external native/TLS/unwind archive, C compiler/linker or SDK, no fallback. Git acquisition/source custody allowed. No actual VM/WBC/Mac/Windows TLS. Use `CWANG=0 bash scripts/RunNativeGate.sh <reviewed exact public source>` only disposable private loopback MariaDB11, cached image and exact owned cleanup.
- Actual cold installed source `af0be60a5d17c67b7bbae1f50db364ef97c73a4f`, exact root+tls v3 lock, strict package consumer and Linux x64 native actual TLS-only MariaDB11.8.10 (internal network, 10 fresh sessions, TLSv1.3, wrong CA/name/password, independent committed typed row and plaintext rejected). One child alias install resolves both rows; don't independently reinstall root. No existing DB or remote production claim.

- Historical shared tlsraw extraction preflight was followed by the actual cold/live receipt below; af0be60 refers to original adapter. MySQL adapter admits only exact 36-byte SSLRequest plaintext; all other bytes require verified shared TLS.

- Actual shared tlsraw replacement revalidated against disposable TLS-only MariaDB11.8.10 in Kiri, exact Linux x64 ELF b7f42555: typed commit, wrong CA/name/password, ten fresh connections, independent committed row and exact cleanup. New cold same-snapshot exact source proof passed (see README); previous original-adapter cold receipt is historical. No user DB or external TLS claim.

- Modern explicit `ConnectTlsCachingSha2`: mandatory trusted TLS1.3 before challenge/full NUL-terminated password, exact SHA256 fast/full/same-plugin switch, no plaintext/RSA/native downgrade or automatic retry, final checked OK. Root `AuthenticateCachingSha2Tls` is trusted adapter seam only. Actual independent synthetic native Linux x64 protocol21/21, not real Oracle MySQL. Use `CWANG=0 bash scripts/RunCachingSha2Gate.sh` with exact reviewed source and no supplied archive; check-only cold graph with WANG_GATE_CHECK_ONLY=1. Never log challenge/password/token or use existing user DB.

Exact modern source same-snapshot cold strict graph passed (lock/source in README); actual native21/21 remains synthetic reviewed source.

- Current exact source25c05db, compiler afc6a807 official bundled TLS stock0, immutable two-row v3 lock c9c02fb1 unchanged, Git-only offline PATH. Actual independent SHA2 synthetic21/21 and separate live private cached ARM64 MariaDB11.8.10 TLS1.3 ten fresh sessions with wrong CA/name/password/plaintext refusal, typed row and cleanup. Guest Linux amd64 target on AArch64 Kiri; no physical throughput/live Oracle/TLS pool/other platform claim. Earlier external archive receipts historical only. Current scripts refuse unset CWANG,1 or supplied archive.

- Canonical exact source dd07b34505df66126bf9314dad8a6205e20f7c27; current strict retirement compiler19f2689 CWANG=0 root ownership and 18/18 VM actual, optional children strict ownership clean and pool2/2. Previous live or native receipts remain historical.
