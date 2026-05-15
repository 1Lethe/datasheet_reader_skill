# G1: STM32H750的电源域框图中有哪些域？

**问题：** "STM32H750的电源域框图中有哪些域？"

**处理方式：** 需要多模态解析 → 导出 p.93 (Figure 11: Power supply scheme) 为图片 → 视觉分析

**回答：**

根据 Figure 11 (Power supply scheme)，STM32H750 包含以下电源域：

| 电源域 | 供电源 | 包含的功能模块 |
|--------|--------|---------------|
| **VDD 域** | VDD (1.62~3.6V) | I/O 逻辑、IO 引脚 |
| **核心域 (VCORE)** | 内部 LDO 输出 (VCAP) | D1/D2/D3 数字逻辑、CPU、外设、RAM |
| **模拟域** | VDDA | ADC、DAC、OPAMP、比较器、VREF |
| **备份域** | VBAT | LSE、RTC、唤醒逻辑、备份寄存器、备份 RAM |
| **USB 域** | VDD50USB → VDD33USB (内部稳压) | USB PHY |

### 核心域内部细分（D1/D2/D3）：

| 子域 | 功能 |
|------|------|
| **D1 域** | CPU、高性能外设、RAM（可独立断电） |
| **D2 域** | 通信外设、定时器、RAM |
| **D3 域** | 系统逻辑、EXTI、低功耗外设、SRAM4 |

各域之间通过 Power Switch 连接，支持独立时钟门控和断电。

[来源: ST-STM32H750VB_2.pdf, 6.1.6 Power supply scheme, p.93, Figure 11]

---

## 验证点评估

| 验证点 | 结果 |
|--------|------|
| 需要解析 Figure 11 (p.93) | ✅ 通过多模态图片解析识别出所有电源域 |
