# F3: HAL_TIM_PWM_Start的完整函数签名和参数说明

**问题：** "HAL_TIM_PWM_Start的完整函数签名和参数说明"

**路由：** um2217...pdf → 目录定位到第88章 "HAL TIM Generic Driver" (p.1754)

**定位过程：**
1. 读取 um2217 的 context.md → 第88章 HAL TIM Generic Driver (p.1754)
2. 在该章节中搜索 "HAL_TIM_PWM_Start" 函数描述

**回答：**

```c
HAL_StatusTypeDef HAL_TIM_PWM_Start(TIM_HandleTypeDef *htim, uint32_t Channel);
```

### 参数说明

| 参数 | 类型 | 说明 |
|------|------|------|
| `htim` | `TIM_HandleTypeDef *` | TIM 句柄指针，包含定时器实例和配置 |
| `Channel` | `uint32_t` | PWM 输出通道，可选值：`TIM_CHANNEL_1` / `TIM_CHANNEL_2` / `TIM_CHANNEL_3` / `TIM_CHANNEL_4` |

### 返回值

`HAL_StatusTypeDef` — `HAL_OK` 成功，`HAL_ERROR` 失败

### 功能描述

启动指定通道的 PWM 信号生成（轮询模式）。调用前需要：
1. 先调用 `HAL_TIM_PWM_Init()` 初始化时基
2. 调用 `HAL_TIM_PWM_ConfigChannel()` 配置通道参数（占空比、极性等）

### 相关函数

| 函数 | 说明 |
|------|------|
| `HAL_TIM_PWM_Start_IT()` | PWM 启动（中断模式） |
| `HAL_TIM_PWM_Start_DMA()` | PWM 启动（DMA模式，可动态更新占空比） |
| `HAL_TIM_PWM_Stop()` | 停止 PWM |
| `HAL_TIMEx_PWMN_Start()` | 启动互补通道 PWM（高级定时器） |

[来源: um2217...pdf, 88 HAL TIM Generic Driver, p.1754]

---

## 验证点评估

| 验证点 | 结果 |
|--------|------|
| 能否在4020页UM2217中精准定位 | ✅ 通过 context.md 定位到第88章 p.1754 |
