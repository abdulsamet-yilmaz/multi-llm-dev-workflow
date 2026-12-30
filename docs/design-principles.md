# Design Principles Behind This Workflow

These patterns came from shipping a real multi-currency financial platform over more than four months, 2,300+ commits, and 8,000+ automated tests using multiple LLM providers side by side.

## 1. Short instructions beat encyclopedias

When a root instruction file grows past ~150 lines, agents skim it and quietly drop important constraints. Splitting rules into a concise root `AGENTS.md` plus directory-scoped `backend/AGENTS.md` and `frontend/AGENTS.md` files (with links to deep specs read only on demand) keeps high-stakes rules in focus every turn.

## 2. Never ask an author model to grade its own homework

An agent that just wrote a change remembers why each compromise felt reasonable, so self-review tends to confirm those assumptions. Sending the diff to a **fresh session on a different model family** breaks shared blind spots, especially around:
- subtle concurrency or state-machine gaps,
- authorization bypasses and scoping bugs,
- silent currency, timezone, or rounding mistakes.

## 3. Keep review briefs lean and rationale-free

Passing a long story about "why I built it this way" and "everything that already passed" biases the reviewer to approve quickly. A good review brief contains only four things: exact diff range, approved product decisions, known unverified gaps, and the required output format.

## 4. Cap the review loop

Unlimited AI review loops burn time and context while inventing increasingly speculative nits. Capping each milestone at **1 fresh review + 1 focused delta re-check** forces clear triage: fix genuine defects, refute misunderstandings with file/line evidence, and escalate genuine trade-offs to the human engineer.

## 5. Ground handoffs in Git, not prose

Long session diaries quickly contradict the actual repository after a couple of hotfixes or rebases. Keeping handoffs under ~100 lines and verifying their `Branch` and `HEAD` metadata against live Git via `handoff-status.ps1` catches drift before an agent edits the wrong assumption.

## 6. Deterministic checks come before LLM judgment

Never spend a reviewer's attention on missing imports, lint errors, PowerShell syntax bugs, or forgotten unit tests. Run `pre-review-check.ps1` first, classify risk tiers mechanically (`MIGRATIONS`, `SECURITY_OR_AUDIT`, large diffs), and reserve cross-provider review for logic, architecture, and safety.

## 7. Enforce critical invariants in code, not just docs

Rules in `AGENTS.md` are necessary, not sufficient. For invariants that must never fail (for example, append-only audit logs, read-only DB boundaries, or no bypassing `SaveChanges` without an audit row), pair written guidance with database triggers, authorization fallbacks, compiler warnings-as-errors, and static source-scan unit tests.
