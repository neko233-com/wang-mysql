# wang-mysql

[English](README.md) | 简体中文

Wang MySQL SQL 构造器与部分文本协议客户端，使用十六进制形式安全传输二进制包，不是生产级驱动。

## 当前范围

- `EscapeString`、`QuoteString`、`QuoteIdentifier`、`Select`、`InsertInto`、`Update`、`DeleteFrom`。`Where` 仅接受可信 SQL 片段；构造器不是服务端参数绑定。
- `Connect`、`Exec`、`Query`、`Close`：明文 TCP、协议 10、`mysql_native_password` 与 AuthSwitch、文本查询/结果集基础能力。
- `DecodeOkPacket`：校验 protocol-41 OK 包，`Affected` 精确支持带长度编码的 2/3/8 字节有符号 64 位计数，拒绝 NULL、保留标签、非法十六进制、截断和溢出。收到非法 OK 包或发生短写后主动关闭连接，拒绝后续命令。
- 链式构造器明确标记 `@ReturnsSelf` 所有权约定。

尚未支持或验证：TLS、`caching_sha2_password`、下方有界 SELECT 子集以外的通用二进制预处理结果类型、可长期复用的 statement handle、文本结果区分 NULL、全面异常包/不完整网络读恢复、连接池、多结果集及生产环境兼容性。现有客户端仍有畸形或截断网络包触发 panic 的路径，仅用于可信隔离连接。不接收不可信 SQL 片段，不记录含密码 DSN。

## 验证

Wang 1.0.9（macOS arm64）：`wang test tests -j 1 --strict` 与 `wang test tests --native -j 1 --strict` 各 5 项通过；native 只验证离线逻辑。一次独立 localhost 模拟协议测试使用 `integration/OkPacketLoopback.wang`，验证空密码握手、精确请求字节、70000 行受影响、非法 OK 包拒绝并关闭连接。本轮没有实际 MySQL 服务或 TLS 验收。真实服务集成测试需单独配置，未纳入以上离线组。

## 预处理 DML 与事务生命周期

`ExecPrepared(sql, parameters)` 实际发送 COM_STMT_PREPARE / COM_STMT_EXECUTE /
COM_STMT_CLOSE；支持以 INSERT/UPDATE/DELETE/REPLACE 关键字开头的可信模板和位置 `?`。
`TextParameter`、`Int64Parameter`、`BoolParameter`、`NullParameter` 组成参数列表，二进制绑定，不拼接 SQL。支持零参数写操作。限制 SQL 64 KiB、最多 128 参数、单文本 64 KiB、编码值合计 1 MiB。服务器参数数目须匹配；有结果集的预处理语句读完有限元数据后拒绝而不执行。正确服务器错误/参数数目不匹配会释放 statement，可继续使用连接；检测到帧错误、短写或执行后的意外结果关闭连接，写入结果不确定时不能自动重试。旧版 DML API 不返回二进制结果集（有界 SELECT 见下方）；暂不支持长数据 streaming、生成 ID、cursor、statement cache。

`Begin()`、`Commit()`、`Rollback()` 发送固定事务 SQL；不会隐式重试或提交。事务型存储（本轮 MariaDB InnoDB）在关闭连接时回滚未提交操作，不会撤销已提交事务或自动提交 DDL。Wang 当前二进制 TCP API 在部分网络异常仍可能 panic，明确的校验错误路径与短写可关闭连接，但任意网络异常不能宣称无 trap。TLS 和现代 MySQL 认证仍未支持。

Wang 1.0.9 macOS arm64：定向 VM/Native 各 6/6；`integration/PreparedDml.wang` 严格所有权检查通过。实际隔离 MariaDB 11 ARM64 验证注入形态 Unicode 文本、负 Int64、BOOL、NULL、影响行数、错误/数目不匹配后的继续使用、显式回滚、提交、关闭连接回滚。fixture 仅允许显式自有随机本地端口与临时测试凭据，禁止指向现有数据库；未验证 Oracle MySQL、TLS、Native 实际服务或任意网络异常恢复。


2026-12-29：迁移旧语法 `let` 到 `const`；Mac arm64 严格 VM/native 各 6/6；临时 MariaDB 11.8.10 实例中 PreparedDml 的 VM/原生执行均通过。未验证 Oracle MySQL/TLS。

## 有界本地 native-password 预编译事务

`ConnectLocalNative` 仅接受规范 `127.0.0.1:端口` 及 protocol-10 `mysql_native_password` 明确挑战；不降级、不支持现代 Oracle MySQL 认证、TLS、DNS 或远程凭据。连接/认证共享 1–60000 ms 截止时间，后续操作各自有界，回复总量 128 B–4 MiB、单报文 1 MiB、序号严格校验。凭据、SQL 及服务器原始错误不回显。旧版 API 保持不变。

