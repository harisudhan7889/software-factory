# [Platform] Platform Design — [Short Title]

> Part of [RFC NNNN — Short Title](../overview.md)

**Language:** Swift | Kotlin | TypeScript  
**Dependencies:** list key dependencies
**Backend platform:** the concrete platform (for example, remote/managed Supabase with one project per environment) and why it fits this project. Add the project exception ADR reference when one exists. Never leave this as a bare "server-side".

## APIs

### Public Types

```text
// Configuration, result types, client interface
```

### Error Model

```text
// Platform-idiomatic error type
```

## Data storage

| Data | Storage | Access Control |
|---|---|---|
| ... | ... | ... |

Every row must name the platform service that implements it (e.g. Supabase Postgres table, Supabase Storage bucket, Edge Function + table) — not just "server-side". Include expiry/retention mechanics and the secret boundary (which keys live server-side only, never in client code) wherever they apply. State the platform choice once in **Backend platform** and keep each row specific.

## Code and pseudo-code

<!-- Add platform-specific implementation code or pseudo-code here. -->

## Degree of constraint

| Aspect | Constraint Level | Rationale |
|---|---|---|
| ... | High/Medium/Low | ... |

## Alternatives considered

| Alternative | Reason Rejected |
|---|---|
| ... | ... |

## File structure

```text
path/to/new/files/
├── ...
```
