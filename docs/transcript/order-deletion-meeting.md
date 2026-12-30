# Meeting transcript — Order Service: deleting pending orders

| | |
|---|---|
| Meeting | Order Service kickoff: delete an order before checkout |
| Date | 2026-12-15, 10:00 |
| Duration | 9 min |
| Attendees | Jordan (Product Owner), Camille (Operations Manager), Alex (Backend Developer), Sam (Frontend Developer), Riley (QA Engineer) |
| Note | Fictional sample transcript for the workshop. Use it as the meeting source when you cannot use Work IQ with a real meeting. |

---

**[00:00:03] Jordan:** Okay, I think everybody is here. Thanks for joining. This one is short: we want to agree on one small feature for the Order Service so Alex and Sam can start. Camille, you raised it, can you frame it?

**[00:00:14] Camille:** Sure. On the operations side we have a recurring problem. Customers start an order, then they never finish. They close the tab, the payment never happens. Those orders just sit there as pending and they pollute everything: the list, the numbers at the top of the screen, the customer totals. Right now we cannot get rid of them. Someone has to clean the database by hand.

**[00:00:41] Jordan:** So the need in one sentence: users should be able to delete an order before checkout or payment. We add the operation in the backend API, a delete button in the frontend, and we do not break the existing order workflow. Does that sound right?

**[00:00:56] Camille:** Yes, that's exactly it.

**[00:01:00] Alex:** Just so I understand "before checkout or payment". The order has no payment information. It has an id, a customer, an amount and a status: pending, processing or completed. The status is the only marker I have.

**[00:01:15] Camille:** Pending means the customer has not checked out yet. Processing means it has been paid and we are preparing it. Completed is done.

**[00:01:26] Jordan:** Then let's be explicit: pending is our "before checkout" marker, and only pending orders can be deleted.

**[00:01:33] Alex:** Okay. What happens when someone tries to delete a processing or a completed order? Do I silently ignore it, or return an error?

**[00:01:42] Camille:** An error, please. Never silent. If it does not work, the person needs to understand why.

**[00:01:49] Alex:** Then I would return a 409 Conflict with a readable message, and leave the order untouched. And a 404 if the id does not exist.

**[00:01:58] Sam:** On the frontend we already show API errors in the activity line at the bottom, and our API client reads the `message` field from the error body. So if the 409 comes with a JSON body with a message, it just works.

**[00:02:11] Alex:** Perfect, I will return `{"message": "..."}` with a human-readable sentence.

**[00:02:18] Jordan:** And when it works?

**[00:02:20] Alex:** Standard: 204 No Content, empty body.

**[00:02:25] Sam:** Heads up, that means my API function must accept an empty response. Today it parses JSON on everything.

**[00:02:33] Jordan:** Noted. Camille, one question: should the order disappear, or be marked as cancelled?

**[00:02:40] Camille:** Gone. Really gone. These are abandoned carts, nobody needs them.

**[00:02:46] Alex:** So a hard delete, the row is removed from the database.

**[00:02:50] Jordan:** Yes. A cancelled status is a good idea, but it is a different feature: new status, a reason, transition rules. Let's park it.

**[00:03:00] Camille:** What about an audit trail? Who deleted what?

**[00:03:04] Jordan:** Also later. Same for undo. If it is deleted, it is deleted, and that is why the confirmation matters.

**[00:03:12] Camille:** Agreed. Could I select twenty pending orders and delete them all at once?

**[00:03:18] Jordan:** Not for now. One order at a time. If that works for you we can look at bulk deletion in a follow-up.

**[00:03:26] Camille:** Fine.

**[00:03:29] Sam:** For the screen, I would add a Delete button on each row, but only on pending rows. Processing and completed rows do not show it.

**[00:03:38] Camille:** Yes. And a confirmation before anything happens, with the order number and a warning that it is permanent.

**[00:03:46] Sam:** The native browser confirmation is enough for me, no need to build a custom modal. If they dismiss it, no request is sent.

**[00:03:55] Jordan:** Good enough for now.

**[00:03:58] Sam:** When it succeeds the row disappears and the summary at the top, total orders, active orders, total value and average, updates without reloading the page. It is all computed from the loaded orders.

**[00:04:12] Camille:** And if it fails, the row stays?

