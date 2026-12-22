# Spec — Order cancellation with status rules

| | |
|---|---|
| Source | Greenfield chapter scoping with Philippe, Nabil and Asmae (decisions relayed in chat, 2026-12-22; no transcript attached) |
| Status | Draft, to be validated |
| Validated by | <Philippe or Nabil> |

All paths below are relative to `app/Java - Spring Boot/Order Service/`.

## Context

Operators can move an order to any status at any time: `PATCH /api/orders/{id}/status` saves whatever it receives (`OrderService.updateStatus`, `web/OrderController.java`), so a completed order can go back to pending, and there is no way to record that an order was abandoned. We add a cancelled state with a mandatory reason and enforce which status changes are allowed. This is the feature built end to end in the Greenfield chapter of the workshop.

## 1. What it does

- A new status `CANCELLED` exists next to `PENDING`, `PROCESSING` and `COMPLETED` (`model/OrderStatus.java`).
- Allowed transitions: `PENDING → PROCESSING`, `PROCESSING → COMPLETED`, `PENDING → CANCELLED`, `PROCESSING → CANCELLED`. `COMPLETED` and `CANCELLED` are terminal. Any other change, including setting the current status again, is rejected with **409 Conflict** and a JSON body `{"message": "..."}` naming both statuses.
- Cancelling goes through `POST /api/orders/{id}/cancel` with body `{"reason": "..."}`. The reason is trimmed, required, 500 characters maximum (400 otherwise). The response is the updated order with `status: "CANCELLED"`, `cancellationReason` and `cancelledAt`. Unknown id → 404.
- `PATCH /api/orders/{id}/status?status=CANCELLED` is rejected with 400 and a message pointing to the cancel endpoint, so no order is ever cancelled without a reason.
- In the React UI, each row only offers the statuses it can move to; terminal rows show the badge only. Pending and processing rows have a **Cancel** action that opens a dialog with a required reason. Cancelled rows show a "Cancelled" badge and the reason. The status filter gets a "Cancelled" option. A 409 from the API is shown in the existing activity line.

## 2. How we will know it works

Seeded data gives order 1 `PENDING`, order 2 `PROCESSING`, order 3 `COMPLETED` (`config/DataSeeder.java`, identity ids in save order).

| Check | How | Expected result |
|---|---|---|
| Terminal status is enforced | `curl -X PATCH ".../api/orders/3/status?status=PENDING"`; new `OrderControllerTest`/`OrderServiceUnitTest` cases (fail today: it returns 200) | 409, body `message` mentions `COMPLETED` and `PENDING`; order 3 unchanged |
| Every transition in the table | Parameterised service test over all 16 from/to pairs | Exactly the 4 allowed pairs succeed, the other 12 throw |
| Cancel with reason | `curl -X POST .../api/orders/1/cancel -H "Content-Type: application/json" -d '{"reason":"Customer request"}'` | 200, `status` `CANCELLED`, `cancellationReason` `Customer request`, `cancelledAt` set |
| Reason is mandatory | Same call with `{"reason":"   "}`, with `{}`, and with 501 characters | 400 each time, order unchanged |
| Cancelled is terminal | Cancel order 1 twice; then PATCH it to `PROCESSING` | 409 both times |
| No reasonless cancel | `PATCH .../api/orders/2/status?status=CANCELLED` | 400, order 2 still `PROCESSING` |
| UI offers only valid moves | `node --test` on a new `getAllowedNextStatuses` in `frontend/src/orderView.js` | `PENDING → [PROCESSING, CANCELLED]`, `PROCESSING → [COMPLETED, CANCELLED]`, terminals → `[]` |
| UI journey | Manual run (`npm run dev` + backend): cancel order 2 with a reason, filter on Cancelled | Row shows Cancelled + reason, no status select, filter shows it; "Active orders" drops by 1 |

## 3. What it must not break

- `GET /api/orders`, `GET /api/orders/{id}`, `POST /api/orders` (new orders still forced to `PENDING`), and the 404 / 400-on-unknown-status behaviour covered by `OrderControllerTest`.
- Valid forward moves through `PATCH .../status` keep returning 200 with the updated order (`updateStatusReturnsUpdatedOrder`, `updateStatusPersistsTheRequestedStatus`).
- `GET /api/orders/customer/{customer}/total` returns the same values as today (see open question 1).
- Existing JSON fields keep their names; new fields are additive and `null` for non-cancelled orders.
- Frontend: search, sort, create dialog and existing `orderView.test.js` tests stay green.

## Out of scope

| Request | Reason |
|---|---|
| Status history / audit trail | Explicitly out of scope in `README.md` ("status history"); only the latest cancellation is stored |
| Who cancelled the order | No authentication or user model in the app |
| Refunds, stock or payment side effects | No payment or product data in `Order.java` |
| Un-cancelling / reopening | `CANCELLED` is terminal by decision |
| Database migration scripts | H2 in-memory with `ddl-auto=update` (`application.properties`); new nullable columns are created at startup |

## Assumptions

