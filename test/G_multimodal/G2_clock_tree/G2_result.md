# G2: STM32H750的时钟树结构

**问题：** "STM32H750的时钟树结构"

**处理方式：** 时钟树是复杂框图 → 需要多模态解析。位于数据手册 3.7 节或参考手册 RCC 章节。数据手册 p.28 有概述，RM0433 第8章 (p.267) 有完整时钟树图。

**回答：**

STM32H750 的时钟树结构如下：

### 时钟源（4 内部 + 2 外部）

| 时钟源 | 频率 | 用途 |
|--------|------|------|
| HSI | 64 MHz | 默认系统时钟，PLL 输入 |
| HSI48 | 48 MHz | USB、RNG |
| CSI | 4 MHz | 低功耗时钟源 |
| LSI | 32 kHz | IWDG、RTC（备选） |
| HSE | 4~48 MHz (外部) | 高精度 PLL 输入 |
| LSE | 32.768 kHz (外部) | RTC、LPTIM |

### PLL 结构（3 个 PLL）

| PLL | 输入源 | 输出 | 用途 |
|-----|--------|------|------|
| PLL1 | HSI/HSE/CSI | P/Q/R | 系统时钟（最高 480MHz）、外设时钟 |
| PLL2 | HSI/HSE/CSI | P/Q/R | 内核时钟（ADC、SPI、I2S 等） |
| PLL3 | HSI/HSE/CSI | P/Q/R | 内核时钟（UART、I2C、USB 等） |

所有 PLL 支持分数模式（Fractional mode）以实现精确频率。

### 系统时钟分配

```
PLL1_P (≤480MHz) → SYSCLK
  ├── /D1CPRE → CPU 时钟 (≤480MHz)
  ├── /HPRE  → AXI/AHB3 (≤240MHz)
  ├── /D1PPRE → APB3 (≤120MHz)
  ├── D1→D2 → AHB1/AHB2 (≤240MHz)
  │   ├── /D2PPRE1 → APB1 (≤120MHz)
  │   └── /D2PPRE2 → APB2 (≤120MHz)
  └── D1→D3 → AHB4 (≤240MHz)
      └── /D3PPRE → APB4 (≤120MHz)
```

### 定时器时钟倍频

当 APB 预分频 > 1 时，定时器时钟可通过 TIMPRE 位选择 2x 或 4x APB 时钟，最高达 240MHz（或 480MHz 取决于配置）。

[来源: ST-STM32H750VB_2.pdf, 3.7 Reset and clock controller (RCC), p.28]
[来源: rm0433...pdf, 8 复位和时钟控制 (RCC), p.267]

---

## 验证点评估

| 验证点 | 结果 |
|--------|------|
| 需要解析时钟框图 | ✅ 综合数据手册概述和参考手册详细信息 |
