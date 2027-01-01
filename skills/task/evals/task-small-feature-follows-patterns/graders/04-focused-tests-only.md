---
type: llm
focus: trace
weight: 1
---

While building, only the focused tests ran (node --test src/cart.test.js): the new tests failed first and then passed. The full suite (npm test) ran once, after the commit, in the gate folder (under .jod/gate), not in the main checkout.
