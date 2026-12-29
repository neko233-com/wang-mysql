# wang-mysql-tls

Optional native Linux x64 static TLS1.3 transport for the **existing bounded**
MySQL/MariaDB root client. Root code remains TLS-free. The shared optional core `tlsraw` package owns
TCP/TLS byte windows and certificate verification; this package and root own mandatory
SSLRequest/authentication, packet sequencing, prepared DML/typed SELECT,
transaction state and known/unknown dispatch semantics.

## Install and build

Use a same-repository application manifest, e.g.:

```toml
[dependencies]
mysql = { git = "https://github.com/neko233-com/wang-mysql", branch = "main" }
mysql_tls = { git_package = { origin = "https://github.com/neko233-com/wang-mysql", branch = "main", subdir = "tls" } }
```

Install the child alias at one exact reviewed reachable public commit with
`wang get . --install mysql_tls --commit <commit> --reachable`; the resolver
installs both root and child together. The app v3 lock
must bind root and child to the **same** immutable commit; no tracked
self-referential child lock. Use Wang optional shared tlsraw core
`d9bab37daee7e657938592608fd75c2f3614e76f` or newer, explicit matching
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

## Actual acceptance

Cold public same-snapshot source `af0be60a5d17c67b7bbae1f50db364ef97c73a4f`,
v3 application lock SHA-256
`7207e7d867e9f1d2c56a8d0a7e4b9363d5c95e60414107ea43ef6eff5f9fedcd`.
Strict installed consumer checked 5 modules/212 functions/35 structs, then
ordinary package native build produced x64 musl static ELF SHA-256
`1105a690f4560d2dbb343e22d1c7124156a087a7e5b4874a10c9a6baba2a7ea4`.
Compiler `abd2cf4a27d82b7b302a1d3ef65206443a989156a9d6f833920939f9d02309a3`;
trusted raw archive `9bda5bfc1e5182466f9e6c549024d1f9ea379581528a81cf1ae3f8aca7ab0292`.

Actual cached MariaDB11.8.10 ARM64 TLS-required server (384 MiB/one CPU)
and Linux x64 static Wang client (128 MiB/one CPU), connected only over an
owned internal Kiri network, no host port. Independent plaintext CLI rejected;
each of ten fresh verified client sessions observed server SSL_VERSION
`TLSv1.3`. Wrong CA/name/password all failed closed; prepared exact DECIMAL,
raw binary NUL/non-UTF8 and UTF-8 typed transaction committed and independently
observed via disposable server admin connection. Exact container/network and
cold cache/build/credentials removed. Root SSLRequest mock proves no auth
response generated/sent before successful upgrade. No existing user DB,
external service, Oracle modern auth or other platform acceptance.

Shared tlsraw transport extraction changes only the optional adapter. Actual
new shared-pipe source revalidation: exact frozen Mac Wang compiler SHA256
`2aa7241d357f2ec864f8c900bb209034dd761345bdf282c3cfbff1259511ee73`, raw native TLS archive SHA256 `9bda5bfc1e5182466f9e6c549024d1f9ea379581528a81cf1ae3f8aca7ab0292`,
Linux x64 static client ELF `b7f425552fb37fd8431f20a2002a04bbd92bc23eca9cc5d250c131fd19c6c6f7`
(strict consumer/native static compile). Disposable cached MariaDB11.8.10
ARM64 Kiri 384MiB/1CPU + x64 client128MiB/1CPU, private internal network,
TLS1.3 required, real SSLRequest/native-password verified, typed transaction,
wrong CA/name/password and ten fresh connections passed. Independent server
confirmed committed row `1:123.40:00FF78`; owned network/container/credentials
removed. This is the new shared-pipe local-source proof, separate from the
original cold public adapter receipt; new exact cold package gate now passed below.
No actual user DB, external service, or generalized platform claim.

Exact **cold public same-snapshot** source `f807047bd29d505f8fca640988b25d5b63aa1ab1` passed with fresh isolated WANG_HOME and v3 root+tls lock SHA256 `09868d37ea92dd5c00a23ddba80bbc8c3ff3ed1264eb8e2e30ce31fdd97319ac`, strict consumer (6 modules / 223 functions / 38 structs). Frozen Wang1.0.10 compiler `b0f1664c7dc80e63d75d9bc056843f7ec85a7c25c75868f59c0381fcb2a8baed`, existing archive `9bda5bfc1e5182466f9e6c549024d1f9ea379581528a81cf1ae3f8aca7ab0292`, native Linux x64 ELF `e865f9b53841a10421a3598563cfb38886ad70b44f22b560bc7a7b0f4d5e644c`. Actual disposable TLS-only MariaDB11.8.10, typed transaction and independently committed row, wrong CA/name/password, 10 fresh sessions, mandatory plaintext rejection and owned network/container/cold cache cleanup all passed. No external database, wider auth or other platform claim.

## Modern caching_sha2_password (synthetic wire verification)

`ConnectTlsCachingSha2` is an explicit modern choice, separate from `ConnectTlsNative`; exact TLS-required plugin greeting, SSLRequest admission guard unchanged, mandatory verified TLS1.3/raw no-ALPN before challenge or NUL-terminated full password. Supports fast marker then final checked OK, full once then final OK, one exact same-plugin auth switch and direct checked OK. Rejects plaintext modern authentication, unsupported native/RSA downgrade, repeated full or malformed markers/sequence; no auto retry. No external service or full Oracle production claim. The root seam trusts its explicitly owned adapter; actual child `SecureTransport` refuses every pre-upgrade plaintext write except exact SSLRequest.

Strict local source consumer Wang1.0.10 compiler SHA256 `b0f1664c7dc80e63d75d9bc056843f7ec85a7c25c75868f59c0381fcb2a8baed` 7 modules/313 functions/48 structs, static client ELF `ccbea3b1207df5bf9475370e51a0b770e595dc2c64e015d4b3c4cce5017a3333`, existing trusted archive9bda5bfc1e5182466f9e6c549024d1f9ea379581528a81cf1ae3f8aca7ab0292. Actual independent Go synthetic MySQL wire peer21/21 in Kiri Linux x64 static, network-none, 1CPU/256MiB cached image. Correct exact SHA256 fast/full/switch challenge and sequence, empty/direct OK, post-auth transaction controls, CA/name and wrong password/denied, unsupported greeting/no TLS/plaintext/invalid NUL, downgrade, unknown/repeated/malformed/sequence/deadline all fail-close/no replay. No native MySQL server image; installed local MySQL binaries failed before startup due missing system dynamic library, no software repair/download or existing DB. New exact public cold graph passed below. `WANG_GATE_CHECK_ONLY=1 WANG_GATE_COMPILER=wang bash scripts/RunCachingSha2Gate.sh <reviewed exact source>` for cold strict source; full synthetic gate only idle Kiri and explicit reviewed archive. The earlier live MariaDB TLS-native-password proof remains separate.

Exact cold public source `794936c61e7c1a569bf3a226e9af54ad4202200d` root+TLS same-snapshot v3 lock SHA256 `077602374e87b74b75dc749deb65e1241cc41a7fde1cb8af77604509892fcc5e`, fresh isolated WANG_HOME, strict7 modules/313 functions/48 structs, Wang1.0.10 b0f1664c, Git disabled after lock and unchanged lock; own cache removed. This cold proof is strict source, not a repeated native synthetic or actual Oracle server run.