`Begin`、`ExecPrepared`、`Commit`、`Rollback` 通过 OK 状态确认 idle/transaction/closed；仅可信 DML 模板及绑定参数。PREPARE/参数或元数据失败发生在 EXECUTE 前，`UnknownOutcome=false`；尝试 EXECUTE 或事务控制尤其 COMMIT 后遇到传输、格式或服务器错误（无事务状态），关闭且 `UnknownOutcome=true`，仅报告数值服务器错误码。禁止自动重试或重放。事务服务器 InnoDB 断开回滚不等同于跨业务 exactly-once。

真实隔离 Kiri MariaDB 11.8.10 ARM64（1 CPU/384 MiB，随机本地端口）Mac VM/native 各通过错误认证、类型绑定、独立连接验证提交/回滚、参数不匹配、重复执行错误后关闭、重新显式连接和断开回滚。新增 2 组九个小型 TCP 场景及既有 6 测试 VM/native 各通过；严格所有权通过。仅删除自己的临时容器和构建文件，不改变用户数据库。无 Oracle MySQL、TLS、远程认证、该阶段预编译结果集或生产跨平台结论。

## 有界类型化预编译 SELECT

同一 `BoundedSession.QueryPrepared(sql, parameters, maxColumns, maxRows)`
接收可信 SELECT 模板、类型化绑定、调用者指定 1–128 列、1–4096 行上限，
同时受单次截止时间和总回复字节限制。结果包含列元数据和有序 JSON
标量行，错误不返回部分数据。TINYINT/SMALLINT/MEDIUMINT/INT/BIGINT
保持精确 int64；超出 int64 的 unsigned BIGINT 明确拒绝；支持明确列出的
UTF-8 collation（33/45/46/83/192/224/255），NULL 与空字符串区分。
原始标量阶段曾拒绝 decimal/binary；下方扩展后仍不支持 float/date/time、enum/set、未知字符集、cursor
和多结果集不静默转换。纯解码器为 `DecodePreparedColumn`、
`DecodePreparedRow`。预执行元数据和执行返回元数据核验，终止状态
必须符合显式事务；错误关闭，无部分结果、自动重试或重放。执行前错误
`UnknownOutcome=false`，尝试执行后错误为 true。仍只支持可信本地
native-password，不宣称远程/TLS/通用 SQL 授权或完整数据库兼容。

真实隔离 MariaDB 11.8.10 ARM64 Kiri（1 CPU/384 MiB，动态本地端口）
Mac VM 与原生 AOT 均通过：各 signed 整数最小值、unsigned int64
上限、UTF-8 参数及返回值、NULL/空字符串、显式事务状态与回滚、
空结果、该阶段执行前不支持 decimal/binary（下方扩展）和列数上限、执行后行数上限及
unsigned 溢出、显式重新连接。两个纯解码测试及一组 7 TCP 场景
VM/native 均通过，既有相邻两测试也通过；包和集成严格 ownership
通过。仅清理自己的临时容器及构建文件，未验证 Oracle MySQL/TLS
或跨平台生产。

## 精确 DECIMAL / 原始二进制预编译参数及结果

`DecimalParameter(value,precision,scale)` 以 NEWDECIMAL 精确十进制
文本绑定，不经过浮点数；precision 1–65、scale 0–38 且 ≤precision，
整数位及精确小数位校验，拒绝科学计数法、+、多余前导零、隐式舍入。
DECIMAL(M,M) 允许整数零。参数校验只约束输入；服务端目标字段和 SQL
模式决定自身转换。`BytesParameter(bytes)` ≤64 KiB，保留 NUL、非 UTF-8
及空二进制，与 NULL 不同。

`QueryPreparedTyped` 返回 `PreparedValue.Kind` 分为 int64/string/
decimal/bytes/null，精确 Integer、Text 和原始 Data:bytes；列元数据含
长度、precision/scale。NEWDECIMAL 严格校验数值范围/小数位及 unsigned，
不转浮点；BLOB/VARBINARY/BINARY 按 binary charset 原样保留，包含固定宽度
补零、非 UTF-8。错误不返回部分行，执行后畸形/超限关闭且结果未知，
不自动重放。纯解码器 `DecodePreparedTypedRow`。旧
`QueryPrepared` / `DecodePreparedRow` 保留 JSON 标量兼容，
decimal 为原精确文本，bytes 为小写十六进制文本（非 UTF-8 解码），
NULL 为 JSON null；通过列 Kind 区分，优先新 typed API。
未支持 float/date/time/enum/set、通用二进制类型或远程/TLS。

