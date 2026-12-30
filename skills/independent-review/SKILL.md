---
name: independent-review
description: Run a fresh, cross-provider independent review of an implementation plan, code diff, financial/domain change, security/auth change, or whole branch. Enforces lean rationale-free briefs, risk-tiered effort, parent triage, and a hard loop cap.
user-invocable: true
---

# Independent Review Workflow

Use this skill when the user asks for a fresh review, independent review, plan review, whole-branch review, or a re-check of prior findings.

## 1. Authorization & Model Discipline

- **Explicit authorization only:** Never dispatch a reviewer unless the user requested or approved it. A question is not approval.
- **No silent fallback:** If the chosen reviewer or reasoning effort is unavailable, stop and report it rather than substituting another model.
- **Fresh session per pass:** Every review and every delta re-check runs in a brand-new context with no parent conversation history.
- **Prefer another model family:** When possible, review code authored by Provider A with a model from Provider B to reduce shared blind spots.

## 2. Classify Risk Tier

| Review scope | Tier | Effort | Reviewer |
|---|---|---|---|
| Implementation plan / spec | `standard-review` | `Medium` | Fresh cross-provider model |
| Frontend / UI change | `standard-review` | `Medium` | Fresh cross-provider model |
| Financial / domain math, SQL scoping | `high-stakes-review` | `High` | Fresh cross-provider model |
| Security, auth, audit, DB migrations | `high-stakes-review` | `High` | Fresh cross-provider model |
| Whole-branch final review | `high-stakes-review` | `High` | Fresh cross-provider model |
| Copy, formatting, mechanical accepted fix | `parent-self-check` | Parent | No delegate needed |

Never downgrade domain math, auth, audit, SQL, migrations, or disputed findings to `parent-self-check`.

## 3. Lean, Rationale-Free Review Brief

Keep the brief to roughly 10 to 15 lines. Exclude parent conversation history, justifications ("why I picked X"), repeated standard repo rules, and long summaries of already-passed checks (which cause anchoring bias).

Include exactly four blocks:
1. **Scope & task-specific refs:** Exact Git range (state whether uncommitted/untracked files are included and list unrelated noise to ignore) plus only task-specific specs or mockups.
2. **Approved decisions & deferrals:** Facts only (explicit user decisions and deferred scope so the reviewer focuses on real bugs).
3. **Known gaps & deterministic check output:** What was not verified (for example, skipped integration tests) and compact flags from `scripts/agent/pre-review-check.ps1`.
4. **Focus & output contract:**
   - Read-only review: do not edit files or spawn subagents.
   - Inspect highest-risk areas first (implicit state machines, overlapping async/UI states, auth/scoping, domain invariants, regressions).
   - Group findings as `Critical`, `Major`, `Minor`, or `Question`, each with `file:line`, concrete risk, and minimal fix.
   - End with one verdict: `Approve`, `Approve with minor notes`, or `Changes requested`.

## 4. Parent Triage

Verify every returned finding against the actual code and requirements before responding:
1. **Accepted:** Confirmed valid. Note whether it is a small mechanical fix or requires user sign-off.
2. **Disagreed:** Cite exact `file:line` or rule counter-evidence.
3. **Needs user decision:** Business rule, sign/rounding behavior, user-visible copy, or trade-off. Present short options with a recommendation.

## 5. Bounded Delta Re-Check

- **Hard loop cap:** Maximum **1 fresh review + 1 focused delta re-check** per milestone.
- For the re-check, send a **new** reviewer session containing only the prior `Critical`/`Major` findings, the exact commit/diff delta since round 1, and updated verification output.
- If `Critical` findings or unresolved disagreements remain after round 2, stop and escalate to the human engineer.
