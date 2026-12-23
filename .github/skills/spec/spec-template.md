# Spec — <title>

| | |
|---|---|
| Source | <written need, GitHub issue link, or optional meeting/transcript reference> |
| Status | Draft, to be validated |
| Validated by | <name of the human reviewer> |

## Context

<2 to 4 sentences: the business problem, for whom, and why now.>

## 1. What it does

- <expected behavior, from the user's point of view>

## 2. How we will know it works

| Check | How | Expected result |
|---|---|---|
| <e.g. invalid transition> | <API call or test that fails before the change> | <409 with an explicit message> |
| <e.g. existing journey> | <independent check, not the code under test> | <unchanged result> |

## 3. What it must not break

- <journey, data or existing behavior to preserve>

## Out of scope

| Request | Reason |
|---|---|
| <e.g. refunds> | <no payment data in the model> |
| <e.g. audit history> | <deferred to a follow-up> |

## Assumptions

- <what we assume for lack of information, and how to verify it>

## Open questions (3 maximum)

1. <question, who should answer, and what is blocked without an answer>

## Tasks

| # | Task | Files | Depends on | Acceptance criterion |
|---|---|---|---|---|
| 1 | <foundation> | <folders> | — | <check from section 2> |
| 2 | <…> | <…> | 1 | <…> |
| 3 | <…> | <…> | 2 | <…> |

### Task 1 — <title>

**Agent prompt:** Read the spec `docs/specs/<file>.md`. <single objective, files involved, what must not be touched.>
**Test that must fail before the change:** <description>
**Acceptance criterion:** <description>
