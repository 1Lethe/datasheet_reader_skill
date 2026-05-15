# B 组：跨文档智能路由（不指定PDF）

## B1: STM32H750的USART寄存器有哪些？

**路由决策：** 扫描所有 `_context.md` 的"主要内容"部分：
- ST-STM32H750VB_2.pdf → 数据手册，仅有功能概述，无寄存器详情
- rm0433...pdf → 参考手册，第48章"通用同步异步收发器 (USART)" (p.1850)，包含完整寄存器描述
- um2217...pdf → HAL手册，HAL API层面，非寄存器层面

**选择：rm0433（参考手册）第48章**

**回答：**

STM32H750 的 USART 寄存器包括：

| 寄存器 | 全称 | 功能 |
|--------|------|------|
| USART_CR1 | Control Register 1 | 使能、字长、校验、中断使能 |
| USART_CR2 | Control Register 2 | 停止位、时钟配置、LIN |
| USART_CR3 | Control Register 3 | DMA、流控、错误中断 |
| USART_BRR | Baud Rate Register | 波特率分频值 |
| USART_GTPR | Guard Time and Prescaler | Smartcard 模式 |
| USART_RTOR | Receiver Timeout Register | 接收超时 |
| USART_RQR | Request Register | 请求命令 |
| USART_ISR | Interrupt and Status Register | 状态标志 |
| USART_ICR | Interrupt Clear Register | 清除标志 |
| USART_RDR | Receive Data Register | 接收数据 |
| USART_TDR | Transmit Data Register | 发送数据 |
| USART_PRESC | Prescaler Register | 内核时钟预分频 |

[来源: rm0433...pdf, 48 通用同步异步收发器 (USART), p.1850]

---

## B2: HAL_UART_Init 的参数是什么？

**路由决策：** "HAL_" 前缀明确指向 HAL 驱动文档 → um2217（HAL手册）第90章 "HAL UART Generic Driver" (p.1863)

**选择：um2217（HAL手册）第90章**

**回答：**

```c
HAL_StatusTypeDef HAL_UART_Init(UART_HandleTypeDef *huart);
```

参数 `huart` 是一个 `UART_HandleTypeDef` 结构体指针，其中关键的初始化字段 (`huart->Init`) 为 `UART_InitTypeDef`，包含：

| 字段 | 类型 | 说明 |
|------|------|------|
| BaudRate | uint32_t | 波特率 |
| WordLength | uint32_t | 字长 (8/9 bit) |
| StopBits | uint32_t | 停止位 (1/2) |
| Parity | uint32_t | 校验 (None/Even/Odd) |
| Mode | uint32_t | 收发模式 (TX/RX/TX_RX) |
| HwFlowCtl | uint32_t | 硬件流控 (None/RTS/CTS/RTS_CTS) |
| OverSampling | uint32_t | 过采样 (8x/16x) |
| OneBitSampling | uint32_t | 单次采样 |
| ClockPrescaler | uint32_t | 时钟预分频 |

[来源: um2217...pdf, 90 HAL UART Generic Driver, p.1863]

---

## B3: Cortex-M7的异常优先级是怎样的？

**路由决策：** "Cortex-M7" + "异常优先级" → 处理器内核相关 → pm0253（编程手册）第2.4节 "Exception model" (p.39)

**选择：pm0253（编程手册）第2.4节**

**回答：**

Cortex-M7 异常优先级（数值越小优先级越高）：

| 异常编号 | 异常类型 | 优先级 | 说明 |
|----------|----------|--------|------|
| 1 | Reset | -3 (最高) | 固定 |
| 2 | NMI | -2 | 固定 |
| 3 | HardFault | -1 | 固定 |
| 4 | MemManage | 可配置 | MPU 违规 |
| 5 | BusFault | 可配置 | 总线错误 |
| 6 | UsageFault | 可配置 | 未定义指令等 |
| 11 | SVCall | 可配置 | 系统服务调用 |
| 12 | DebugMonitor | 可配置 | 调试 |
| 14 | PendSV | 可配置 | 上下文切换 |
| 15 | SysTick | 可配置 | 系统节拍 |
| 16+ | IRQ0~IRQn | 可配置 | 外部中断 |

可配置优先级使用 4 位（STM32H7 实现），支持优先级分组（抢占优先级 + 子优先级）。

[来源: pm0253...pdf, 2.4.2 Exception types, p.39-41]

---

## B4: STM32H750的封装尺寸

**路由决策：** "封装尺寸" → 物理封装信息 → ST-STM32H750VB_2.pdf（数据手册）第8章 "Package information" (p.311)

**选择：ST-STM32H750VB_2.pdf 第8章**

**回答：**

STM32H750 提供以下封装：

| 封装 | 尺寸 | 引脚数 |
|------|------|--------|
| LQFP100 | 14×14 mm | 100 |
| LQFP144 | 20×20 mm | 144 |
| LQFP176 | 24×24 mm | 176 |
| UFBGA176+25 | 10×10 mm | 201 |
| TFBGA240+25 | 14×14 mm | 265 |

[来源: ST-STM32H750VB_2.pdf, 8 Package information, p.311-327]

---

## 验证点评估

| 测试 | 预期路由 | 实际路由 | 结果 |
|------|----------|----------|------|
| B1 | RM0433（参考手册） | RM0433 第48章 | ✅ |
| B2 | UM2217（HAL手册） | UM2217 第90章 | ✅ |
| B3 | PM0253（编程手册） | PM0253 第2.4节 | ✅ |
| B4 | 数据手册 | ST-STM32H750VB_2 第8章 | ✅ |
