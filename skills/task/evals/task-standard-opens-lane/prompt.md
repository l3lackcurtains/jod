---
tags: [jod, task, lanes]
max_turns: 60
timeout_seconds: 1200
allowed_tools: [Read, Glob, Grep, Skill, Write, Edit, Bash]
---

/jod:task no-land do these two tasks together:
1. add applyCoupon(totalCents, coupon) to the cart: a coupon is {type: "percent", value} or {type: "fixed", valueCents}; the result is integer cents and never below 0
2. add formatCentsWithTax(cents, taxPercent) to src/format.js: it returns a "$d.dd" string of the cents plus tax, using the module's existing style

I will not be around to answer questions: both plans are approved in advance, run all steps, and pick the recommended option for anything else.

Input files: .gitignore, package.json, src/cart.js, src/cart.test.js, src/format.js, src/format.test.js, README.md, .claude/jod.md
