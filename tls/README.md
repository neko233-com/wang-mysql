# wang-mysql-tls

Optional native Linux x64 static TLS1.3 transport for the **existing bounded**
MySQL/MariaDB root client. Root code remains TLS-free. This package owns
TCP/TLS byte windows and certificate verification; root owns mandatory
SSLRequest/authentication, packet sequencing, prepared DML/typed SELECT,
transaction state and known/unknown dispatch semantics.

## Install and build

Use a same-repository application manifest, e.g.:

```toml
[dependencies]
mysql = { git = "https://github.com/neko233-com/wang-mysql", branch = "main" }
mysql_tls = { git_package = { origin = "https://github.com/neko233-com/wang-mysql", branch = "main", subdir = "tls" } }
```

Install both aliases at one exact reviewed reachable public commit with
`wang get . --install mysql_tls --commit <commit> --reachable` and
`wang get . --install mysql --commit <commit> --reachable`. The app v3 lock
must bind root and child to the **same** immutable commit; no tracked
self-referential child lock. Use Wang raw TLS core
`96b4a7a72eac930919a0bb7f5cccf26020bec40a` or newer, explicit matching
trusted `WANG_TLS_STATIC_ARCHIVE` and `WANG_TLS_UNWIND_ARCHIVE`; build native
`x86_64-unknown-linux-musl` only. VM/WBC and other AOT targets are unsupported.

```wang
import mysql;
import mysql_tls;
const session = mysql_tls.ConnectTlsNative("127.0.0.1:3306", "db.example.com", caDer,
    user, password, database, 2000, 65536);
if (session.Connected) {
    const result = session.QueryPreparedTyped("SELECT price FROM items WHERE id=?", [mysql.Int64Parameter(7)], 8, 1);
    if (result.Ok) { /* inspect typed value */ }
    session.Close();
}
```

Caller explicitly authorizes canonical numeric IPv4:port and independently
trusted DNS/IPv4 SAN name, one DER CA (≤16 KiB). No DNS resolution, trust
bypass, public CA bundle, ALPN negotiation, TLS1.2, mTLS or plaintext
fallback. SSLRequest is plaintext capability setup only, with no credential
or auth response until TLS1.3 exact CA/name verified. Explicit
mysql_native_password only (not Oracle caching_sha2_password or plugin
fallback). Timeout 1–60000 ms includes initial TCP/greeting/upgrade/auth;
later operations preserve root per-operation deadlines and total 128 B–4 MiB
reply cap; packet/request max 1 MiB; TLS ciphertext windows 16 KiB. Checked
read/write and TLS transport error closes; no partial rows or automatic
replay. For uncertain dispatch reconcile through fresh authorization, never
assume rollback. This is a scoped library acceptance, not public remote,
HA, connection pool or production guarantee.

## Reproducer

`scripts/RunNativeGate.sh <exact public source commit>` uses an isolated
cold WANG_HOME and exact app lock, cached local MariaDB11 ARM64 and native
Linux x64 client on a disposable internal Docker network without host
exposure. Synthetic random credentials, CA/key, strict require_secure_transport
and TLS1.3, independent plaintext CLI rejection and confirmed committed
row. Wrong CA/name/password and 10 fresh sessions verify handle close.
It never touches existing user databases or downloads images.