真实独立 MariaDB 11.8.10 ARM64 Kiri（1 CPU/384 MiB，动态本地端口）
Mac VM/native AOT 均通过：DECIMAL(65,38)、unsigned DECIMAL(6,2)、
DECIMAL(M,M)、scale=0，BLOB 非 UTF-8/NUL、BINARY 补零、
空 VARBINARY/NULL，类型化绑定、事务/独立连接确认提交、本地非法 decimal
未派发、重复错误未知关闭及显式重连。旧 JSON 精确十进制/hex 兼容通过。
相邻实际 SELECT 的整数/UTF-8/NULL/空值、float/date 拒绝及行列上限
VM/native 也通过。新增 2 纯测试及相邻 5 定向 VM/native，严格 ownership。
`integration/RunPreparedTypes.sh` 只清理自有临时容器和构建；无现有用户
数据库、远程 Oracle MySQL、TLS 或跨平台生产保证。

## 可选安全适配器的 owned transport seam

根协议引擎持有独立 `BoundedTransport`（精确读写/截止时间/关闭）。
`ConnectLocalNative` 仍为本地明文 checked socket，不引入 TLS。
可信适配器入口 `AuthenticateNative(...,requireTls=true)` 要求服务端
CLIENT_SSL，先发送固定 32 字节 SSLRequest（seq=1），只有适配器完成
认证 TLS upgrade 才计算/发送 auth response（seq=2）；无 TLS
能力/upgrade 失败/不支持认证插件则关闭，不降级。适配器必须真正
校验 CA/hostname 并遵守 owner/截止时间；不能用于不可信伪造适配器。
根协议 seam 本身不是已加密连接证明。

3 个 SSLRequest mock 模式严格 VM/native 核验顺序与失败不发送凭据。
改造后相邻真实隔离 MariaDB11.8.10 DECIMAL/raw/SELECT 两 fixture
Mac VM/native 仍通过，严格 ownership。可选 native TLS 实际验收
单独进行；未接触用户数据库。

### 可选 native TLS 同仓库子包

[tls 子包](tls/README.md) 提供显式 Linux x64 native TLS1.3 认证
SSLRequest transport，根包保持无 TLS 依赖。使用同一不可变 root/child
应用 lock 及编译器内置可信 TLS 提供器（显式 CWANG=0，不需外部 TLS/解栈 archive 或 C 工具链），禁止 DNS/降级；不宣称现代 Oracle
认证、远程及完整生产保证。

同仓库 `af0be60a5d17c67b7bbae1f50db364ef97c73a4f` cold lock 实际
native x64 TLS1.3 必须的 MariaDB11.8.10 通过 10 次新连接、错误
CA/名称/密码、独立明文拒绝及确认 typed DECIMAL/BLOB/UTF8 事务。
详见 [TLS 子包验收](tls/README.md)，只清理自有内部网络/容器/cache。

可选 TLS 子包已复用核心 tlsraw 传输；实际 TLS1.3 专用临时 MariaDB11.8.10、强类型事务及信任/认证负例 Linux x64 原生验证通过，新同仓精确冷安装验收已通过；根包无 TLS 依赖，见 tls/README.md。

现代 MySQL `caching_sha2_password` 可选 TLS 子包增加 `ConnectTlsCachingSha2`：固定显式可信 CA/名称、先 TLS 验证后才生成挑战或发送完整 NUL 结尾密码，快速/完整/一次同插件切换，最终 OK 才成功。拒绝明文现代认证、RSA 公钥回退、插件降级、重复完整密码、未知报文与超时，不自动重试。Mac VM/native 新2/2 各（16 合成模式），原相邻4/4 各，独立 Linux x64 TLS 合成协议21/21。实际 Oracle MySQL 本机8.4.5/9.3.0 因缺 Abseil 动态库无法启动，未改本机软件或数据库；未宣称真实现代 MySQL 验收。

自动生成 [API 参考](docs/Api.md)：编译器签名及明确范围的双语行为说明。

可选 [本机有界连接池](pool/README-CN.md)，精确重置数据库与 UTF8、单所有者不透明租约，实际 stock CWANG=0 Linux amd64 目标与 ARM64 MariaDB11.8.10 临时实例；无远程 TLS/生产或多线程承诺。

可选 [TLS 子包](tls/README.md) 已通过内置提供器显式 stock CWANG=0 Linux amd64 目标：独立 SHA2 合成协议21/21，真实隔离 MariaDB11.8.10 TLS1.3 十次新会话、错误信任/密码及明文拒绝、独立精确提交行和清理；Git 可用于获取并核对锁定源码，无外部 C 工具链或 TLS archive。无真实 Oracle、TLS 池、多平台或生产宣称。

## Canonical source / 规范源码

Mac strict retirement compiler19f2689062bb CWANG=0: root ownership clean, 18/18 local synthetic VM actual, optional same-source child graphs ownership clean and pool 2/2 local admission/no replay; 145 compiler API entries regenerated. Use Mysql, MysqlPool, MysqlTls canonical dependency keys and exact root entry `src/Lib.wang`. Historical native/live DB receipts retain their exact source/lock; no new live DB or native claim.
