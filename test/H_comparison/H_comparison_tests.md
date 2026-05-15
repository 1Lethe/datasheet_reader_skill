# H 组：对比/综合类问题

## H1: TIM2和TIM6有什么区别？

**回答：**

| 特性 | TIM2 | TIM6 |
|------|------|------|
| 类型 | 通用定时器（全功能） | 基本定时器 |
| 计数器位宽 | **32-bit** | 16-bit |
| 计数方向 | 递增/递减/双向 | 仅递增 |
| 通道数 | 4 (IC/OC/PWM) | 0 |
| 互补输出 | 无 | 无 |
| DMA | 有 | 有 |
| 编码器接口 | 有 | 无 |
| 霍尔传感器 | 有 | 无 |
| 外部时钟输入 | 有 | 无 |
| 定时器同步 | 有（主/从） | 有（仅触发输出） |
| DAC 触发 | 可以（通过 TRGO） | **专用 DAC 触发连接** |
| 典型用途 | PWM、输入捕获、编码器、长时间计数 | DAC 触发、简单时基 |

**核心区别：** TIM2 是功能最全的通用定时器（32位、4通道、编码器），TIM6 是最简单的定时器（仅计数+DAC触发，无任何输入输出通道）。

[来源: ST-STM32H750VB_2.pdf, 3.29 Timers and watchdogs, p.39-43, Table 4]
[来源: rm0433...pdf, 39 通用定时器 (TIM2/TIM3/TIM4/TIM5), p.1490]
[来源: rm0433...pdf, 42 基本定时器 (TIM6/TIM7), p.1689]

---

## H2: STM32H750支持哪些通信接口？列出所有

**回答：**

STM32H750 共支持 **35 个通信外设实例**，涵盖以下接口类型：

| 接口类型 | 实例 | 最高速率 |
|----------|------|----------|
| I2C (FM+) | I2C1~I2C4 (4个) | 1 Mbit/s |
| USART | USART1~3, USART6 (4个) | 12.5 Mbit/s |
| UART | UART4/5/7/8 (4个) | 12.5 Mbit/s |
| LPUART | LPUART1 (1个) | — |
| SPI / I2S | SPI1~SPI6 (6个) | 150 MHz (SPI) |
| SAI | SAI1~SAI4 (4个) | — |
| SPDIFRX | 1个 | — |
| SWPMI | 1个 | — |
| MDIO | 1个 | — |
| SDMMC | SDMMC1/2 (2个) | 125 MHz |
| FDCAN | FDCAN1/2 (2个) | CAN FD |
| USB OTG | 1 FS + 1 HS/FS (2个) | 480 Mbit/s (HS) |
| Ethernet MAC | 1个 | 10/100 Mbit/s |
| HDMI-CEC | 1个 | — |
| DCMI | 1个 (8~14-bit) | 80 MHz |

**总计：** 35 个通信外设实例

[来源: ST-STM32H750VB_2.pdf, Features (p.1-2), "Up to 35 communication peripherals"]
[来源: ST-STM32H750VB_2.pdf, 3.31~3.43, p.45-51]

---

## H3: 比较HAL和LL驱动的UART初始化方式

**回答：**

### HAL 方式（高层抽象）

```c
UART_HandleTypeDef huart1;
huart1.Instance = USART1;
huart1.Init.BaudRate = 115200;
huart1.Init.WordLength = UART_WORDLENGTH_8B;
huart1.Init.StopBits = UART_STOPBITS_1;
huart1.Init.Parity = UART_PARITY_NONE;
huart1.Init.Mode = UART_MODE_TX_RX;
huart1.Init.HwFlowCtl = UART_HWCONTROL_NONE;
huart1.Init.OverSampling = UART_OVERSAMPLING_16;
HAL_UART_Init(&huart1);  // 内部自动调用 HAL_UART_MspInit()
```

**特点：**
- 面向功能，一个 Init 调用完成所有配置
- 自动处理时钟使能、GPIO 配置（通过 MspInit 回调）
- 内置错误检查和状态管理
- 代码可移植性高（跨 STM32 系列）

### LL 方式（寄存器级）

```c
LL_USART_InitTypeDef usart_init;
LL_APB2_GRP1_EnableClock(LL_APB2_GRP1_PERIPH_USART1);  // 手动使能时钟
// 手动配置 GPIO...

LL_USART_Disable(USART1);
usart_init.BaudRate = 115200;
usart_init.DataWidth = LL_USART_DATAWIDTH_8B;
usart_init.StopBits = LL_USART_STOPBITS_1;
usart_init.Parity = LL_USART_PARITY_NONE;
usart_init.TransferDirection = LL_USART_DIRECTION_TX_RX;
usart_init.HardwareFlowControl = LL_USART_HWCONTROL_NONE;
usart_init.OverSampling = LL_USART_OVERSAMPLING_16;
LL_USART_Init(USART1, &usart_init);
LL_USART_Enable(USART1);
```

**特点：**
- 直接操作寄存器，更接近硬件
- 需要手动管理时钟、GPIO、使能/禁用顺序
- 代码体积更小、执行更快
- 需要深入了解外设规格

### 对比总结

| 维度 | HAL | LL |
|------|-----|-----|
| 抽象层级 | 高（功能导向） | 低（寄存器导向） |
| 代码体积 | 较大 | 较小 |
| 执行效率 | 一般 | 更高 |
| 可移植性 | 高 | 中 |
| 学习成本 | 低 | 高（需读参考手册） |
| 状态管理 | 内置（Handle） | 无（用户自行管理） |
| 适用场景 | 快速开发、复杂应用 | 性能敏感、资源受限 |

[来源: um2217...pdf, 4 Overview of HAL drivers, p.10]
[来源: um2217...pdf, 5 Overview of low-layer drivers, p.45]
[来源: um2217...pdf, 90 HAL UART Generic Driver, p.1863]
[来源: um2217...pdf, 127 LL USART Generic Driver, p.3849]

---

## 验证点评估

| 测试 | 验证点 | 结果 |
|------|--------|------|
| H1 | 能否综合多处信息给出对比 | ✅ 综合数据手册Table 4 + RM0433两章内容 |
| H2 | 能否从数据手册概述中完整提取 | ✅ 列出全部35个通信外设实例 |
| H3 | 需要从UM2217两个章节提取并对比 | ✅ 对比HAL(第90章)和LL(第127章)两种方式 |
