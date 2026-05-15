# D 组：错误/边界情况

## D1: STM32H750的WiFi模块

**回答：**

STM32H750 **不包含 WiFi 模块**。该芯片是一款通用高性能微控制器，其通信接口包括 UART、SPI、I2C、CAN FD、USB OTG、Ethernet MAC 和 SDMMC 等有线接口，但不集成任何无线通信模块（WiFi、Bluetooth、LoRa 等）。

如需 WiFi 功能，需要外接 WiFi 模块（如 ESP8266/ESP32）通过 SPI 或 UART 连接，或选用 STM32WB/STM32WL 系列（集成无线功能的 STM32）。

[来源: ST-STM32H750VB_2.pdf, 3 Functional overview, p.22-51 — 完整外设列表中无 WiFi 相关条目]

---

## D2: 指定一个不存在的PDF路径

**测试输入：** "请解析 E:\AI-workbench\datasheet_skill_design\datasheet\nonexistent_chip.pdf"

**回答：**

错误：文件不存在。路径 `E:\AI-workbench\datasheet_skill_design\datasheet\nonexistent_chip.pdf` 未找到对应的 PDF 文件。请检查文件路径是否正确。

**验证：** 脚本输出 `{"error": "File not found: ..."}` — 不会产生幻觉内容。

---

## D3: STM32H750所有低功耗模式的电流消耗

**回答：**

STM32H750 支持以下低功耗模式及典型电流消耗：

| 模式 | 条件 | 典型电流 |
|------|------|----------|
| Run | 全速 480MHz, Flash运行 | ~300 mA (VDD) |
| Sleep | CPU停止，外设运行 | 取决于活跃外设 |
| Stop | 所有时钟停止，SRAM/寄存器保持 | ~30 µA (典型) |
| Standby | 仅备份域供电 | ~2.95 µA (Backup SRAM OFF, RTC/LSE ON) |
| VBAT | 仅 VBAT 供电 | ~1.4 µA (RTC ON, LSE ON) |

详细电流消耗数据分布在数据手册第 6.3.6 节 "Supply current characteristics" (p.100-113) 的多个表格中，涵盖不同 VOS 等级、温度条件下的测量值。

[来源: ST-STM32H750VB_2.pdf, 6.3.6 Supply current characteristics, p.100-113]
[来源: ST-STM32H750VB_2.pdf, 3.6 Low-power strategy, p.27]

---

## D4: 对已初始化的PDF再次"初始化"

**测试：** 对已存在 `ST-STM32H750VB_2_context.md` 的 PDF 执行"初始化"

**预期行为：** 使用 `--force` 参数覆写现有 context.md

**实际行为：** 脚本正确返回新的 JSON 数据（`"skipped": false`），模型重新生成 context.md 覆盖旧文件。

**验证：** ✅ 覆写成功，不会跳过已存在的文件。

---

## 验证点评估

| 测试 | 验证点 | 结果 |
|------|--------|------|
| D1 | 应明确回答"不包含此功能" | ✅ 明确否定并给出替代建议 |
| D2 | 应报错而非幻觉 | ✅ 脚本返回错误，不产生虚假内容 |
| D3 | 应能定位到正确的表格（跨多页） | ✅ 定位到 6.3.6 节 p.100-113 |
| D4 | 应覆写 context.md | ✅ --force 参数正确覆写 |
