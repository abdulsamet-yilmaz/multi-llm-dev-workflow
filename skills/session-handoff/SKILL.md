---
name: session-handoff
description: Prepare a compact, Git-grounded session handoff or resume work from an existing handoff file without relying on stale prose.
user-invocable: true
---

# Session Handoff & Resume Workflow

Use this skill when switching sessions, handing off across model providers, or resuming an in-progress branch.

## Mode A: Prepare or Update a Handoff

1. Run `powershell -NoProfile -ExecutionPolicy Bypass -File scripts/agent/handoff-status.ps1 -Query "<topic>"` to ground yourself in live Git state.
2. Target `docs/plans/<feature-slug>-handoff.md` (update the existing active file instead of creating competing copies).
3. Keep it compact (45 to 80 lines, hard cap ~100 lines):
   - Overwrite live state in place. Never append endless multi-session diaries.
   - Cite commit SHAs, branch names, file paths, and compact check output.
   - Never include credentials, live customer data, or unredacted query output.
4. Use this header structure so `handoff-status.ps1` parses it deterministically:

```markdown
# <Feature> Handoff

- **Status:** `Active`
- **Branch:** `<branch-name>`
- **HEAD:** `<short-sha>`
- **Updated:** `YYYY-MM-DD`

## Objective
1 to 2 sentences describing the current goal and scope.

## Approved Decisions
- Fact-only bullets of user-approved decisions.

## Completed Work
- `<sha>`: short summary
- Key files: `path/to/file`

## Verification Status
- Compact output from `pre-review-check.ps1` (note passed, failed, and skipped checks).

## Outstanding Risks & Blockers
- Open review findings, skipped DB tests, pending migrations.

## Next Task
- Exact starting step and recommended model/effort tier.

## Continuation Prompt
> Resume `<feature>` from `docs/plans/<feature>-handoff.md`. Verify Git state against the handoff first, then start with <exact next task>.
```

## Mode B: Resume in a Fresh Session

1. Run `scripts/agent/handoff-status.ps1 -Query "<topic>"` first.
2. Read the whole file if compact (`<= 120` lines). For legacy long docs, read only the header and latest status section first.
3. Reconcile discrepancies (`BRANCH_MISMATCH`, `COMMITS_SINCE_HANDOFF`, `HEAD_MISMATCH`, dirty working tree) by inspecting `git log` and real code before trusting older prose.
4. Summarize the verified state in 5 to 8 lines and confirm before making non-trivial edits.
