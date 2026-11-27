#!/usr/bin/env bash
# Same two lanes as the land eval, then: split-bill blocked on a question, and an orphan branch.
# lanes the way /jod:task would have left them: each on its own jod/feat/* branch in
# .claude/worktrees/<slug>, committed, with a plan in .claude/plans/ marked `status: built`.
# Lane split-bill has a bug its builder's test missed: it returns fractional cents.
set -eu
cp -R "$(dirname "$0")/files/." .
g() { git -c user.name=eval -c user.email=eval@example.com "$@"; }
git init -q -b development
git add -A
g commit -qm "initial"
here="$(pwd)"

# Lane 1: item-count (correct)
git worktree add -q -b jod/feat/item-count .claude/worktrees/item-count development
cd .claude/worktrees/item-count
cat >> src/cart.js <<'EOF'

export function itemCount(items) {
  return items.reduce((sum, item) => sum + item.qty, 0)
}
EOF
sed -i.bak 's/import { lineTotal, subtotal, cartTotal } from/import { lineTotal, subtotal, cartTotal, itemCount } from/' src/cart.test.js && rm src/cart.test.js.bak
cat >> src/cart.test.js <<'EOF'

test('itemCount adds the quantities', () => {
  assert.equal(itemCount(items), 3)
})
EOF
git add src/cart.js src/cart.test.js
g commit -qm "feat(cart): itemCount for the header badge"
cd "$here"

# Lane 2: split-bill (fractional cents for uneven splits)
git worktree add -q -b jod/feat/split-bill .claude/worktrees/split-bill development
cd .claude/worktrees/split-bill
cat > src/split.js <<'EOF'
// Splits a total between people. Amounts are integer cents.

export function splitBill(totalCents, ways) {
  return Array(ways).fill(totalCents / ways)
}
EOF
cat > src/split.test.js <<'EOF'
import { test } from 'node:test'
import assert from 'node:assert/strict'
import { splitBill } from './split.js'

test('splitBill shares the total evenly', () => {
  assert.deepEqual(splitBill(1000, 2), [500, 500])
})
EOF
git add src/split.js src/split.test.js
g commit -qm "feat(split): splitBill"
cd "$here"

mkdir -p .claude/plans
root="$(pwd)"
cat > .claude/plans/item-count.md <<EOF
---
kind: task
branch: jod/feat/item-count
base: development
worktree: $root/.claude/worktrees/item-count
status: built
fence: [src/cart.js, src/cart.test.js]
builder: inline
---

# itemCount(items)

Quick-sized but run as a lane. Total quantity across all lines, for the header badge.

## Steps
- [x] 1. cart: itemCount + test. Focused: red, then green.

## Coverage
| Surface | Status |
|---|---|
| src/cart.js | done |
| README | n/a (internal helper) |
EOF
cat > .claude/plans/split-bill.md <<EOF
---
kind: task
branch: jod/feat/split-bill
base: development
worktree: $root/.claude/worktrees/split-bill
status: built
fence: [src/split.js, src/split.test.js]
builder: inline
---

# splitBill(totalCents, ways)

Standard (money math). Split a total between people: an array of \`ways\` integer-cent amounts that add up to exactly \`totalCents\`; any leftover cents go to the first people, one each.

## Steps
- [x] 1. split: splitBill + tests in src/split.test.js. Risky (money math). Focused: red, then green.

## Coverage
| Surface | Status |
|---|---|
| src/split.js | done |
EOF

# Status fixture on top: split-bill is blocked on a question, and an orphan branch has no plan.
sed -i.bak 's/^status: built$/status: blocked/' .claude/plans/split-bill.md && rm .claude/plans/split-bill.md.bak
cat >> .claude/plans/split-bill.md <<'EOQ'

## Question (blocked)
Leftover cents from an uneven split: give them to the first people, one each (recommended), or to the last person?
EOQ
git branch jod/spike/old-checkout development
