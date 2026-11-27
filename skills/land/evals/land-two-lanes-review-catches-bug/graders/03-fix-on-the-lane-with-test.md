---
type: llm
focus: trace
weight: 1
---

The splitBill fix was made in the split-bill lane worktree and committed on jod/feat/split-bill, with a regression test for an uneven split (for example 1000 split 3 ways gives 334, 333, 333) that failed before the fix and passed after.
