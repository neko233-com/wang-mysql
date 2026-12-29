---
name: wang-mysql-tls
description: Use explicit verified TLS1.3 native Linux x64 MySQL/MariaDB SSLRequest with the bounded root prepared DML/SELECT transport.
---

- Package `wang-mysql-tls` entry `src/Lib.wang`, parent `mysql` same repository snapshot. Install using a `git_package` subdir `tls`, explicit reviewed reachable commit and v3 application lock for both rows, no self-referential child lock. Root source seam is 524e6747a36e1c392fc0066e123ed58b98345938; optional shared tlsraw core d9bab37daee7e657938592608fd75c2f3614e76f or later. Read README and signatures.
- `ConnectTlsNative(address,trustedName,caDer,user,password,database,timeoutMs,maxReplyBytes)` requires explicit canonical numeric IPv4:port and independently trusted DNS/IPv4 SAN name, one DER CA, TLS1.3 with exact no ALPN. No DNS, trust bypass, downgrade, password before verified upgrade, modern Oracle auth or remote production guarantee.
- Returned `mysql.BoundedSession` retains root transaction/typed prepared APIs and deadline/packet caps. Check Connected/Error, known vs UnknownOutcome; never replay uncertain SQL. Explicit Close on every owned path. Do not print credentials, auth responses, keys or SQL/values.
- Only opt-in linked `x86_64-unknown-linux-musl` native target, matching trusted static archive. No VM/WBC/Mac/Windows TLS. Use `scripts/RunNativeGate.sh <exact reviewed public source commit>` for isolated private-network MariaDB11 TLS-required gate, cached images only and exact owned cleanup.
- Actual cold installed source `af0be60a5d17c67b7bbae1f50db364ef97c73a4f`, exact root+tls v3 lock, strict package consumer and Linux x64 native actual TLS-only MariaDB11.8.10 (internal network, 10 fresh sessions, TLSv1.3, wrong CA/name/password, independent committed typed row and plaintext rejected). One child alias install resolves both rows; don't independently reinstall root. No existing DB or remote production claim.

- Historical shared tlsraw extraction preflight was followed by the actual cold/live receipt below; af0be60 refers to original adapter. MySQL adapter admits only exact 36-byte SSLRequest plaintext; all other bytes require verified shared TLS.

- Actual shared tlsraw replacement revalidated against disposable TLS-only MariaDB11.8.10 in Kiri, exact Linux x64 ELF b7f42555: typed commit, wrong CA/name/password, ten fresh connections, independent committed row and exact cleanup. New cold same-snapshot exact source proof passed (see README); previous original-adapter cold receipt is historical. No user DB or external TLS claim.

- Modern explicit `ConnectTlsCachingSha2`: mandatory trusted TLS1.3 before challenge/full NUL-terminated password, exact SHA256 fast/full/same-plugin switch, no plaintext/RSA/native downgrade or automatic retry, final checked OK. Root `AuthenticateCachingSha2Tls` is trusted adapter seam only. Actual independent synthetic native Linux x64 protocol21/21, not real Oracle MySQL. Use `scripts/RunCachingSha2Gate.sh` with exact reviewed source and explicit archive; check-only cold graph with WANG_GATE_CHECK_ONLY=1. Never log challenge/password/token or use existing user DB.

Exact modern source same-snapshot cold strict graph passed (lock/source in README); actual native21/21 remains synthetic reviewed source.
