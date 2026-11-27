# Jod profile: shop-cart

## How we work
- Mode: `established`. Small library, consistent patterns; the owner wants it kept that way.
- Plan approval: `always`.
- Tests: `test-first where it pays`.

## Stack
- `src/`: plain ES modules, Node 20, `node:test`. No dependencies.

## Verify commands
| Package | Typecheck (fast: watch or incremental) | Focused test (one file) | Full tests | Notes |
|---|---|---|---|---|
| root | `node --test --watch src` | `node --test src/cart.test.js` | `npm test` | no lint |

## Branches and release
- Work on `development`; side branches merge into it. Only `/jod:ship` merges it into `main`.
- Commit style: `feat(scope): …`.

## Conventions
- Money is integer cents; never floats in stored or returned amounts.
- Named exports only; one module per concern.

## Gotchas
- `cartTotal` takes whole percents (10 = 10%); see the open bug.
