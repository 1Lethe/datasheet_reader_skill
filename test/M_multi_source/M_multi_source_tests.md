# M 组：多章节多 PDF 联动测试

## M1: ADC 外设完整配置指南（数据手册 + RM + HAL）

**问题：** "STM32H750 的 ADC 有哪些基本特性？如何用 HAL 库完成单通道单次转换的配置？"

**路由决策：** 需要综合 3 份文档：
- ST-STM32H750VB_2.pdf → ADC 概述特性 (Features)
- rm0433...pdf → 第25章 ADC 功能说明 (p.801-876)，工作原理和初始化流程
- um2217...pdf → 第8章 HAL ADC Generic Driver (p.76-125)，HAL API

**回答：**

### 一、ADC 基本特性（数据手册）

| 参数 | 值 |
|------|-----|
| ADC 数量 | 3 个（ADC1/ADC2 紧密耦合，ADC3 独立） |
| 分辨率 | 可配置 16/14/12/10/8 位 |
| 最大采样率 | 3.6 MSPS（16-bit），7.2 MSPS（双 ADC 交替模式） |
| 输入通道 | 每个 ADC 最多 20 通道（6 快速 + 14 慢速） |
| 输入模式 | 单端 / 差分（按通道可配置） |
| 特殊功能 | 过采样器、3 个模拟看门狗、自校准、硬件触发 |

[来源: ST-STM32H750VB_2.pdf, Features, p.1-2]

### 二、单次转换工作原理（参考手册）

单通道单次转换的硬件流程：

1. **退出深度掉电** → DEEPPWD=0
2. **使能内部稳压器** → ADVREGEN=1，等待 TADCVREG_STUP
3. **校准** → ADCAL=1，等待 ADCAL 自动清零
4. **使能 ADC** → ADEN=1，等待 ADRDY=1
5. **配置通道** → SQR1.L=0（1 次转换），SQR1.SQ1=通道号
6. **配置采样时间** → SMPRx 对应通道位
7. **启动转换** → ADSTART=1
8. **等待完成** → 轮询 EOC 标志或等待中断
9. **读取结果** → 读 ADC_DR

[来源: rm0433...pdf, 25.3.6 ADC 深度掉电模式和 ADC 稳压器, p.810]
[来源: rm0433...pdf, 25.3 ADC 功能说明, p.803]

### 三、HAL 库配置代码（HAL 手册）

```c
ADC_HandleTypeDef hadc1;
ADC_ChannelConfTypeDef sConfig;

/* ADC1 初始化 */
hadc1.Instance = ADC1;
hadc1.Init.ClockPrescaler = ADC_CLOCK_ASYNC_DIV2;
hadc1.Init.Resolution = ADC_RESOLUTION_16B;
hadc1.Init.ScanConvMode = ADC_SCAN_DISABLE;        // 单通道
hadc1.Init.EOCSelection = ADC_EOC_SINGLE_CONV;
hadc1.Init.LowPowerAutoWait = DISABLE;
hadc1.Init.ContinuousConvMode = DISABLE;            // 单次转换
hadc1.Init.NbrOfConversion = 1;
hadc1.Init.DiscontinuousConvMode = DISABLE;
hadc1.Init.ExternalTrigConv = ADC_SOFTWARE_START;    // 软件触发
hadc1.Init.ConversionDataManagement = ADC_CONVERSIONDATA_DR;
hadc1.Init.Overrun = ADC_OVR_DATA_OVERWRITTEN;
HAL_ADC_Init(&hadc1);

/* 校准 */
HAL_ADCEx_Calibration_Start(&hadc1, ADC_CALIB_OFFSET, ADC_SINGLE_ENDED);

/* 通道配置 */
sConfig.Channel = ADC_CHANNEL_5;
sConfig.Rank = ADC_REGULAR_RANK_1;
sConfig.SamplingTime = ADC_SAMPLETIME_16CYCLES_5;
sConfig.SingleDiff = ADC_SINGLE_ENDED;
sConfig.OffsetNumber = ADC_OFFSET_NONE;
HAL_ADC_ConfigChannel(&hadc1, &sConfig);

/* 启动转换并读取 */
HAL_ADC_Start(&hadc1);
HAL_ADC_PollForConversion(&hadc1, 100);
uint32_t value = HAL_ADC_GetValue(&hadc1);
```

