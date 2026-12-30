# Multi-LLM Engineering Workflow

A reusable, project-agnostic playbook for shipping high-integrity software with multiple LLM coding agents. Extracted from a production .NET 10 + React + SQL Server project (2,300+ commits, 8,000+ automated tests) where financial accuracy, security, and auditability mattered more than raw code volume.

Most AI coding setups fail in the same three ways: bloated instruction files that get ignored, agents reviewing their own assumptions with confirmation bias, and multi-session handoffs that drift away from real Git state. This toolkit fixes all three with lightweight markdown contracts and deterministic scripts.

## How the review loop works

```mermaid
flowchart LR
    A["Task & Plan<br/>(Primary Agent)"] --> B["Deterministic Checks<br/>(pre-review-check.ps1)"]
    B --> C["Lean Review Brief<br/>(diff + scope + gaps)"]
    C --> D["Fresh Reviewer<br/>(Cross-Provider Model)"]
    D --> E["Parent Triage<br/>(Accept / Disagree / Ask User)"]
    E --> F{"Critical or Major<br/>findings fixed?"}
    F -- "Yes (max 1 re-check)" --> G["Focused Delta Re-Check<br/>(New Fresh Session)"]
    G --> H["Done / Escalate if Blocked"]
    F -- "No" --> H
```

Key design choices:
- **Progressive disclosure:** Root `AGENTS.md` stays short and routes agents to directory-scoped rules (`backend/AGENTS.md`, `frontend/AGENTS.md`) and deep docs only when relevant.
- **Cross-provider independence:** Prefer a reviewer from a different model family than the author to break shared blind spots.
- **Zero-anchoring review briefs:** Reviewers receive the exact Git range, approved decisions, and known unverified gaps. No self-justifications, no long "already passed" stories.
- **Hard loop cap:** Maximum 1 fresh review plus 1 focused delta re-check per milestone. Unresolved disagreements escalate to the human engineer instead of burning tokens in endless loops.
- **Git-grounded handoffs:** Session handoffs stay compact (45 to 80 lines) and are verified against live Git state via script before trusting older prose.

## Repository layout

```text
multi-llm-dev-workflow/
├── templates/
│   ├── AGENTS.template.md            # Root rules with progressive disclosure
│   ├── backend-AGENTS.template.md    # Scoped backend, SQL, and safety guardrails
│   └── frontend-AGENTS.template.md   # Scoped UI, token, and test guardrails
├── skills/
│   ├── independent-review/SKILL.md   # Risk-tiered review, triage, and delta loop
│   └── session-handoff/SKILL.md      # Compact Git-grounded session resume/handoff
├── scripts/
│   ├── handoff-status.ps1            # Zero-token handoff vs. live Git drift check
│   └── pre-review-check.ps1          # Change-aware deterministic verification gate
└── docs/
    └── design-principles.md          # Rationale and lessons learned
```

## Quick start

1. Copy `templates/AGENTS.template.md` to your repo root as `AGENTS.md` and replace the `<...>` placeholders.
2. Add `templates/backend-AGENTS.template.md` and/or `templates/frontend-AGENTS.template.md` in their respective folders.
3. Copy `skills/independent-review/` and `skills/session-handoff/` into your agent skills folder (for example `.agents/skills/` or `.claude/skills/`).
4. Copy `scripts/*.ps1` into `scripts/agent/` and customize the command blocks inside `pre-review-check.ps1` for your test runner, linter, and build tool.
5. Run the checks directly from PowerShell:

```powershell
# Inspect active handoff files against live Git state
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/handoff-status.ps1 -Query "auth"

# Run change-aware checks before requesting a review
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/pre-review-check.ps1 -DryRun
powershell -NoProfile -ExecutionPolicy Bypass -File scripts/pre-review-check.ps1
```

## Tested with

Built and used daily across **Claude Code**, **Codex**, **Antigravity**, and **T3 Code**. Templates and scripts are intentionally provider-agnostic so they work with any multi-agent setup.

## Related case study

See [mk-cashflow-case-study](https://github.com/abdulsamet-yilmaz/mk-cashflow-case-study) for the real-world architecture where this workflow was built and pressure-tested.

## License

MIT
