# wang-mysql

English | [简体中文](README-CN.md)

MySQL SQL builders and partial text-protocol client for Wang. The current wire implementation uses binary-safe hex packets, not lossy TCP text. It is not a production driver.

## Supported scope

- `EscapeString`, `QuoteString`, `QuoteIdentifier`; `Select`, `InsertInto`, `Update`, `DeleteFrom` SQL builders. Inputs to `Where` are trusted SQL fragments, not untrusted values. These helpers are not a replacement for server-side parameter binding.
- `Connect`, `Exec`, `Query`, `Close`: protocol-10 handshake with `mysql_native_password` and AuthSwitch, plaintext TCP, text query/result-set groundwork.
- `DecodeOkPacket`: checked protocol-41 OK packet decoder. `Affected` is an exact signed 64-bit count (including length-encoded 2/3/8-byte representations); NULL/reserved tags, malformed hex, truncation and overflow are rejected. A malformed OK reply invalidates the connection, and later commands return an error. Short writes invalidate the connection as well.
- Fluent builder receiver ownership explicitly marked `@ReturnsSelf`.

Unsupported/unverified: TLS, `caching_sha2_password`, binary prepared statements, server-side parameter binding, SQL NULL distinction in text rows, comprehensive hostile-packet and partial-read recovery, connection pooling, multiple result sets, and production server/version compatibility. The current text client has panic paths on malformed/truncated transport packets and is only appropriate for trusted isolated connections. Do not use the raw SQL API with untrusted fragments. Do not log DSNs containing credentials.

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