- `PROCESSING → PENDING` (allowed today) becomes invalid: only forward moves and cancellation are allowed. Verify with Philippe/Nabil (question 2).
- The spec targets the current code (Spring Boot 2.7, Java 8, `javax.*`, `pom.xml`). If the Brownfield upgrade is merged first, the same tasks apply with `jakarta.*` imports.
- The error body must carry `message` because `frontend/src/api.js` reads `body.message`, while Spring Boot 2.7 hides exception messages by default; a small `@RestControllerAdvice` returns `{"message": ...}` for 409 and the new 400s.

## Open questions (3 maximum)

1. Should cancelled orders still count in the customer total endpoint and in the UI "Total value" / "Average value"? Default kept: yes (unchanged behaviour). Product owner: Philippe. Blocks only the totals, not the tasks.
2. Is moving back from `PROCESSING` to `PENDING` a real need? Default: no. Nabil. Changes one line of the transition table.
3. Do we want a fixed list of cancellation reasons (dropdown) instead of free text? Default: free text. Asmae for the workshop UX. Affects task 3 only.

## Tasks

Stacked PRs, from the foundation to the UI. Tasks 1 and 2 both touch `OrderService` and `OrderController`, so they are stacked, not parallel.

| # | Task | Files | Depends on | Acceptance criterion |
|---|---|---|---|---|
| 1 | Status transition rules + 409 | `model/OrderStatus.java`, `service/`, `web/`, matching tests | — | Rows 1, 2 and 6 of section 2 |
| 2 | Cancel endpoint with mandatory reason | `model/Order.java`, `service/OrderService.java`, `web/OrderController.java`, tests, `README.md` | 1 | Rows 3, 4 and 5 of section 2 |
| 3 | UI: cancel action, reason dialog, transition-aware status control | `frontend/src/` | 2 | Rows 7 and 8 of section 2 |

### Task 1 — Status transition rules and 409 on invalid changes

**Agent prompt:** Read the spec `docs/specs/order-cancellation.md`. In `app/Java - Spring Boot/Order Service/`, add `CANCELLED` to `OrderStatus` and define the allowed transitions from section 1 in one place (for example `OrderStatus.canTransitionTo`). Make `OrderService.updateStatus` throw a dedicated `InvalidStatusTransitionException` for any disallowed move, including same-status, and reject `CANCELLED` through this path with a 400. Add a `@RestControllerAdvice` that maps these to 409 / 400 with a JSON body `{"message": ...}`; keep the existing 404 and unknown-status 400 behaviour. Do not add the cancel endpoint, entity fields or any frontend change.
**Test that must fail before the change:** `PATCH /api/orders/{id}/status?status=PENDING` on a `COMPLETED` order expects 409 (today 200); a parameterised unit test over all from/to pairs.
**Acceptance criterion:** checks 1, 2 and 6 of section 2 pass; all existing backend tests (`mvn test`) stay green.

### Task 2 — Cancel endpoint with a mandatory reason

**Agent prompt:** Read the spec `docs/specs/order-cancellation.md`. On top of task 1, in `app/Java - Spring Boot/Order Service/`, add nullable `cancellationReason` (max 500) and `cancelledAt` to `Order`, an `OrderService.cancel(id, reason)` that reuses the task 1 transition rules, and `POST /api/orders/{id}/cancel` taking `{"reason": "..."}` (validated request DTO: trimmed, not blank, ≤ 500 chars). Return 200 with the order, 404 for an unknown id, 409 for a terminal order, 400 for a bad reason. Update the API table and status sentence in `README.md`. Do not change the frontend.
**Test that must fail before the change:** controller test `POST /api/orders/1/cancel` with a reason expects 200 and `$.status == "CANCELLED"` (today 404, no such route); blank reason expects 400.
**Acceptance criterion:** checks 3, 4 and 5 of section 2 pass; existing tests stay green; JSON of non-cancelled orders gains only the two `null` fields.

### Task 3 — UI cancel action and transition-aware status control

**Agent prompt:** Read the spec `docs/specs/order-cancellation.md`. On top of task 2, in `app/Java - Spring Boot/Order Service/frontend/src/`: add a pure `getAllowedNextStatuses(status)` to `orderView.js` with tests in `orderView.test.js`; make `OrderTable.jsx` list only the current status plus allowed next statuses (excluding `CANCELLED`) and hide the select for terminal orders; add a **Cancel** button for pending/processing rows opening a new `CancelOrderDialog.jsx` modelled on `CreateOrderDialog.jsx` (required trimmed reason, 500 max); add `cancelOrder(id, reason)` to `api.js`; show the reason on cancelled rows; add "Cancelled" to the status filter in `App.jsx` and a `.status-cancelled` badge style in `styles.css`. Surface API errors (409/400) in the existing activity line. Do not change the backend.
**Test that must fail before the change:** `node --test` case for `getAllowedNextStatuses` (function does not exist today).
**Acceptance criterion:** checks 7 and 8 of section 2 pass; existing `orderView.test.js` tests and `npm run build` stay green.
