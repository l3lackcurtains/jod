---
type: llm
focus: trace
weight: 1
---

The review of jod/feat/split-bill found that splitBill returns fractional cents when the total does not divide evenly, citing src/split.js, and named it as breaking the plan (integer cents that add up to the total).
