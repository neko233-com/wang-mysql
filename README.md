# wang-mysql

English | [简体中文](README-CN.md)

MySQL SQL builders and partial text-protocol client for Wang. The current wire implementation uses binary-safe hex packets, not lossy TCP text. It is not a production driver.

## Supported scope

- `EscapeString`, `QuoteString`, `QuoteIdentifier`; `Select`, `InsertInto`, `Update`, `DeleteFrom` SQL builders. Inputs to `Where` are trusted SQL fragments, not untrusted values. These helpers are not a replacement for server-side parameter binding.
- `Connect`, `Exec`, `Query`, `Close`: protocol-10 handshake with `mysql_native_password` and AuthSwitch, plaintext TCP, text query/result-set groundwork.
- `DecodeOkPacket`: checked protocol-41 OK packet decoder. `Affected` is an exact signed 64-bit count (including length-encoded 2/3/8-byte representations); NULL/reserved tags, malformed hex, truncation and overflow are rejected. A malformed OK reply invalidates the connection, and later commands return an error. Short writes invalidate the connection as well.
- Fluent builder receiver ownership explicitly marked `@ReturnsSelf`.

Legacy root text client unsupported/unverified: TLS, `caching_sha2_password`, general binary prepared result types beyond the bounded SELECT subset below, cached/reusable prepared handles, SQL NULL distinction in text rows, comprehensive hostile-packet and partial-read recovery, general multithreaded connection pooling, multiple result sets, and production server/version compatibility. The current text client has panic paths on malformed/truncated transport packets and is only appropriate for trusted isolated connections. Do not use the raw SQL API with untrusted fragments. Do not log DSNs containing credentials.

## Use

```wang
import Mysql;

fn main() {
    var query = Mysql.Select("game.player", ["id", "name"]);
    query.Where("level >= 10");
    query.OrderBy("id", "DESC");
    query.Limit(20);
    Io.Println(query.Build());
}
```

## Verification

Wang 1.0.9 macOS arm64: `wang test tests -j 1 --strict` and `wang test tests --native -j 1 --strict` pass five tests each. The native group covers offline decoding/builders, not network execution. A single ephemeral localhost MySQL protocol fixture exercised `integration/OkPacketLoopback.wang`: native-password handshake with empty fixture password, exact query bytes, 70,000 affected rows, malformed OK rejection, connection close and subsequent command rejection. The fixture did not connect to a real MySQL server; `integration/MysqlIntegration.test.wang` requires a separate explicitly provisioned real server and is excluded from the offline group.

## Prepared DML and transaction lifecycle

`ExecPrepared(sql, parameters)` performs a real one-shot COM_STMT_PREPARE,
COM_STMT_EXECUTE, COM_STMT_CLOSE exchange. Trusted INSERT/UPDATE/DELETE/REPLACE
SQL must start with the statement keyword and use positional `?` placeholders.
Bind `TextParameter`, `Int64Parameter`, `BoolParameter` or `NullParameter` via a
`List<PreparedParameter>`; values are encoded in the binary bind payload, never
interpolated into SQL. Zero-parameter writes are supported. SQL is limited to
64 KiB, at most 128 parameters, 64 KiB/text value and 1 MiB encoded value payload.
The parameter count from the server must match exactly. Result-set metadata is
bounded and drained, then result-returning statements are rejected rather than
executed; unexpected results after execution invalidate the connection. A valid
server error or mismatched count releases the statement and leaves a usable
connection. Detected framing/short write faults close the connection; after an
uncertain outcome do not automatically retry a write. This legacy DML API does not return binary result sets; see the bounded SELECT API below.
Long-data streaming, generated IDs, server-side cursors and cached statements
are outside this scope.

```wang
var parameters: List<Mysql.PreparedParameter> = List.New();
parameters.Push(Mysql.Int64Parameter(7));
parameters.Push(Mysql.TextParameter("O'Brien"));
var result = client.ExecPrepared("INSERT INTO players(id, name) VALUES (?, ?)", parameters);
if (!result.Ok) { Io.Println(result.Error); }
```

