# Backend rules (`backend/`)

Read root `AGENTS.md` and `ARCHITECTURE.md` before changing backend code, queries, or migrations.

## Architecture boundaries

- Keep pure business logic in `Domain/` with zero DB, HTTP, or wall-clock dependencies. Pass `today`/`now` explicitly so every edge case is unit-testable.
- Separate external read-only queries (`Data/External/`) from application ORM entities (`Data/App/`).
- Require authentication by default (fallback authorization policy). Mark public endpoints explicitly.
- Enforce audit logging on every mutation path, including bulk updates or raw SQL.

## Database & migration safety

- Back up the local/target database before applying migrations.
- Verify migration scripts are additive or explicitly approved for destructive changes.
- Enforce idempotency in the schema with unique filtered indexes, not only in application code.
- Check concurrency boundaries (locking, transaction isolation, retry behavior) on financial or inventory writes.

## Verification

- Run filtered unit tests during development (`dotnet test --filter ...`).
- Gate integration/DB-backed tests when a local dev server shares the same database.
- Treat analyzer warnings that mask runtime bugs as build errors.
