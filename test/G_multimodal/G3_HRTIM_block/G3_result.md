# G3: HRTIM的框图中有几个从定时器？

**问题：** "HRTIM的框图中有几个从定时器？"

**处理方式：** HRTIM 框图在 RM0433 第37章 (p.1221)。数据手册 3.29.1 节 (p.41) 也有文字描述。

**回答：**

HRTIM1 包含 **5 个从定时器**（Timer A ~ Timer E），加上 1 个主定时器（Master Timer），共 6 个定时器单元。

每个从定时器提供 2 个高分辨率输出（共 10 个输出），输出可两两配对插入死区时间。

结构：
```
HRTIM1
├── Master Timer (主定时器) — 提供同步和全局时基
├── Timer A (从定时器A) → 输出 TA1, TA2
├── Timer B (从定时器B) → 输出 TB1, TB2
├── Timer C (从定时器C) → 输出 TC1, TC2
├── Timer D (从定时器D) → 输出 TD1, TD2
└── Timer E (从定时器E) → 输出 TE1, TE2
```

[来源: ST-STM32H750VB_2.pdf, 3.29.1 High-resolution timer (HRTIM1), p.41]
[来源: rm0433...pdf, 37 高分辨率定时器 (HRTIM), p.1221]

---

## 验证点评估

| 验证点 | 结果 |
|--------|------|
| 需要解析RM0433中的HRTIM框图 | ✅ 从文字描述和框图中确认 5 个从定时器 |