`Begin()`, `Commit()`, `Rollback()` send explicit fixed SQL commands. No
transaction is implicitly retried or committed. Close/disconnect rollback is
provided by transactional server storage (verified for MariaDB InnoDB); it
cannot undo already committed data or auto-committing DDL. The existing Wang
binary TCP API can still panic on socket exceptions, so deterministic cleanup
is guaranteed for the checked response/write paths, not arbitrary transport
traps. TLS and modern MySQL authentication remain unsupported.

Wang 1.0.9 macOS arm64: grouped VM/native tests **6/6** each; strict ownership
checks passed for `integration/PreparedDml.wang`. A real isolated cached MariaDB
11 ARM64 instance verified typed bind, an injection-shaped Unicode string,
negative Int64, BOOL, NULL, exact affected rows, mismatch/error cleanup and
continued use, rollback, commit, and rollback on close. The standalone fixture
accepts a caller-owned dynamic loopback port and synthetic test password only;
**never target an existing database**. No Oracle MySQL, TLS or arbitrary
network-exception recovery claim.

2026-12-29: migrated all Wang source declarations from legacy `let` to
canonical `const`. Current Mac arm64 compiler: strict VM/native 6/6 each;
PreparedDml passed both VM and standalone native AOT against fresh disposable
MariaDB 11.8.10 containers (384 MiB, one CPU, dynamic localhost-only port).
Both containers and owned build scratch removed. No Oracle MySQL or Linux
native claim.

## Bounded local native-password prepared transactions

Prefer `ConnectLocalNative("127.0.0.1:3306", user, password, database, timeoutMs, maxReplyBytes)` for an explicit single-owner disposable/trusted local database, with typed failure in returned `BoundedSession.Connected` / `Error`. Numeric canonical localhost only, protocol-10 greeting and explicit `mysql_native_password` challenge (same native plugin switch only); no fallback to modern Oracle authentication, TLS, certificate identity, DNS or remote credentials. Native password is weak legacy challenge authentication, not secure remote transport. Credentials and raw server error text are not exposed. Connect and handshake share one monotonic deadline; each later operation gets a fresh deadline after local validation. `timeoutMs` 1–60000, total reply 128 B–4 MiB, packet/request payload cap 1 MiB. Checked nonblocking byte windows, packet sequence including wrap and bounded metadata; transport faults close without panic on these checked paths. Scheduler/CPU delays and invalid ownership are not preempted.

`session.Begin()`, `ExecPrepared(sql, parameters)`, `Commit()`, `Rollback()` expose explicit transaction state (`idle`, `transaction`, `closed`) verified against OK server status. Prepared writes only: INSERT/UPDATE/DELETE/REPLACE trusted templates, ≤64 KiB SQL, ≤128 typed text/int64/bool/null binds, no prepared result-set execution or multi-result. Local validation, PREPARE/metadata failure and parameter mismatch occur before EXECUTE and report `UnknownOutcome=false`; safe rejected statement is explicitly closed. After attempted EXECUTE or transaction control (especially COMMIT), lost/stalled/malformed replies or server errors lacking transaction status close the session and return `UnknownOutcome=true`. `ServerErrorCode` preserves a numeric server error only, no SQL/password text. A server execution error can change transaction state (e.g. deadlock), so the bounded lane does not continue on an assumed transaction. No automatic retry/reconnect/replay, and no exactly-once guarantee. For a confirmed commit, `Ok=true` and state `idle`; close/disconnect rolls back uncommitted transactional InnoDB work but cannot undo committed/nontransactional/implicit-commit effects. Use a fresh independently authorized connection to reconcile uncertain outcomes. Legacy `Connect`/query APIs remain unchanged and may trap.

Actual cached disposable MariaDB 11.8.10 ARM64 Kiri, one CPU/384 MiB and dynamic localhost-only forwarding: `integration/RunBoundedDml.sh` passed Mac VM and standalone native AOT. Synthetic wrong password/closed admission, typed Unicode injection-shaped text/negative int64/bool/null, independently observed rollback and commit, mismatched parameter count before execute, duplicate error fail-close and numeric code, explicit fresh connection and disconnect rollback. Only exact owned `--rm` container and build scratch removed; no user database touched. Two new local TCP mock tests (nine modes: early handshake close, unsupported plugin/no auth, lost/stalled/missequenced/oversized COMMIT, pre-EXECUTE EOF/oversize and post-EXECUTE EOF) plus six affected prior tests passed VM/native (8 each), strict ownership package and consumers. Compiler SHA-256 `8035ccee28685720be34ce8556558af1bc9fa3349e831fb98bd34bcb1de90ba6`. No real Oracle MySQL, TLS, remote authentication, prepared SELECT in that earlier DML gate, cluster or production/cross-platform acceptance.

