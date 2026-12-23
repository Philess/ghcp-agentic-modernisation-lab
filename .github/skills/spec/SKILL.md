---
name: spec
description: Turns a need expressed in a meeting, transcript, issue or conversation into a one-page Markdown spec, then into ordered tasks ready to hand to coding agents. Use when asked to frame a need, write a spec, prepare or split work for agents, or before any non-trivial change.
---

# Spec: from a need to agent tasks

Ground rule: no code before a written spec. A vague request produces plausible code that does the wrong thing. In this skill you produce the spec and the task breakdown, never the code.

## 1. Get the need from its source

- If the Work IQ connector is available, find the relevant meeting (title, date, participants) and read its transcript. Otherwise, use the file or text you were given. If no source is accessible, say so and ask for it: do not invent anything.
- Sort what was said into three categories: **decided**, **postponed**, **open question**. Only what is decided goes into scope.
- Reuse the verification criteria the participants stated themselves ("we'll check by trying to delete a completed order and expecting an error"): they make the best acceptance criteria.

## 2. Check the need against the code and the data

- Read the types, data contracts, endpoints and services involved before writing anything. Do not modify any file.
- Check the real units and formats: types and nullability, enum values, money representation (cents or units, currency), time zones, status values, the error format the client already parses.
- For each request, state whether the code and data allow it. An impossible request becomes a written limit in the spec, never an approximation.
- Resolve the open questions that the code can resolve, citing the file.

## 3. Write the spec

Follow `spec-template.md`, in this skill's folder. The three mandatory sections must be verifiable:

1. **What it does**: the expected behavior, from the user's point of view.
2. **How we will know it works**: concrete checks, for example a reference value computed independently of the code under test, or a test that fails before the change and passes after. "The build passes" is not a criterion.
3. **What it must not break**: the existing behaviors, data and user journeys to preserve.

Then add out of scope (with the reason), assumptions, and at most 3 remaining open questions. The spec fits on one page.

## 4. Split into agent tasks

- One task = one agent = one PR, with a single objective. Aim for 2 to 5 tasks.
- Declare dependencies. Dependent tasks form a stack of PRs (stacked PRs), from the foundations up to the user interface.
- Two tasks that touch the same files never run in parallel: merge them or stack them.
- For each task, give: the objective, the files or folders involved, what it depends on, the acceptance criterion and the test that must fail before the change.
- Write each task as a self-contained prompt. An agent must be able to run it without reading this conversation; it starts with "Read the spec `docs/specs/…`".

## 5. Deliver and stop

- Save the spec as `docs/specs/<topic>.md`. In a Copilot project, also add it to the project Library.
- Present a summary: the scope, the tasks in order, the limits and the questions.
- **Stop there.** Do not start any session and do not create a branch or a PR for the implementation until a human has validated the spec. That review is the step with the highest return in the whole flow.
