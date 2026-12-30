# wang-mysql-pool

可选单所有者 MySQL/MariaDB 本机连接池（legacy mysql_native_password，仅受信任 loopback）。`NewLocalNativePool` 返回不透明 Pool，1–64 个槽，显式租约、查询/执行/事务、释放、清理、关闭。独立 CSPRNG32 字节十六进制种子，拒绝跨池/过期/满池，不等待不重放、无原始 Session 暴露。

仅已知同步 idle 连接复用：同一总期限内精确 COM_RESET_CONNECTION + 原数据库 COM_INIT_DB + 固定 UTF8 排序规则，要求最小 status2 及零影响/警告。活动事务、未知结果、重置失败均关闭，业务必须核对未知结果，不隐式重试或承诺回滚。

实际显式 CWANG=0，空 PATH 构建 Linux amd64 stock ELF，AArch64 Kiri 上匹配 ARM64 MariaDB11.8.10 临时实例与 amd64 目标 guest 共享本机网络命名空间，无外部依赖或公开端口。真实同连接变量/数据库/字符集复位、双租约、回滚、严格类型 CRUD、独立 SQL 一条提交/零残留。VM/WBC 纯测试各通过；旧认证 mock 的 Channel WBC 问题单独跟进。非生产、TLS、多线程或实体 x64 性能证明，官方 TLS stock0 provider 待实际。

公开源码 `381609fec934305ae151c9325acec0daf19e6703` 全新同版本双包 v3 锁 `27dce8bce2b109832722e4d788904363cb119474a3f2acae640b4949add18348`；关闭 Git 网络后严格检查与 CWANG=0 Linux amd64 静态链接通过，锁字节不变；未重复数据库实测。

Canonical source migration checked under CWANG=0 strict19f primary local root/child graph; historical live DB/native receipts are version-bound, not current peer qualification.
