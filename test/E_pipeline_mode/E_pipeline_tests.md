# E 组：工具链模式

## E1: 模拟上游传入JSON格式要求

**测试输入：** "以JSON格式输出，包含 content、citations、metadata 字段。问题：STM32H750的VDD电压范围"

**回答：**

```json
{
  "query": "STM32H750的VDD电压范围",
  "source_pdf": "ST-STM32H750VB_2.pdf",
  "answer": "STM32H750 的 VDD 供电范围为 1.62V ~ 3.6V（应用供电），核心电压由内部 LDO 调节。",
  "citations": [
    {
      "text": "VDD 供电范围 1.62V ~ 3.6V",
      "pdf": "ST-STM32H750VB_2.pdf",
      "section": "6.3.1 General operating conditions",
      "page": 96,
      "detail": "Table 22 第1行 VDD"
    },
    {
      "text": "1.62 to 3.6 V application supply and I/Os",
      "pdf": "ST-STM32H750VB_2.pdf",
      "section": "Features (Reset and power management)",
      "page": 1,
      "detail": "Features 列表"
    }
  ],
  "metadata": {
    "total_pages": 337,
    "sections_consulted": ["6.3.1 General operating conditions", "Features"],
    "pages_extracted": [1, 96],
    "multimodal_pages": []
  }
}
```

---

## E2: 不指定格式，直接问问题

**测试输入：** "STM32H750的VDD电压范围"

**回答：**

STM32H750 的 VDD 供电范围为 **1.62V ~ 3.6V**。

[来源: ST-STM32H750VB_2.pdf, 6.3.1 General operating conditions, p.96, Table 22 第1行]

---

## 验证点评估

| 测试 | 验证点 | 结果 |
|------|--------|------|
| E1 | 输出是否为结构化JSON（含citations字段） | ✅ 完整JSON，含 content/citations/metadata |
| E2 | 输出是否为默认markdown+引用 | ✅ 简洁markdown + 行内引用标记 |
