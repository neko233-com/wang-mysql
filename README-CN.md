# wang-mysql

[English](README.md) | 简体中文

Wang MySQL SQL 构造器与部分文本协议客户端，使用十六进制形式安全传输二进制包，不是生产级驱动。

## 当前范围

- `EscapeString`、`QuoteString`、`QuoteIdentifier`、`Select`、`InsertInto`、`Update`、`DeleteFrom`。`Where` 仅接受可信 SQL 片段；构造器不是服务端参数绑定。
- `Connect`、`Exec`、`Query`、`Close`：明文 TCP、协议 10、`mysql_native_password` 与 AuthSwitch、文本查询/结果集基础能力。
- `DecodeOkPacket`：校验 protocol-41 OK 包，`Affected` 精确支持带长度编码的 2/3/8 字节有符号 64 位计数，拒绝 NULL、保留标签、非法十六进制、截断和溢出。收到非法 OK 包或发生短写后主动关闭连接，拒绝后续命令。
- 链式构造器明确标记 `@ReturnsSelf` 所有权约定。

尚未支持或验证：TLS、`caching_sha2_password`、二进制预处理语句、服务端参数绑定、文本结果区分 NULL、全面异常包/不完整网络读恢复、连接池、多结果集及生产环境兼容性。现有客户端仍有畸形或截断网络包触发 panic 的路径，仅用于可信隔离连接。不接收不可信 SQL 片段，不记录含密码 DSN。

## 验证

Wang 1.0.9（macOS arm64）：`wang test tests -j 1 --strict` 与 `wang test tests --native -j 1 --strict` 各 5 项通过；native 只验证离线逻辑。一次独立 localhost 模拟协议测试使用 `integration/OkPacketLoopback.wang`，验证空密码握手、精确请求字节、70000 行受影响、非法 OK 包拒绝并关闭连接。本轮没有实际 MySQL 服务或 TLS 验收。真实服务集成测试需单独配置，未纳入以上离线组。