**[00:04:15] Sam:** The row stays, the numbers do not change, and the error shows in the activity line.

**[00:04:21] Alex:** There is a case we should think about. Camille has the list open, an order shows as pending, and meanwhile a colleague moves it to processing. She clicks Delete on a stale row.

**[00:04:33] Camille:** That happens, yes. Sometimes two of us are on the screen.

**[00:04:38] Alex:** So the rule must be enforced in the backend at delete time, not trusted from what the screen thinks. If it moved to processing, the answer is a 409 and the screen shows the error. And I will make sure a status update happening at the same moment cannot slip through.

**[00:04:54] Jordan:** Good. Sam, same flow on your side: you get a 409, you show the message, you do not remove the row.

**[00:05:00] Sam:** Yes.

**[00:05:03] Alex:** One technical point so nobody is surprised. In development the Vite dev server proxies `/api`, so the browser never makes a cross-origin call. But anyone calling the API from another origin sends a preflight request, and our CORS configuration does not allow DELETE today. I will add it without changing what is already allowed.

**[00:05:21] Jordan:** Add it to the list. What do we absolutely not want to break?

**[00:05:26] Camille:** Creating an order, it still starts as pending. Also the list, the detail, and changing the status.

**[00:05:34] Sam:** On the frontend: search, filters, sorting, the create dialog, the status control and the customer total lookup.

**[00:05:42] Alex:** And the customer total. It sums the orders of a customer across all statuses. After a deletion the deleted order must not count anymore, and other customers must not be affected.

**[00:05:53] Riley:** That one is easy to test. Can I propose how I would check all this?

**[00:05:58] Jordan:** Please.

**[00:06:00] Riley:** Backend first. Take a test customer and create two orders, 12.50 and 7.50. The customer total is 20. Delete the first one. Then: fetching the deleted order gives 404, the list only has the second one, and the customer total is 7.50.

**[00:06:20] Alex:** And the delete itself returns an empty 204.

**[00:06:24] Riley:** Right. Then rejections: delete an id that does not exist, 404. Then one order in each non-pending status, each one gives 409 with a message, and the orders are unchanged.

**[00:06:39] Riley:** And the browser access: send a preflight for DELETE on the order route and check the response allows DELETE and the other methods still work.

**[00:06:50] Sam:** For the screen I can display a pending order for 12.50 and a completed one for 7.50. The summary shows 2 orders, 1 active, 20 dollars total value and 10 average. First I dismiss the confirmation: nothing happens, no request. Then I accept: only the pending row goes away, and the summary becomes 1 order, 0 active, 7.50 total value and 7.50 average.

**[00:07:14] Riley:** And the failure case on the screen: mock a 409 with a message after the confirmation. The message appears in the activity line, and the row and the numbers do not move.

**[00:07:26] Jordan:** That is very concrete, thank you.

**[00:07:30] Riley:** One question. The amounts, are they in cents or in dollars? I want the right values in my tests.

**[00:07:37] Alex:** I believe they are decimals with two digits, not cents, and the summary is already formatted in dollars. But I want to confirm that in the code before we write it down.

**[00:07:47] Jordan:** Please do. And let's not change amount units or date formats in this feature.

**[00:07:54] Camille:** One last thing. Since there is no payment data in the order, I assume we do not touch checkout, refunds or any payment integration here?

**[00:08:03] Jordan:** Correct, that is out. We only use the existing status.

**[00:08:09] Jordan:** Let me recap. Decided: only pending orders can be deleted, permanently, one at a time. The API is a DELETE on the order: 204 when it works, 404 when the id is unknown, 409 with a readable message when the order is processing or completed. The screen has a Delete button on pending rows only, with a native confirmation, the row and the summary update without reload, and errors go to the activity line. CORS must allow DELETE. Nothing existing breaks: create, list, detail, status update, customer totals, search, filters, sorting. Parked for later: cancelled status, undo, audit trail, bulk deletion. Out: checkout, refunds, payments. Open: the amount units, Alex will check the code.

**[00:08:52] Camille:** That is what I needed. Thanks all.

**[00:08:55] Jordan:** Thanks everyone. Before anyone writes code, I will turn this into a one-page spec so we can review it together. Then Alex and Sam split the work.