**HAL 内部流程：** `HAL_ADC_Init()` 内部会自动处理 DEEPPWD 清零、ADVREGEN 使能、等待稳压器就绪，然后配置 CFGR/CFGR2 等寄存器。

[来源: um2217...pdf, 8.2 ADC Firmware driver API description, p.82-96]
[来源: um2217...pdf, 8.1 ADC Firmware driver registers structures, p.76-81]

---

## M2: USART 波特率从公式到 HAL 实现

**问题：** "USART 波特率是如何计算的？HAL 库内部是怎么设置 BRR 寄存器的？"

**路由决策：** 需要综合 2 份文档：
- rm0433...pdf → 第48章 USART 功能说明 (p.1852)，波特率公式和 BRR 寄存器
- um2217...pdf → 第90章 HAL UART Generic Driver (p.1863)，UART_SetConfig 实现

**回答：**

### 一、波特率公式（参考手册）

USART 支持两种过采样模式，波特率计算公式不同：

**16 倍过采样（OVER8=0，默认）：**
```
波特率 = fCK / USARTDIV
USARTDIV = BRR[15:0]（整数值）
```

**8 倍过采样（OVER8=1）：**
```
波特率 = 2 × fCK / USARTDIV
USARTDIV[15:4] = BRR[15:4]
USARTDIV[3:0] = BRR[2:0]（BRR[3] 必须为 0）
```

其中 fCK 为 USART 内核时钟，可来自 PCLK1/PCLK2、PLL2Q、PLL3Q、HSI、CSI 或 LSE。

**示例：** fCK=100MHz，目标波特率=115200，OVER8=0
```
BRR = 100000000 / 115200 = 868 (0x364)
实际波特率 = 100000000 / 868 = 115207 Hz（误差 0.006%）
```

[来源: rm0433...pdf, 48.5 USART 功能说明, p.1852]
[来源: rm0433...pdf, 48.7 USART 寄存器, p.1893, USART_BRR]

### 二、HAL 内部实现逻辑

`HAL_UART_Init()` 内部调用 `UART_SetConfig()` 完成 BRR 计算：

```c
// HAL 内部简化逻辑（OVER8=0 情况）：
uint32_t pclk = HAL_RCC_GetPCLK1Freq();  // 获取时钟频率
uint32_t usartdiv = (pclk + huart->Init.BaudRate / 2) / huart->Init.BaudRate;
// 四舍五入除法，减小误差
huart->Instance->BRR = (uint16_t)usartdiv;

// OVER8=1 情况：
uint32_t usartdiv = (2 * pclk + huart->Init.BaudRate / 2) / huart->Init.BaudRate;
huart->Instance->BRR = (uint16_t)((usartdiv & 0xFFF0) | ((usartdiv & 0x000F) >> 1));
// BRR[3] 强制为 0，低 3 位存放 USARTDIV[3:1]
```

**HAL 额外处理：**
- 考虑 PRESC 预分频器（USART_PRESC 寄存器），实际 fCK 需除以预分频值
- 支持 LPUART 的特殊 BRR 格式（20-bit 整数 + 定点小数）
- 自动检测时钟源并获取正确频率

[来源: um2217...pdf, 90 HAL UART Generic Driver, p.1863]
[来源: um2217...pdf, 90.2 UART Firmware driver API description, p.1870]

---

## M3: Stop 模式下 LPUART 唤醒完整配置

**问题：** "如何配置 STM32H750 使其在 Stop 模式下通过 LPUART 接收数据唤醒？需要配置哪些模块？"

**路由决策：** 需要综合 rm0433 的 4 个章节：
- 第6章 PWR (p.237) → Stop 模式进入
- 第20章 EXTI (p.650) → LPUART1 RX 唤醒事件映射（事件输入 34）
- 第49章 LPUART (p.1919) → 唤醒条件配置
- 第7章 低功耗 D3 域 (p.257) → EXTI/RCC/PWR 互连

**回答：**

### 完整配置链路：

```
LPUART1 外设 ──→ EXTI 事件输入 34 ──→ PWR 唤醒 ──→ 恢复时钟 ──→ CPU 运行
  (唤醒条件)      (直接事件,任意目标)    (退出Stop)     (RCC恢复)    (ISR执行)
```

### 各模块配置步骤：

#### 1. LPUART 唤醒条件配置（第49章）

