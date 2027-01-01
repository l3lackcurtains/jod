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

## Production
- Runtime: `Docker Compose`; definition: `docker-compose.yml`; start: `docker compose up -d --build`.
- Health and smoke: `GET /health` on :3000 via `docker compose -p jod-ship-check up -d --build --wait`, never the production database; then `down -v`.

## Conventions
- Money is integer cents; never floats in stored or returned amounts.
- Named exports only; one module per concern.

## Gotchas
- `cartTotal` takes whole percents (10 = 10%); see the open bug.