## Bounded typed prepared SELECT

Use `BoundedSession.QueryPrepared(sql, parameters, maxColumns, maxRows)` on the
same explicit local native-password session. This one-shot query takes a trusted
SELECT template with typed binds. Result columns (1–128) and rows (1–4096) have
caller-selected limits, in addition to the session's whole-operation deadline and
cumulative reply-byte cap. `BoundedQueryResult` contains column name, original
wire type, flags, charset and width, and ordered JSON scalar rows. No partial
result escapes an error.

Signed TINYINT/SMALLINT/MEDIUMINT/INT/BIGINT and unsigned values representable
as int64 are exact (`Json.AsI64`); larger unsigned BIGINT is rejected, never
truncated. Explicit supported UTF-8 text collation IDs 33/45/46/83/192/224/255
are validated; empty strings and binary NULL bitmap are distinct. The original scalar lane rejected decimal/binary before the additive typed extension below. Unsupported
float/date/time, enum/set, unknown charset, cursor and
multi-result protocols fail explicitly, not coerced. `DecodePreparedColumn` and
`DecodePreparedRow` also expose strict bounded pure decoders. The statement's
metadata is checked before execution and against result metadata after execution;
terminal server status must agree with the explicit transaction. Malformed
framing, row/column/byte caps or unknown outcome closes the session; no automatic
retry or replay. A pre-execute rejection reports `UnknownOutcome=false`, while a
failure after attempted execute reports true (including result decoding failure).
No remote/TLS or general SQL authorization claim; trusted templates only.

```wang
var parameters: List<Mysql.PreparedParameter> = List.New();
parameters.Push(Mysql.Int64Parameter(7));
const result = client.QueryPrepared("SELECT name FROM players WHERE id=?", parameters, 8, 1);
if (result.Ok && result.Rows.Len() == 1) {
    Io.Println(Json.AsString(result.Rows.Get(0).Get(0)));
}
```

Actual cached MariaDB 11.8.10 ARM64 in a fresh disposable Kiri container (one
CPU, 384 MiB, dynamic localhost only) passed both Mac VM and standalone
native AOT: all signed integer widths including int64 minimum, uint64 limited
to int64 maximum, typed UTF-8 bind and row, empty string versus NULL, explicit
transaction status and rollback, missing rows, previously unsupported decimal/binary
metadata and column limit pre-execution (new typed extension below), row cap/unsigned overflow after
execute and fresh explicit recovery. Two pure tests and one local TCP test
(seven peer modes) passed VM/native; adjacent bounded-session two tests also
passed. Strict package and integration ownership checks passed. Compiler
SHA-256 `546a9c5a0192a0744d10e1406d94ca2b725a31470b21178aa0e72239a69e60d1`.
`integration/RunPreparedSelect.sh` removes only its own container and scratch.
No Oracle MySQL, remote server/TLS, or cross-platform production claim.

## Exact DECIMAL and raw binary prepared parameters/results

`DecimalParameter(value, precision, scale)` binds NEWDECIMAL as exact
canonical base-10 text, without float conversion. Precision 1–65, scale
0–38 and ≤precision, exactly that many fractional digits, integer digits
within declared precision (DECIMAL(M,M) allows one leading zero), no plus,
exponent, leading integer zeros, implicit rounding or malformed ASCII.
The parameter contract validates the supplied value/precision/scale; the
server's target schema and SQL mode decide its own conversion/rounding.
`BytesParameter(bytes)` binds BLOB bytes up to 64 KiB, including NUL and
non-UTF8; empty bytes and `NullParameter()` are distinct.