```c
// LPUART1 必须使用 LSE 或 HSI 作为时钟源（Stop 模式下仍运行）
// 唤醒方式三选一：
// - 地址匹配唤醒（ADDM7 + ADD[7:0]）
// - Start bit 检测唤醒
// - RXNE 标志唤醒

LPUART1->CR1 |= USART_CR1_UESM;   // 使能 Stop 模式下 USART 功能
LPUART1->CR3 |= USART_CR3_WUS_1;  // WUS[1:0]=10: Start bit 检测唤醒
LPUART1->CR1 |= USART_CR1_UE;     // 使能 LPUART
```

[来源: rm0433...pdf, 49.3 LPUART 功能说明, p.1921]

#### 2. EXTI 配置（第20章）

LPUART1 RX 唤醒对应 EXTI 事件输入 34（直接事件，"任意"唤醒目标）：

```c
// 直接事件无需配置边沿触发（固定上升沿）
// 取消 CPU 中断屏蔽即可
EXTI->CPUIMR2 |= EXTI_CPUIMR2_MR34;  // 取消屏蔽事件输入 34
```

由于是直接事件，EXTI 中无挂起位，中断在 LPUART 外设中清除。

[来源: rm0433...pdf, 20.4 EXTI 事件输入映射, p.657-658, 表 132 事件输入 34]
[来源: rm0433...pdf, 20.5.3 EXTI CPU 唤醒程序, p.661]

#### 3. PWR 配置 — 进入 Stop 模式（第6章）

```c
// 选择 Stop 模式（D1/D2 域进入 DStop）
PWR->CPUCR |= PWR_CPUCR_PDDS_D1;   // 或清零以选择 Stop 而非 Standby
SCB->SCR |= SCB_SCR_SLEEPDEEP_Msk;  // Cortex-M7 深度睡眠位

// 确保 LPUART1 时钟在 Stop 模式下不被关闭
// LPUART1 位于 D3 域（APB4），D3 域在 Stop 模式下可保持运行
RCC->D3CCIPR |= (0x1 << RCC_D3CCIPR_LPUART1SEL_Pos); // 选择 HSI 作为 LPUART1 时钟

__WFI();  // 进入 Stop 模式
```

[来源: rm0433...pdf, 6.7 低功耗模式, p.237-246]

#### 4. 唤醒后的恢复流程（第7章）

唤醒信号路径：
1. LPUART1 检测到 Start bit → 产生唤醒信号
2. EXTI 事件输入 34 激活 → 生成 cpu_wakeup 信号
3. PWR 收到唤醒请求 → 恢复 D1/D2 域供电和时钟
4. RCC 恢复系统时钟（从 HSI 启动，PLL 需重新锁定）
5. CPU 从 WFI 下一条指令继续执行
6. NVIC 触发 LPUART1 中断（NVIC 位置 142）

[来源: rm0433...pdf, 7.2 EXTI、RCC 和 PWR 互连, p.257-259]
[来源: rm0433...pdf, 表 129 NVIC, p.649, LPUART 位置 142]

---

## M4: QuadSPI Flash XIP 启动配置

**问题：** "如何配置 STM32H750 从外部 QuadSPI Flash 启动（XIP 模式）？涉及哪些模块？"

**路由决策：** 需要综合 3 份文档：
- ST-STM32H750VB_2.pdf → 启动模式引脚配置
- rm0433...pdf → 第2.5章 启动配置 (p.105) + 第23章 QUADSPI (p.768)
- pm0253...pdf → 向量表偏移寄存器 (VTOR)

**回答：**

### STM32H750 从 QuadSPI Flash 启动的完整方案：

STM32H750 **不支持**直接从 QUADSPI 硬件启动（BOOT 引脚仅支持内部 Flash / System Memory / SRAM）。需要采用**两阶段启动**方案：

#### 阶段一：Bootloader（内部 Flash 或 System Memory）

| BOOT 引脚 | 启动地址 | 说明 |
|-----------|----------|------|
| BOOT0=0 | 0x0800_0000 | 从内部 Flash 启动（128KB） |
| BOOT0=1, nBOOT1=1 | 0x1FF0_9800 | 从 System Memory 启动 |

内部 Flash 中存放一段 Bootloader，负责初始化 QUADSPI 并跳转。

