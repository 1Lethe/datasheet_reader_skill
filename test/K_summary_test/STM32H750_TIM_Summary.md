# STM32H750 — TIM 定时器外设总结

## 概述

STM32H750 内置 **22 个定时器**（不含 SysTick），分为 5 大类，覆盖从高精度 PWM 到简单时基的全部应用场景。所有定时器计数器均可在调试模式下冻结。
[来源: ST-STM32H750VB_2.pdf, 3.29 Timers and watchdogs, p.39]

---

## 定时器分类与对比

| 类型 | 实例 | 计数器位宽 | 计数方向 | 通道数 | 互补输出 | DMA | 最大时钟 |
|------|------|-----------|----------|--------|---------|-----|---------|
| 高分辨率 | HRTIM1 | 16-bit | 递增 | 10 | 有 | 有 | 480 MHz |
| 高级控制 | TIM1, TIM8 | 16-bit | 递增/递减/双向 | 4+2(CH5,CH6) | 有 | 有 | 240 MHz |
| 通用(全功能) | TIM2, TIM5 | **32-bit** | 递增/递减/双向 | 4 | 无 | 有 | 240 MHz |
| 通用(全功能) | TIM3, TIM4 | 16-bit | 递增/递减/双向 | 4 | 无 | 有 | 240 MHz |
| 通用(简化) | TIM12 | 16-bit | 递增 | 2 | 无 | 无 | 240 MHz |
| 通用(简化) | TIM13, TIM14 | 16-bit | 递增 | 1 | 无 | 无 | 240 MHz |
| 通用(简化) | TIM15 | 16-bit | 递增 | 2 | 1路 | 有 | 240 MHz |
| 通用(简化) | TIM16, TIM17 | 16-bit | 递增 | 1 | 1路 | 有 | 240 MHz |
| 基本 | TIM6, TIM7 | 16-bit | 递增 | 0 | 无 | 有 | 240 MHz |
| 低功耗 | LPTIM1~5 | 16-bit | 递增 | 0 | 无 | 无 | 240 MHz |

[来源: ST-STM32H750VB_2.pdf, 3.29 Timers and watchdogs, p.39-40, Table 4]

> **注**: 最大定时器时钟取决于 RCC_CFGR 中的 TIMPRE 位和 RCC_D2CFGR 中的 D2PRE1/2 位，最高可达 480 MHz。

---

## 各类定时器详细说明

### 1. 高分辨率定时器 HRTIM1

**用途**: 高精度数字 PWM 生成（电源转换器控制）

**特性**:
- 数字内核时钟 480 MHz，通过 DLL 可实现 x2~x32 倍频，分辨率达 **2.1 ns**
- 1 个主定时器 + 5 个从定时器，共 10 个高分辨率输出
- 输出可两两配对插入死区
- 5 个故障输入（保护）、10 个外部事件输入
- 支持 LLC、全桥移相、Buck/Boost、LED 驱动等拓扑
- Burst 模式控制器、推挽模式、谐振模式

[来源: ST-STM32H750VB_2.pdf, 3.29.1 High-resolution timer (HRTIM1), p.41]

---

### 2. 高级控制定时器 TIM1/TIM8

**用途**: 三相电机控制 PWM、通用定时

**特性**:
- 16 位递增/递减/双向自动重载计数器
- 16 位预分频器（1~65536）
- 6 个独立通道（CH1~CH4 支持输入捕获，CH5/CH6 仅输出比较）
- **互补 PWM 输出 + 可编程死区**
- 重复计数器（仅在 N+1 次溢出后才产生更新事件）
- 2 个断路输入（Break），用于紧急安全关断
- 支持编码器接口和霍尔传感器
- 定时器同步/级联（Timer Link）

**功能模式**:
- 输入捕获（测量脉宽/频率）
- 输出比较
- PWM 生成（边沿对齐 / 中心对齐）
- 单脉冲模式
- 编码器模式

[来源: ST-STM32H750VB_2.pdf, 3.29.2 Advanced-control timers, p.42]
[来源: rm0433...pdf, 38.1 TIM1/TIM8 简介, p.1389]
[来源: rm0433...pdf, 38.2 TIM1/TIM8主要特性, p.1389]

---

### 3. 通用定时器 TIM2/TIM3/TIM4/TIM5

**用途**: 通用定时、PWM、输入捕获、编码器

**特性**:
- TIM2/TIM5: **32 位**计数器（可测量极长时间间隔）
- TIM3/TIM4: 16 位计数器
- 4 个独立通道（输入捕获/输出比较/PWM/单脉冲）
- 支持编码器接口和霍尔传感器
- 定时器同步/级联
- 独立 DMA 请求

[来源: ST-STM32H750VB_2.pdf, 3.29.3 General-purpose timers, p.42]
[来源: rm0433...pdf, 39.1 TIM2/TIM3/TIM4/TIM5 简介, p.1490]

---

### 4. 通用定时器 TIM12/TIM13/TIM14/TIM15/TIM16/TIM17

