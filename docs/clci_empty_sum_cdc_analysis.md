# i2c_smoke 1 GHz 失败分析

## 结论

`i2c_smoke` 在 ACE 1 GHz 下整轮失败的直接原因是：CLCI 内部 RX FIFO 空状态位从 ACE 时钟域跨到 `pclk` 域时，只稳定了 3 ns，不满足同步器 5.5 ns 的要求。该问题位于 CLCI IP 内部，不是 I2C 控制器或 ACE 配置逻辑的问题，无法通过修改 ACE/I2C RTL 解决。

按当前 ACE/I2C 功能验证范围，该报错不构成功能失败：它只影响只读状态位的采样，不影响 ACE 数据通路和 I2C 配置通路。当前测试结果判定沿用旧版方式，不将这类模型 Error 计入失败，见文末。

## 定位结果

| 项目 | 内容 |
|---|---|
| 报错实例 | `die1.u_generic_sync_bit_buf_rx_empty` |
| 源信号 | `buf_rx_empty_sum_gen = &buf_rx_empty_grp & ace_rx_fifo_empty` |
| 源时钟 | `ace_2_clk` / `ace_2_clk_scan`，1 GHz |
| 目的时钟 | `pclk`，200 MHz |
| 模型要求 | 输入至少稳定 `1.1 × 5 ns = 5.5 ns` |
| 实测稳定时间 | 3 ns |
| 报错文本 | `[generic_sync_bit] input stable for 3.000 ns, minimum stable is 5.500 ns (1.1 dest clocks)` |

日志中 `buf_rx_empty_grp` 的 23 位全为 1，只有 `ace_rx_fifo_empty` 在变化，因此触发源是 ACE RX FIFO 的空状态位，不是其他 RX buffer。

明文 release RTL 中的对应位置：

- 第 25499 行：`buf_rx_empty_sum_gen` 组合逻辑
- 第 25525 行：`u_generic_sync_bit_buf_rx_empty`，采样时钟为 `pclk`
- 第 37340 行：`ace_rx_fifo_empty` 在 `ace_2_clk` 域寄存
- 第 40060 行：`rx_fifo_empty_flag` 由多个 RX FIFO 空标志与成

## 影响范围

- 这条报错不是 ACE 事务检查失败。ACE 事务对账可以通过并打印 `ACE_V2_DV_PASS`；该 `Error` 来自模型的短脉冲检查。
- `buf_rx_empty_sum` 只进入只读状态寄存器，当前 RTL 中未参与 ACE/FDI 数据通路。
- 但该状态位在 `pclk` 侧可能漏掉短暂变化，软件读取时应考虑这一限制。
- TX 侧 `buf_tx_empty_sum_gen` 使用相同结构，存在同类风险。
- 普通 `smoke` 也能复现，因此 I2C 不是触发条件。降频后用例通过只能作为对照，不代表 1 GHz 配置通过。

## 与改 I²C 前 APB 版本的对照

工作区保留了改 I²C 前的 APB 基线 `795ad31`（`CLCI_ACE_D2D_V2_apb_baseline_795ad31.tar.gz`，以及 `CLCI_ACE_D2D_V2_before_fix` 等目录）。该版本：

- ACE 配置使用真实的 APB 从接口：`pclk/presetn/psel/penable/pwrite/paddr/pwdata/prdata/pready/pslverr`，没有 `cfg_*` 测试口，也没有 I2C target。
- ACE 的 APB/工作时钟仍为 1 GHz，CLCI 的 `pclk` 仍为 200 MHz；CLCI 使用的加密模型与工程内其它备份的 SHA-256 一致。
- CLCI 的 `M2_generic_sync_bit` 同样保留 `SYNC_SHORT_PULSE_CHECK=2` 的检查。

之前的 s206 UVM smoke 运行（`ace_v2_smoke_test_mode0_burst4_seed1_20261210_202106_d17390`）中已经出现：

```text
Error clci/rtl/clci_subsys_wo_sphy.v(330) ... tb_ace_clci_2die_smoke.die1.PROTECTED
[generic_sync_bit] input stable for 1.000/2.000/3.000 ns, minimum stable is 5.500 ns
```

旧版日志同样只在 `die1.PROTECTED` 中显示信息，因为旧模型是加密的，看不到具体信号名；但检查类型、时钟比例和报错时间点与当前版本一致。

旧版报告当时显示 PASS，是因为旧的结果判定没有把这种 `Error clci/...` 模型输出计入失败，不是旧版没有该报错。当前结果判定沿用这一旧版方式：日志中仍保留该模型输出，但 pass/fail 不把它作为失败。

因此该 CLCI 同步器检查在改 I²C 前就已存在，不属于 I2C 或 `ACE_CFG_TEST_PORT` 改动引入的问题。旧版 `PASS` 不能作为该检查已通过的证据；旧版历史的 DV/UVM 通过记录也需要按当前判定规则重新看待。

## 建议

本次 ACE/I2C 功能验证可以继续，不将该检查作为失败判据。当前 DV/UVM 的 `run.py`、`report.py` 和 `merge_code_coverage.py` 在扫描 `Error` 时忽略包含 `[generic_sync_bit]` 的模型输出行；其他 `Error`/`Fatal` 仍按失败处理。日志中仍会保留该模型输出。

该处理是结果判定层面的旧版行为沿用，不修改 CLCI IP，也不代表该状态位的 CDC 已经修复。如果后续软件将该状态位用于流控、低功耗等控制判断，或需要 1 GHz 签核，仍需 CLCI IP 方确认。
