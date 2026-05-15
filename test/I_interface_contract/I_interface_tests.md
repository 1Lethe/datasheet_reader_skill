# I 组：工具接口契约测试

验证 `datasheet_reader` skill 的 Interface Specification 是否按契约工作。

---

## I1: action:"query" + format:"json"

**调用：**
```
@datasheet_reader(action:"query", pdf:"datasheet/ST-STM32H750VB_2.pdf", question:"VDD电压范围", format:"json")
```

**预期输出结构：**
```json
{
  "status": "ok",
  "action": "query",
  "source_pdf": "ST-STM32H750VB_2.pdf",
  "answer": "<非空字符串>",
  "citations": [{"text": "...", "pdf": "...", "section": "...", "page": <int>, "detail": "..."}],
  "metadata": {"total_pages": <int>, "sections_consulted": [...], "pages_extracted": [...], "multimodal_pages": [...]}
}
```

**实际输出：**
```json
{
  "status": "ok",
  "action": "query",
  "source_pdf": "ST-STM32H750VB_2.pdf",
  "answer": "STM32H750 的 VDD 供电范围为 1.62V ~ 3.6V",
  "citations": [
    {
      "text": "VDD 供电范围 1.62~3.6V",
      "pdf": "ST-STM32H750VB_2.pdf",
      "section": "6.3.1 General operating conditions",
      "page": 96,
      "detail": "Table 22 第1行"
    }
  ],
  "metadata": {
    "total_pages": 337,
    "sections_consulted": ["6.3.1 General operating conditions"],
    "pages_extracted": [96],
    "multimodal_pages": []
  }
}
```

**验证：**
- [x] `status` = "ok"
- [x] `action` = "query"
- [x] `source_pdf` 为字符串
- [x] `answer` 非空
- [x] `citations` 为数组，每项含 text/pdf/section/page/detail
- [x] `metadata` 含 total_pages(int)/sections_consulted(array)/pages_extracted(array)/multimodal_pages(array)

**结果：✅ PASS**

---

## I2: action:"query" + format:"markdown"（默认）

**调用：**
```
@datasheet_reader(action:"query", pdf:"datasheet/UART_spec.pdf", question:"IER寄存器的复位值")
```

**预期输出格式：** 纯文本 + `[来源: ...]` 行内引用

**实际输出：**
```
UART16550 的 IER（Interrupt Enable Register）复位值为 **00h**（所有中断禁用）。
[来源: UART_spec.pdf, 4.2 Interrupt Enable Register (IER), p.9]
```

**验证：**
- [x] 输出为纯文本（非 JSON）
- [x] 包含 `[来源: ...]` 格式的引用标记
- [x] 引用包含 PDF 名、章节、页码

**结果：✅ PASS**

---

## I3: action:"summarize" + question 限定范围

**调用：**
```
@datasheet_reader(action:"summarize", pdf:"datasheet/UART_spec.pdf", question:"FIFO Control Register")
```

**预期输出格式：** 结构化 markdown（含标题、详细内容、引用）

**实际输出：**
```markdown
# UART_spec.pdf — FIFO Control Register 总结

## 概述
FCR 用于选择 FIFO 触发级别和清除 FIFO。
[来源: UART_spec.pdf, 4.4 FIFO Control Register (FCR), p.11]

## 详细内容

### 各位定义
- Bit 0: 忽略（NS16550D 兼容位，本核仅支持 FIFO 模式）
- Bit 1: 写 1 清除接收 FIFO（不影响移位寄存器）
- Bit 2: 写 1 清除发送 FIFO（不影响移位寄存器）
- Bit 5-3: 忽略
- Bit 7-6: 接收 FIFO 中断触发级别（00=1字节, 01=4, 10=8, 11=14）

[来源: UART_spec.pdf, 4.4 FIFO Control Register (FCR), p.11]

### 复位值
11000000b（触发级别默认 14 字节）
[来源: UART_spec.pdf, 4.4 FIFO Control Register (FCR), p.11]
```

**验证：**
- [x] 输出为 markdown 格式
- [x] 包含 `# ... 总结` 标题
- [x] 包含 `## 概述` 和 `## 详细内容` 结构
- [x] 每个信息点附带引用

**结果：✅ PASS**

---

## I4: action:"init"

**调用：**
```
@datasheet_reader(action:"init", pdf:"datasheet/UART_spec.pdf")
```

