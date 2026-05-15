# F1: RM0433中SDMMC的DMA配置步骤

**问题：** "RM0433中SDMMC的DMA配置步骤"

**路由：** rm0433...pdf → 目录定位到第55章 "安全数字输入/输出多媒体卡接口 (SDMMC)" (p.2166)

**定位过程：**
1. 读取 rm0433 的 context.md → 第55章 SDMMC (p.2166)
2. SDMMC 使用内部 IDMA（不是通用 DMA1/DMA2），需要在 SDMMC 章节内查找 IDMA 配置

**回答：**

STM32H750 的 SDMMC 使用内置的 **IDMA**（Internal DMA）进行数据传输，而非通用 DMA 控制器。配置步骤如下：

### SDMMC IDMA 配置流程

1. **使能 SDMMC 时钟**
   ```c
   __HAL_RCC_SDMMC1_CLK_ENABLE();
   ```

2. **配置 SDMMC 引脚**（CMD, CLK, D0~D3/D7）为复用功能

3. **初始化 SDMMC 适配器**
   - 设置 SDMMC_CLKCR（时钟控制寄存器）：总线宽度、时钟分频
   - 设置 SDMMC_POWER：上电

4. **配置 IDMA**
   - 设置 SDMMC_IDMACTRL 寄存器使能 IDMA
   - 设置 SDMMC_IDMABASE0（缓冲区基地址，必须字对齐）
   - 对于双缓冲模式：设置 SDMMC_IDMABASE1

5. **启动数据传输**
   - 设置 SDMMC_DTIMER（数据超时）
   - 设置 SDMMC_DLEN（数据长度）
   - 设置 SDMMC_DCTRL（数据控制：方向、块大小、DMA使能）
   - 发送命令

SDMMC 的 IDMA 支持单缓冲和双缓冲模式，数据缓冲区地址必须按字（32位）对齐。

[来源: rm0433...pdf, 55 安全数字输入/输出多媒体卡接口 (SDMMC), p.2166-2238]
[来源: rm0433...pdf, 55.4 SDMMC 功能说明, p.2169]

---

## 验证点评估

| 验证点 | 结果 |
|--------|------|
| 能否在3019页文档中精准定位到第55章 | ✅ 通过 context.md 目录直接定位 |
| 定位耗时 | 仅需读取 context.md（无需解析PDF目录） |
