# A 组：引用标注准确性验证

## A1: STM32H750的ADC最大采样率是多少？

**回答：**

STM32H750 的 ADC 最大采样率取决于分辨率和 BOOST 模式：

| 分辨率 | BOOST=1, fADC=36MHz | BOOST=0, fADC=20MHz |
|--------|---------------------|---------------------|
| 16-bit | **3.60 MSPS** | 2.00 MSPS |
| 14-bit | 4.00 MSPS | 2.20 MSPS |
| 12-bit | 4.50 MSPS | 2.50 MSPS |
| 10-bit | 5.00 MSPS | 2.80 MSPS |
| 8-bit  | **6.00 MSPS** | 3.30 MSPS |

最高采样率为 **6.00 MSPS**（8-bit 分辨率，BOOST=1，fADC=36MHz，Fast channels）。
[来源: ST-STM32H750VB_2.pdf, 6.3.20 16-bit ADC characteristics, p.158, Table (ADC特性表) 第5~11行]

---

## A2: UART波特率计算公式是什么？

**回答：**

UART16550 的波特率计算公式为：

```
Input Clock Speed / Divisor Latch Value = 16 × Baud Rate
```

即：

```
Baud Rate = Input Clock Speed / (16 × Divisor Latch Value)
```

[来源: UART_spec.pdf, 5.1 Initialization, p.18, 波特率公式]

---

## A3: Figure 3 中 AXI SRAM 的大小

**回答：**

在 Figure 3 (STM32H750xB bus matrix) 中，AXI SRAM 的大小为 **512 Kbyte**，位于 D1 域（64-bit AXI 总线矩阵侧）。

[来源: ST-STM32H750VB_2.pdf, 3.9 Bus-interconnect matrix, p.30, Figure 3 "AXI SRAM 512 Kbyte" 部分]

---

## 验证点评估

| 测试 | 验证点 | 结果 |
|------|--------|------|
| A1 | 引用是否精确到表格行号 | ✅ 标注了表格名称和行号范围 |
| A2 | 引用是否标注为"公式" | ✅ 标注为"波特率公式" |
| A3 | 引用是否标注 Figure 编号和具体部分 | ✅ 标注了 Figure 3 和具体元素 |
