# ACE I²C 配置接口

对外使用 `module_a` 和 `module_b` 的 `i2c_scl`、`i2c_sda` 端口。SCL 由控制器驱动，SDA 为开漏，板级需要上拉。A、B 接在同一组 I2C 总线上，通过地址区分：默认 7 位地址为 A = `0x30`、B = `0x31`，可用 `I2C_ADDR` 参数覆盖。DV 集成用例使用一个 I2C controller，根据访问的模块选择对应设备地址。复位由 `areset_n` 提供。目标使用各自的 `aclk` 同步采样 SCL/SDA，不进行时钟拉伸。SCL 的每个高、低电平至少维持 8 个 `aclk` 周期，配置期间 `aclk` 要保持运行。

保留原寄存器偏移和位定义。寄存器偏移为 16 位，高字节先发，仅接受 12 位范围内的 4 字节对齐地址。每次访问一个 32 位寄存器，数据低字节先发。

- 写入：START → 设备地址+W → 偏移高字节 → 偏移低字节 → 4 字节数据 → STOP。第 4 个数据字节接收后执行一次寄存器写。未定义偏移在第 4 个数据字节处 NACK，数据不足四字节时停止不会提交。
- 读出：START → 设备地址+W → 两个偏移字节 → repeated START → 设备地址+R → 4 字节数据 → STOP。读地址阶段捕获一份寄存器快照。控制器 ACK 前 3 个数据字节，末字节 NACK。未定义偏移在读地址处 NACK。
- 例如向 A 的 `0x0004` 写 `0x03A50497`，发送的偏移和数据字节依次是 `00 04 97 04 A5 03`。

默认硬件通过 SCL/SDA 访问原寄存器。现有 DV/UVM 和 ACE 定向回归使用 `ACE_CFG_TEST_PORT` 直接驱动同一寄存器访问逻辑，保留原用例的配置时序、ACE 激励及判定。I²C 引脚用例单独验证配置协议，编译时不定义该宏。

使用服务器 VCS 运行 A/B I²C 引脚测试，无需 CLCI：

```bash
bash dv/sim/run_cache_snoop_fix.sh --i2c
```

通过标记为 `ACE_I2C_PASS`。

要验证接口替换后的完整双 Die 路径，使用同一工程、同一 CLCI 和 ROM 依次运行这两条：

```bash
bash dv/sim/run.sh smoke 0 1 +TX_TARGET=64
bash dv/sim/run.sh i2c_smoke 0 1 +TX_TARGET=64
```

`i2c_smoke` 通过两端 SCL/SDA 写入并读回原有配置，启停 ACE 后经 I²C 核对状态和计数。它沿用普通 smoke 的 ACE 通道检查和排空条件。仿真 I²C 控制器使用加速数字时序。由于停发命令需要串行传输，`TX_TARGET` 是最低事务数，两轮实际完成数量可能不同。确认日志包含 `DV_CONFIG_TRANSPORT=I2C`，并以启动脚本最后的 `SIMULATION_RESULT` 和 `REPORT_RESULT` 为准。

当前 DV/UVM 的结果判定沿用旧版方式：CLCI 模型中带 `[generic_sync_bit]` 的 `Error` 行不作为
测试失败，其他 `Error`/`Fatal` 仍判失败。该处理不修改 CLCI IP，日志中仍会保留模型输出。问题分析见
[CLCI RX empty 状态跨时钟问题分析](clci_empty_sum_cdc_analysis.md)。