[来源: ST-STM32H750VB_2.pdf, 4.1 Boot configuration, p.68]
[来源: rm0433...pdf, 2.5 启动配置, p.105]

#### 阶段二：QUADSPI Memory-Mapped 模式配置

```c
// 1. 配置 QUADSPI 引脚（GPIO AF9/AF10）
// 2. 使能 QUADSPI 时钟
RCC->AHB3ENR |= RCC_AHB3ENR_QSPIEN;

// 3. 配置 QUADSPI 控制器
QUADSPI->CR = (1 << QUADSPI_CR_PRESCALER_Pos)  // 时钟分频
            | QUADSPI_CR_SSHIFT                  // 采样移位
            | QUADSPI_CR_EN;                     // 使能

QUADSPI->DCR = (24 << QUADSPI_DCR_FSIZE_Pos)   // Flash 大小 = 2^25 = 32MB
             | (1 << QUADSPI_DCR_CSHT_Pos);     // CS 高电平最少 2 周期

// 4. 配置 Memory-Mapped 模式（Quad Fast Read, 0xEB）
QUADSPI->CCR = (3 << QUADSPI_CCR_FMODE_Pos)    // 内存映射模式
             | (3 << QUADSPI_CCR_DMODE_Pos)     // 数据: 4线
             | (8 << QUADSPI_CCR_DCYC_Pos)      // 8 个空周期
             | (3 << QUADSPI_CCR_ABMODE_Pos)    // 交替字节: 4线
             | (0 << QUADSPI_CCR_ABSIZE_Pos)    // 1 字节交替
             | (2 << QUADSPI_CCR_ADSIZE_Pos)    // 24-bit 地址
             | (3 << QUADSPI_CCR_ADMODE_Pos)    // 地址: 4线
             | (1 << QUADSPI_CCR_IMODE_Pos)     // 指令: 1线
             | (0xEB);                           // Quad Fast Read 指令
```

此时 QUADSPI Flash 映射到地址 **0x9000_0000**。

[来源: rm0433...pdf, 23.3.7 QUADSPI 内存映射模式, p.776]
[来源: rm0433...pdf, 23.3.12 QUADSPI 的用法, p.778-779]

#### 阶段三：跳转到 QUADSPI 中的应用程序

```c
// 5. 设置向量表偏移到 QUADSPI 映射地址
SCB->VTOR = 0x90000000;

// 6. 跳转到应用程序
uint32_t app_sp = *(volatile uint32_t *)0x90000000;       // 栈指针
uint32_t app_entry = *(volatile uint32_t *)0x90000004;    // Reset_Handler
__set_MSP(app_sp);
((void (*)(void))app_entry)();
```

VTOR（向量表偏移寄存器）允许将向量表重定位到 0x9000_0000，使得中断向量指向 QUADSPI Flash 中的 ISR。

[来源: pm0253...pdf, 4.3.4 Vector table offset register (VTOR), p.220]

### 完整启动流程总结：

```
上电 → BOOT 引脚选择内部 Flash
  → 内部 Flash Bootloader 运行
    → 初始化 QUADSPI (Memory-Mapped)
      → 设置 VTOR = 0x90000000
        → 跳转到外部 Flash 应用
          → XIP 运行（代码直接从 QUADSPI 取指）
```

**注意事项：**
- XIP 模式下代码执行速度受 QUADSPI 时钟和空周期数限制
- 建议将时间关键代码复制到 ITCM-RAM 执行
- STM32H750 内部 Flash 仅 128KB，适合存放 Bootloader

[来源: rm0433...pdf, 2.2 存储器组织结构, p.100]

---

## 验证点评估

| 测试 | 验证点 | 结果 |
|------|--------|------|
| M1 | 能否从 3 份文档（数据手册+RM+HAL）综合 ADC 信息 | ✅ 分别提取特性概述、寄存器级流程、HAL 代码示例 |
| M2 | 能否将 RM 波特率公式与 HAL 内部实现对应 | ✅ 公式→BRR 计算→HAL 四舍五入实现完整对应 |
| M3 | 能否从 4 个章节串联 Stop 模式唤醒配置链路 | ✅ LPUART→EXTI→PWR→RCC 完整链路，含代码示例 |
| M4 | 能否综合 3 份文档描述 XIP 启动方案 | ✅ 数据手册(BOOT引脚)+RM(QUADSPI配置)+PM(VTOR) 三方联动 |
