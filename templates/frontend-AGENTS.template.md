# Frontend rules (`frontend/`)

Read root `AGENTS.md` and `DESIGN.md` before modifying UI components or stylesheets.

## Design fidelity

- Reuse existing CSS tokens, spacing scales, and components before inventing new styles.
- Keep component styles in prefixed per-component `.css` files to avoid global cascade leaks.
- Test worst-case rows in mockups and UI checks (long names, multi-currency stacks, negative numbers, narrow viewports).
- Preserve formatting invariants (date notation, currency symbols, accessibility labels for negative values where color is unavailable).

## Verification

- Run linter, type-check, unit tests, and production build before marking UI work complete.
- Never assume a test runner type-checks your fixtures; always invoke `tsc --noEmit` directly.
- Verify interactive flows and visual parity in a real browser only when requested or after building a new screen/layout.
