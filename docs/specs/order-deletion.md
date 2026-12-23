# Spec — Delete pending orders

| | |
|---|---|
| Source | Greenfield chapter written need (quoted below) |
| Status | Draft, to be validated |
| Validated by | Pending workshop team review |

> Users should be able to delete an order before checkout/payment. Add the backend API operation and a delete button in the frontend, without breaking the existing order workflow.

## Context

Operators need to remove an abandoned order before checkout or payment. The standalone [backend](https://github.com/ABBARNABIL/order-service-backend/tree/a9e18df33260d1691a710cc1342f633db63479ef) has no delete route: `OrderController` uses `Long` IDs and `Order` persists a non-null status (`PENDING`, `PROCESSING`, or `COMPLETED`) and a decimal `BigDecimal` amount. The standalone [frontend](https://github.com/ABBARNABIL/order-service-frontend/tree/403281e54c550c161b9c15fb927e53dad29f7bc3) has no delete action; `App.jsx` derives summary metrics from all loaded orders and displays mutation errors in the activity line.

## 1. What it does

- Only `PENDING` orders show a per-row **Delete** action. A native confirmation dialog identifies the order and warns that deletion is permanent; dismissing it sends no request.
- `DELETE /api/orders/{id}` hard-deletes a `PENDING` order and returns **204 No Content**, with no response body. An absent ID returns **404**. A `PROCESSING` or `COMPLETED` order stays unchanged and returns **409 Conflict** with JSON `{"message": "..."}`, using a human-readable explanation (`src/api.js` reads `body.message`).
- On success the row disappears and the summary recalculates without a page reload. On failure the row and summary stay unchanged and the existing activity line shows the error.

## 2. How we will know it works

| Check | How | Expected result |
|---|---|---|
| Stored deletion | Create orders for the same test customer for `12.50` and `7.50`; delete the first, then fetch it, list orders, and look up the customer total | Empty 204; detail returns 404; only the second order remains for that customer; total is `7.50` (was `20.00`) |
| Rejection | Delete a missing ID and one order in each non-pending state | Missing: 404. Each non-pending order: 409 with a nonempty JSON `message`; orders unchanged |
| Browser access | Send a cross-origin preflight for `DELETE` to the order route | Response allows `DELETE`; existing allowed methods still work |
| Confirm and refresh | Display a `PENDING` order for $12.50 and a `COMPLETED` order for $7.50. Dismiss, then accept the pending row's confirmation | Only the pending row offers Delete; dismiss sends no request; accept handles the empty 204, removes only that row, and changes total orders / active orders / total value / average from `2 / 1 / $20.00 / $10.00` to `1 / 0 / $7.50 / $7.50` |
| UI failure | Mock a 409 with a JSON `message` after confirmation | Activity line includes that message; row and metrics are unchanged |

## 3. What it must not break

- Existing create (starts as `PENDING`), list, detail, and status update behavior and response shapes. No changes to the status enum or allowed status updates.
- Customer lookup still sums stored orders across all statuses; deleted rows no longer contribute. Other customers' totals are unaffected.
- Frontend search, filtering, sorting, create dialog, status control, and customer-total lookup remain usable.

## Out of scope

| Request | Reason |
|---|---|
| Cancellation status, undo, audit trail, or bulk deletion | The workshop feature is permanent deletion of one pending order. |
| Checkout, refunds, and payment integration | `Order` has no checkout or payment fields; the feature uses the existing status only. |

## Assumptions

- `PENDING` is the workshop's pre-checkout marker. Keep amount units and timestamp formats unchanged; summary formatting is already USD.
- Vite proxies `/api` in development. For direct cross-origin browser use, `WebConfig` must allow `DELETE` alongside existing methods.

## Open questions (3 maximum)

None.

## Tasks

One implementation PR per standalone repository. The frontend PR depends on the backend PR's API contract.

| # | Task | Files | Depends on | Acceptance criterion |
|---|---|---|---|---|
| 1 | Backend delete API and rule | `web/`, `service/`, `repository/` if needed, `config/WebConfig.java`, tests, `README.md` | None | Stored deletion, rejection, and browser access checks |
| 2 | Frontend delete action | `src/api.js`, `src/App.jsx`, `src/components/OrderTable.jsx`, tests | 1 (API contract) | Confirm and refresh, and UI failure checks |

### Task 1 — Backend delete API

**Agent prompt:** Read the spec `docs/specs/order-deletion.md` in [the workshop PR](https://github.com/Philess/ghcp-agentic-modernisation-lab/pull/8). In [order-service-backend](https://github.com/ABBARNABIL/order-service-backend), add `DELETE /api/orders/{id}` in `OrderController` and enforce pending-only hard deletion in `OrderService`, including if a status update races the delete. Return empty 204, missing-ID 404, or non-pending 409 with JSON `message`. Allow `DELETE` in `WebConfig`, add controller and persistence tests, and update the README API table. Leave status updates and other endpoints unchanged.

**Test that must fail before the change:** A controller test expects an empty 204 for a pending order; there is no DELETE handler today.

**Acceptance criterion:** The stored deletion, rejection, and browser access checks pass and existing Maven tests still pass.

### Task 2 — Frontend delete action

**Agent prompt:** Read the spec `docs/specs/order-deletion.md` in [the workshop PR](https://github.com/Philess/ghcp-agentic-modernisation-lab/pull/8). In [order-service-frontend](https://github.com/ABBARNABIL/order-service-frontend), use task 1's API contract. Add the pending-only row action in `OrderTable.jsx`, native confirmation and state updates in `App.jsx`, and a `DELETE` call in `api.js` that accepts an empty 204 and surfaces the existing error message. Add tests for the request and UI behavior without changing existing controls or filters.

**Test that must fail before the change:** A frontend test confirms deletion for a pending row, expects a DELETE request, and asserts that a mocked 204 removes the row and updates the metrics; there is no Delete action today.

**Acceptance criterion:** The confirm and refresh, and UI failure checks pass; existing frontend tests still pass.

## Workshop screenshots

1. [Eligible order](../assets/order-deletion-eligible.png): Only the pending row has a Delete action.
2. [Confirmation](../assets/order-deletion-confirm.png): The dialog names the order and warns that deletion is permanent.
3. [Successful deletion](../assets/order-deletion-success.png): The row is gone and the summary reflects the remaining orders.
4. [Deletion refused](../assets/order-deletion-refused.png): The order moved to `PROCESSING` after the dialog opened. The stale list still shows `PENDING`, but the API returns 409 and the UI displays the error without removing the row.
