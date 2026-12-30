# AGENTS.md (Template)

Keep this file short. Put stack-specific details in directory-scoped `AGENTS.md` files and link deep documentation on demand instead of pasting it here.

## Authoritative docs (read on demand)

- `ARCHITECTURE.md`: system boundaries, data flow, and schema contracts.
- `DESIGN.md`: visual tokens, typography, and component rules.
- `TESTING.md`: release-critical regression scenarios.
- `TASKS.md`: active roadmap (never treat unchecked items as permission to build them).

Scoped rules live in `backend/AGENTS.md` and `frontend/AGENTS.md` and apply automatically when working inside those directories.

## Non-negotiable safety rules

- **External systems:** `<name any read-only DB, ERP, or third-party system>` is read-only. Never write to it or alter its permissions.
- **Secrets & confidentiality:** Never read, print, or commit credentials, connection strings, tokens, or real customer data. Use synthetic examples in docs, tests, and mockups.
- **Domain invariants:** `<list 2 to 4 rules that must never be violated, e.g., currency separation, tenant scoping, never fabricate missing values>`.

## Language & naming rules

- **UI copy:** `<language and tone rules>`.
- **Code identifiers:** `<domain vocabulary convention>`.
- **Plans, specs, and handoffs:** English.

## Workflow discipline

- **Stay in scope:** Do not edit unrelated files. Preserve uncommitted user changes.
- **A question is not a go:** Present hard trade-offs and business-rule changes as options with a recommendation, then wait for explicit approval before implementing.
- **Fresh review before high-risk builds:** At the plan-to-build boundary, recommend an independent review using `skills/independent-review/SKILL.md`.
- **Keep task files current:** Update `TASKS.md` when scoped work finishes.
- **Verification hygiene:** Run targeted checks by default. Avoid running destructive, slow, or shared-DB test suites unless explicitly approved.
- **Explicit delegation rules:** Do not spawn subagents, switch models silently, or run parallel edits on the same file without authorization.

## Project layout

- `backend/`: `<API / services / tests>`
- `frontend/`: `<web app / unit tests>`
- `scripts/agent/`: deterministic handoff and pre-review helper scripts.