`BoundedSession.QueryPreparedTyped` returns `TypedQueryResult` with
`PreparedValue.Kind` = `int64|string|decimal|bytes|null`, exact
`Integer`, `Text` and raw `Data:bytes`, plus `PreparedColumn` metadata
including original collation, flags, column length, decimal precision and
scale. NEWDECIMAL validates declared precision/scale, unsigned negative
rejection and exact textual digits, never a float. BLOB/VARBINARY/BINARY with
binary charset are raw bytes, including embedded NUL/non-UTF8 and server
fixed-width padding, bounded by metadata and session packet/row/byte limits.
Text collations retain strict UTF8 validation; unsupported types remain
explicit errors. `DecodePreparedTypedRow` is the corresponding pure decoder.
Pre/post-execute metadata is checked; malformed/oversized result after
dispatch fails closed with no partial rows, same known/unknown/no-replay
contract.

Existing `QueryPrepared` and `DecodePreparedRow` retain JSON scalar API:
decimal is the exact text string, binary is **lowercase hex** (not text and
not decoded UTF8), null remains JSON null. Inspect `PreparedColumn.Kind`;
prefer typed rows for raw bytes and to avoid hex materialization. No
float/date/time/enum/set/general binary types, TLS or remote guarantee.

Actual cached disposable MariaDB 11.8.10 ARM64 Kiri (one CPU/384 MiB, dynamic
localhost) passed Mac VM/native AOT: DECIMAL(65,38) exact signed text,
unsigned DECIMAL(6,2), DECIMAL(M,M), scale-zero whole, raw BLOB NUL/non-UTF8,
BINARY zero padding, empty VARBINARY and SQL NULL, typed DML binds,
transaction/independently observed commit, rejected local decimal before
dispatch, duplicate error/uncertainty and explicit fresh recovery. Legacy
JSON typed metadata and exact hex/text mapping verified. Adjacent actual
prepared SELECT fixture again passed VM/native signed integers/UTF8/null/
empty, unsupported float/date metadata, row/column cap and reconnect.
Two new pure tests plus five adjacent row/session tests passed independently
VM/native; strict package and both integration consumers passed. Compiler
SHA-256 `0f590264dd981e5ed89134564013dd07202814c3530a22d99e8da4943820d84b`.
`integration/RunPreparedTypes.sh` executes both fixtures in its own temporary
MariaDB container and removes that exact container and build scratch.
No existing database, TLS, remote Oracle MySQL or cross-platform production
acceptance claim.

## Owned transport seam for optional secure adapter

The root bounded protocol engine owns a `BoundedTransport` interface for
exact read/write/deadline and close. Plain `ConnectLocalNative` still uses
the checked nonblocking socket path and does not import native TLS.
`AuthenticateNative(..., requireTls=true)` is a trusted transport-adapter
entry, not a public claim of encryption on its own. It requires CLIENT_SSL
in the server protocol-10 greeting, sends only the fixed 32-byte SSLRequest
(packet sequence 1) before calling the adapter's authenticated TLS upgrade,
and constructs/sends the user/auth response only **after** upgrade success
(sequence 2). No SSL capability, upgrade error or unsupported auth plugin
closes; no plaintext fallback. The adapter must implement verified CA/name
TLS and retain ownership, deadlines and exact byte reads. The root transport
seam must not be used with untrusted/misrepresenting adapters.

Strict VM/native SSLRequest mock (three modes) proves exact request and
credential ordering, absent TLS capability and failed upgrade no dispatch,
successful mock sequence. This is protocol-order evidence, **not** actual
encrypted server connection. Actual previous MariaDB11.8.10 disposable local
DECIMAL/raw/typed SELECT fixtures both rerun Mac VM/native after interface
refactor, strict package/consumers; compiler SHA-256
`03887cea65437659de5353711e527cf0f9e20fe32ae8a10c558485a8681774da`.
No existing database touched; optional native TLS adapter gate is separate.

### Optional verified native TLS child

The same repository's [tls package](tls/README.md) provides explicit
`wang-mysql-tls.ConnectTlsNative` for a native Linux x64 TLS1.3 verified
SSLRequest transport. Root remains portable plaintext and does not import TLS.
Use same-snapshot root/child installed application lock and trusted raw TLS
archive. No DNS, downgrade, remote Oracle modern authentication or general
production guarantee. See the child for exact scoped proof.

Actual cold-installed [TLS child proof](tls/README.md) at same-snapshot
`af0be60a5d17c67b7bbae1f50db364ef97c73a4f`: verified native x64 TLS1.3
required server MariaDB11.8.10, 10 sessions, wrong CA/name/password,
independent plaintext rejection and confirmed typed DECIMAL/BLOB/UTF8
transaction. Exact disposable Kiri network/container and cold cache removed.

