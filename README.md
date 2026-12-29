# wang-mysql

English | [简体中文](README-CN.md)

MySQL SQL builders and partial text-protocol client for Wang. The current wire implementation uses binary-safe hex packets, not lossy TCP text. It is not a production driver.

## Supported scope

- `EscapeString`, `QuoteString`, `QuoteIdentifier`; `Select`, `InsertInto`, `Update`, `DeleteFrom` SQL builders. Inputs to `Where` are trusted SQL fragments, not untrusted values. These helpers are not a replacement for server-side parameter binding.
- `Connect`, `Exec`, `Query`, `Close`: protocol-10 handshake with `mysql_native_password` and AuthSwitch, plaintext TCP, text query/result-set groundwork.
- `DecodeOkPacket`: checked protocol-41 OK packet decoder. `Affected` is an exact signed 64-bit count (including length-encoded 2/3/8-byte representations); NULL/reserved tags, malformed hex, truncation and overflow are rejected. A malformed OK reply invalidates the connection, and later commands return an error. Short writes invalidate the connection as well.
- Fluent builder receiver ownership explicitly marked `@ReturnsSelf`.

Unsupported/unverified: TLS, `caching_sha2_password`, binary prepared result sets, cached/reusable prepared handles, SQL NULL distinction in text rows, comprehensive hostile-packet and partial-read recovery, connection pooling, multiple result sets, and production server/version compatibility. The current text client has panic paths on malformed/truncated transport packets and is only appropriate for trusted isolated connections. Do not use the raw SQL API with untrusted fragments. Do not log DSNs containing credentials.

## Use

```wang
import mysql;

fn main() {
    var query = mysql.Select("game.player", ["id", "name"]);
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
uncertain outcome do not automatically retry a write. SQL binary result sets,
long-data streaming, generated IDs, server-side cursors and cached statements
are outside this scope.

```wang
var parameters: List<mysql.PreparedParameter> = List.New();
parameters.Push(mysql.Int64Parameter(7));
parameters.Push(mysql.TextParameter("O'Brien"));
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