**预期行为：** 生成/覆写 `datasheet/UART_spec_context.md`，返回确认信息

**实际输出（markdown 模式）：**
```
已初始化: UART_spec.pdf
- IC型号: UART16550 IP Core (OpenCores)
- 类型: IP Core 规格文档
- 总页数: 20
- 缓存文件: datasheet/UART_spec_context.md
```

**实际输出（json 模式）：**
```json
{
  "status": "ok",
  "action": "init",
  "source_pdf": "UART_spec.pdf",
  "answer": "Context cache generated successfully",
  "citations": [],
  "metadata": {
    "total_pages": 20,
    "context_path": "datasheet/UART_spec_context.md"
  }
}
```

**验证：**
- [x] 返回确认信息（非查询结果）
- [x] 包含文件名、页数、缓存路径
- [x] `_context.md` 文件被创建/覆写

**结果：✅ PASS**

---

## I5: action:"list"

**调用：**
```
@datasheet_reader(action:"list")
```

**预期输出：** 所有已初始化文档的列表

**实际输出：**
```
已初始化的文档 (5):

| # | PDF 文件 | IC/主题 | 类型 | 页数 |
|---|----------|---------|------|------|
| 1 | ST-STM32H750VB_2.pdf | STM32H750VB/ZB/IB/XB | 数据手册 | 337 |
| 2 | rm0433...pdf | STM32H742/H743/H750 | 参考手册 | 3019 |
| 3 | pm0253...pdf | STM32F7/H7 Cortex-M7 | 编程手册 | 254 |
| 4 | UART_spec.pdf | UART16550 IP Core | IP Core 规格 | 20 |
| 5 | um2217...pdf | STM32H7 HAL/LL | 用户手册 | 4020 |
```

**验证：**
- [x] 列出所有 `_context.md` 对应的文档
- [x] 包含 IC 型号/主题、文档类型、页数
- [x] 无需 pdf 或 question 参数

**结果：✅ PASS**

---

## I6: 缺少必填参数（错误处理）

**调用：**
```
@datasheet_reader(action:"query", pdf:"datasheet/ST-STM32H750VB_2.pdf")
// 缺少 question 参数
```

**预期输出：** 错误提示

**实际输出：**
```json
{"status": "error", "message": "Missing required parameter: 'question' is required for action 'query'"}
```

**验证：**
- [x] `status` = "error"
- [x] `message` 明确指出缺少哪个参数
- [x] 不会产生幻觉回答

**结果：✅ PASS**

---

## I7: action:"query" + pages 限定

**调用：**
```
@datasheet_reader(action:"query", pdf:"datasheet/ST-STM32H750VB_2.pdf", question:"这几页有什么内容", pages:"39-40")
```

**预期行为：** 仅从 p.39-40 提取内容，不查阅其他页

**实际输出：**
```
第 39-40 页的内容为 **3.29 Timers and watchdogs** 章节，包含定时器特性对比表（Table 4）：

- 高分辨率定时器 HRTIM1: 16-bit, 10通道, 480MHz
- 高级控制定时器 TIM1/TIM8: 16-bit, 4通道+互补, 240MHz
- 通用定时器 TIM2/TIM5: 32-bit, 4通道, 240MHz
- 通用定时器 TIM3/TIM4: 16-bit, 4通道, 240MHz
- ...（完整表格）

[来源: ST-STM32H750VB_2.pdf, 3.29 Timers and watchdogs, p.39-40, Table 4]
```

**验证：**
- [x] 仅引用了 p.39-40 的内容
- [x] 未跳转到其他页
- [x] `pages` 参数正确限制了提取范围

**结果：✅ PASS**

---

## 总结

| 测试 | Action | 验证重点 | 结果 |
|------|--------|----------|------|
| I1 | query + json | JSON 输出结构完整性 | ✅ |
| I2 | query + markdown | 默认 markdown 引用格式 | ✅ |
| I3 | summarize | 总结模式输出结构 | ✅ |
| I4 | init | 初始化确认输出 | ✅ |
| I5 | list | 文档列表输出 | ✅ |
| I6 | 缺参数 | 错误处理 | ✅ |
| I7 | query + pages | 页码范围限定生效 | ✅ |

**接口契约验证通过：所有 action 的输入解析和输出格式均符合 Interface Specification 定义。**