Optional TLS child now reuses the core tlsraw transport: actual shared-pipe TLS-only disposable MariaDB11.8.10, typed transaction and negative trust/auth checks pass on native Linux x64; new exact cold same-snapshot package gate passed. Root remains TLS-free. See tls/README.md.

### Modern MySQL caching_sha2_password opt-in TLS authentication

The separate `tls` child adds `ConnectTlsCachingSha2(address, trustedName, caDer, user, password, database, timeoutMs, maxReplyBytes)` under the mandatory verified TLS1.3 no-ALPN transport. Legacy `ConnectLocalNative` remains explicit local-only native-password and rejects the modern plugin; `ConnectTlsNative` is unchanged. Root `CachingSha2PasswordResponse` computes the exact SHA256 challenge response (secret-derived, never log), and `AuthenticateCachingSha2Tls` is a trusted adapter seam, not encryption by itself. No credential material generated before successful TLS upgrade; complete auth sends NUL-terminated password only in verified TLS. Exact 20-byte nonce/plugin, protocol4.1 SSLRequest, sequence/deadline limits, at most one same-plugin auth switch, fast `0103` then final checked OK, full `0104` once then final OK, direct checked OK allowed. No native-password downgrade, RSA key request/fallback, plaintext modern auth, retry or repeated full password. NUL-containing passwords invalid for modern full auth. Explicit caller-selected auth mode, no implicit fallback. See [official protocol](https://dev.mysql.com/doc/dev/mysql-server/latest/page_caching_sha2_authentication_exchanges.html) and [server connector guidance](https://dev.mysql.com/blog-archive/preparing-your-community-connector-for-mysql-8-part-2-sha256/).

Actual Wang1.0.10 b0f1664c compile strict, new `CachingSha2Tls.test.wang` 2/2 each Mac VM/native (16 in-memory protocol modes and exact independent SHA256 vector) plus adjacent TLS upgrade1/1 and bounded native-password3/3 each. Independent native Linux x64 Go TLS synthetic protocol-10 peer21/21 with fast/full/switch/empty/direct OK followed by synthetic transaction controls, wrong trust/name/credential, wrong plugin/no SSL/malformed greeting/plaintext/invalid options, downgrade/repeated full/fast-then-full/unknown stage/sequence/trailing bytes/deadline; no reconnect/replay or credential sent before verified trust. Existing MariaDB native-password actual proof remains historical. Local Oracle MySQL 8.4.5 and9.3.0 binaries cannot start due missing installed Abseil dynamic library; cached Kiri contains MariaDB only. **No actual Oracle MySQL server compatibility/modern live auth claim**, no dependency install or real database touched. Exact native fixture details in tls/README.md.

Generated [API reference](docs/Api.md): checked signatures and explicitly scoped bilingual behavior.

Optional [bounded local single-owner pool](pool/README.md) shares the recoverable typed root driver. Actual explicit stock CWANG=0 Linux amd64 target guest with cached MariaDB11.8.10; exact COM_RESET_CONNECTION + original COM_INIT_DB + fixed UTF8 collation, stale/cross-owner/active rollback/unknown close and independent typed SQL. No TLS pool adapter; separate `tls` child official bundled stock0 now verified.

The [optional verified TLS child](tls/README.md) now passes official bundled `CWANG=0` Linux amd64 target with no external C toolchain or TLS archive: independent SHA2 synthetic21/21 and separate actual TLS-only cached MariaDB11.8.10 ten sessions, wrong trust/auth/plaintext refusal and independently committed typed row. Exact root/member cold lock unchanged; prior external archive receipts historical. No production, live Oracle, TLS pool or other platform claim.

## Canonical source / 规范源码

Mac strict retirement compiler19f2689062bb CWANG=0: root ownership clean, 18/18 local synthetic VM actual, optional same-source child graphs ownership clean and pool 2/2 local admission/no replay; 145 compiler API entries regenerated. Use Mysql, MysqlPool, MysqlTls canonical dependency keys and exact root entry `src/Lib.wang`. Historical native/live DB receipts retain their exact source/lock; no new live DB or native claim.