**用途**: 简单 PWM、时基、单脉冲

| 定时器 | 通道 | 互补输出 | DMA | 特点 |
|--------|------|---------|-----|------|
| TIM12 | 2 | 无 | 无 | 可与 TIM2~5 同步 |
| TIM13, TIM14 | 1 | 无 | 无 | 最简单的通用定时器 |
| TIM15 | 2 | 1路(CH1) | 有 | 带断路输入 |
| TIM16, TIM17 | 1 | 1路 | 有 | 带断路输入，可用于单脉冲 |

[来源: ST-STM32H750VB_2.pdf, 3.29.3 General-purpose timers, p.42, 第2点]

---

### 5. 基本定时器 TIM6/TIM7

**用途**: DAC 触发、通用时基

**特性**:
- 16 位递增计数器 + 16 位预分频器
- 无输入捕获/输出比较通道
- 内部连接到 DAC，可通过 TRGO 触发 DAC 转换
- 支持 DMA 请求（计数器溢出时）
- 最简单的定时器，适合纯时基应用

[来源: ST-STM32H750VB_2.pdf, 3.29.4 Basic timers TIM6 and TIM7, p.43]
[来源: rm0433...pdf, 42.1 TIM6/TIM7 简介, p.1689]
[来源: rm0433...pdf, 42.2 TIM6/TIM7 主要特性, p.1689]

---

### 6. 低功耗定时器 LPTIM1~LPTIM5

**用途**: 低功耗唤醒、Stop 模式下计时

**特性**:
- 独立时钟源（LSE/LSI/HSI/APB/外部），Stop 模式下仍可运行
- 可从 Stop 模式唤醒设备
- 16 位递增计数器 + 16 位自动重载
- 预分频: 1/2/4/8/16/32/64/128
- 支持 PWM 输出、连续/单次模式
- 可编程数字毛刺滤波器
- 编码器模式

[来源: ST-STM32H750VB_2.pdf, 3.29.5 Low-power timers, p.43]

---

## 核心功能说明

### 时基单元（所有定时器共有）

所有定时器的核心是一个**计数器 + 预分频器 + 自动重载寄存器**的组合：

```
定时器时钟频率 = TIM_CLK / (PSC + 1)
溢出周期 = (ARR + 1) × (PSC + 1) / TIM_CLK
```

- **TIMx_CNT**: 计数器当前值
- **TIMx_PSC**: 预分频值（0~65535），实际分频 = PSC+1
- **TIMx_ARR**: 自动重载值（计数上限）
- **TIMx_RCR**: 重复计数器（仅高级定时器），N+1 次溢出后才产生更新事件

[来源: rm0433...pdf, 38.3.1 时基单元, p.1391]
[来源: rm0433...pdf, 39.3.1 时基单元, p.1492]

### 计数模式

| 模式 | 支持的定时器 | 说明 |
|------|-------------|------|
| 递增 | 全部 | 0 → ARR → 溢出 → 0 |
| 递减 | TIM1/2/3/4/5/8 | ARR → 0 → 下溢 → ARR |
| 双向(中心对齐) | TIM1/2/3/4/5/8 | 0 → ARR → 0，在两端产生事件 |

[来源: rm0433...pdf, 38.3.2 计数器模式, p.1393]

### PWM 生成

- **边沿对齐 PWM**: 计数器递增，CNT < CCR 时输出有效电平
- **中心对齐 PWM**: 计数器双向计数，产生对称波形（适合电机控制）
- **占空比** = CCR / ARR（边沿对齐）

### 输入捕获

捕获外部信号边沿时刻的计数器值，用于测量：
- 脉冲宽度
- 信号频率
- 占空比

### 输出比较

当 CNT == CCR 时触发事件（翻转输出、置位、清零等）。

### 编码器接口

TIM1/2/3/4/5/8 支持正交编码器信号解码，自动递增/递减计数。

### 断路功能（仅高级定时器）

紧急情况下（如过流），断路输入将所有 PWM 输出强制到安全状态（高阻/固定电平）。

---

## HAL 配置方法

### 基本时基配置结构体

```c
TIM_Base_InitTypeDef sConfig = {
    .Prescaler         = 23999,           // 预分频: 240MHz/(23999+1) = 10kHz
    .CounterMode       = TIM_COUNTERMODE_UP,
    .Period            = 9999,            // 周期: 10kHz/(9999+1) = 1Hz (1秒溢出)
    .ClockDivision     = TIM_CLOCKDIVISION_DIV1,
    .RepetitionCounter = 0,               // 每次溢出都产生更新事件
    .AutoReloadPreload = TIM_AUTORELOAD_PRELOAD_ENABLE,
};
```
[来源: um2217...pdf, 88.1.1 TIM_Base_InitTypeDef, p.1754]

### PWM 输出配置结构体

