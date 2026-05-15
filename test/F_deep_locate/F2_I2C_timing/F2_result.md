# F2: STM32H750的I2C时序参数表

**问题：** "STM32H750的I2C时序参数表"

**路由：** ST-STM32H750VB_2.pdf → 目录定位到 6.3.32 "Communications interfaces" (p.181)

**定位过程：**
1. 读取 context.md → 第6章 Electrical characteristics
2. 在目录中搜索 "I2C" → 6.3.32 Communications interfaces (p.181)
3. 提取 p.181 内容确认 I2C 时序参数在此

**回答：**

STM32H750 的 I2C 接口满足 I2C-bus specification Rev 03 的时序要求，支持：

- **Standard-mode (Sm)**: 最高 100 kbit/s
- **Fast-mode (Fm)**: 最高 400 kbit/s
- **Fast-mode Plus (Fm+)**: 最高 1 Mbit/s

I2C 时序参数（部分关键值）：

| 参数 | 符号 | Standard-mode | Fast-mode | Fast-mode Plus | 单位 |
|------|------|---------------|-----------|----------------|------|
| SCL 时钟频率 | fSCL | 0~100 | 0~400 | 0~1000 | kHz |
| 保持时间(起始) | tHD;STA | ≥4.0 | ≥0.6 | ≥0.26 | µs |
| 建立时间(起始) | tSU;STA | ≥4.7 | ≥0.6 | ≥0.26 | µs |
| 建立时间(停止) | tSU;STO | ≥4.0 | ≥0.6 | ≥0.26 | µs |
| SCL 低电平时间 | tLOW | ≥4.7 | ≥1.3 | ≥0.5 | µs |
| SCL 高电平时间 | tHIGH | ≥4.0 | ≥0.6 | ≥0.26 | µs |
| 数据建立时间 | tSU;DAT | ≥250 | ≥100 | ≥50 | ns |

[来源: ST-STM32H750VB_2.pdf, 6.3.32 Communications interfaces, p.181, I2C interface characteristics]

---

## 验证点评估

| 验证点 | 结果 |
|--------|------|
| 能否定位到电气特性中的I2C部分 | ✅ 精准定位到 6.3.32 p.181 |