```c
TIM_OC_InitTypeDef sOC = {
    .OCMode      = TIM_OCMODE_PWM1,       // PWM模式1
    .Pulse       = 4999,                  // CCR值 → 50%占空比
    .OCPolarity  = TIM_OCPOLARITY_HIGH,
    .OCNPolarity = TIM_OCNPOLARITY_HIGH,  // 互补输出极性
    .OCFastMode  = TIM_OCFAST_DISABLE,
    .OCIdleState = TIM_OCIDLESTATE_RESET, // 空闲时低电平
    .OCNIdleState = TIM_OCNIDLESTATE_RESET,
};
```
[来源: um2217...pdf, 88.1.2 TIM_OC_InitTypeDef, p.1754-1755]

### 输入捕获配置结构体

```c
TIM_IC_InitTypeDef sIC = {
    .ICPolarity  = TIM_ICPOLARITY_RISING,   // 上升沿捕获
    .ICSelection = TIM_ICSELECTION_DIRECTTI, // 直接输入
    .ICPrescaler = TIM_ICPSC_DIV1,          // 不分频
    .ICFilter    = 0x0F,                    // 最大滤波
};
```
[来源: um2217...pdf, 88.1.4 TIM_IC_InitTypeDef, p.1756]

### 编码器配置结构体

```c
TIM_Encoder_InitTypeDef sEncoder = {
    .EncoderMode  = TIM_ENCODERMODE_TI12,    // 双通道计数
    .IC1Polarity  = TIM_ICPOLARITY_RISING,
    .IC1Selection = TIM_ICSELECTION_DIRECTTI,
    .IC1Prescaler = TIM_ICPSC_DIV1,
    .IC1Filter    = 0x0F,
    .IC2Polarity  = TIM_ICPOLARITY_RISING,
    .IC2Selection = TIM_ICSELECTION_DIRECTTI,
    .IC2Prescaler = TIM_ICPSC_DIV1,
    .IC2Filter    = 0x0F,
};
```
[来源: um2217...pdf, 88.1.5 TIM_Encoder_InitTypeDef, p.1756-1757]

### 断路和死区配置（高级定时器）

```c
TIM_BreakDeadTimeConfigTypeDef sBDT = {
    .OffStateRunMode  = TIM_OSSR_ENABLE,
    .OffStateIDLEMode = TIM_OSSI_ENABLE,
    .LockLevel        = TIM_LOCKLEVEL_OFF,
    .DeadTime         = 100,               // 死区时间
    .BreakState       = TIM_BREAK_ENABLE,
    .BreakPolarity    = TIM_BREAKPOLARITY_HIGH,
    .BreakFilter      = 0x0,
    .AutomaticOutput  = TIM_AUTOMATICOUTPUT_ENABLE,
};
```
[来源: um2217...pdf, 88.1.10 TIM_BreakDeadTimeConfigTypeDef, p.1759]

### 主要 HAL API

| 函数 | 用途 |
|------|------|
| `HAL_TIM_Base_Init()` | 初始化时基 |
| `HAL_TIM_Base_Start()` / `_IT()` / `_DMA()` | 启动时基（轮询/中断/DMA） |
| `HAL_TIM_PWM_Init()` + `HAL_TIM_PWM_Start()` | PWM 输出 |
| `HAL_TIM_IC_Init()` + `HAL_TIM_IC_Start_IT()` | 输入捕获 |
| `HAL_TIM_OC_Init()` + `HAL_TIM_OC_Start()` | 输出比较 |
| `HAL_TIM_Encoder_Init()` + `HAL_TIM_Encoder_Start()` | 编码器 |
| `HAL_TIM_OnePulse_Init()` | 单脉冲模式 |
| `HAL_TIMEx_ConfigBreakDeadTime()` | 断路+死区配置 |

[来源: um2217...pdf, 88 HAL TIM Generic Driver, p.1754]

---

## 典型应用场景选型指南

| 应用场景 | 推荐定时器 | 理由 |
|----------|-----------|------|
| 三相电机 FOC/BLDC | TIM1 或 TIM8 | 6路互补PWM + 死区 + 断路保护 |
| 高精度电源控制 | HRTIM1 | 2.1ns 分辨率，专用电源拓扑支持 |
| 通用 PWM（LED/蜂鸣器） | TIM3/TIM4 | 4通道，功能够用 |
| 长时间测量/计数 | TIM2 或 TIM5 | 32位计数器，不易溢出 |
| 编码器读取 | TIM2/TIM3/TIM4/TIM5 | 硬件编码器接口 |
| DAC 触发 | TIM6/TIM7 | 专用 DAC 触发连接 |
| RTOS 时基 | SysTick 或 TIM6 | 简单递增，不占用通用定时器 |
| 低功耗唤醒 | LPTIM1~5 | Stop 模式下仍运行 |
| 脉宽测量 | TIM2/TIM5 (32-bit) | 避免溢出，精度高 |
| 简单延时/超时 | TIM13/TIM14 | 最简单，资源占用最少 |

[来源: ST-STM32H750VB_2.pdf, 3.29 Timers and watchdogs, p.39-43, Table 4]
[来源: rm0433...pdf, 38~43章]
