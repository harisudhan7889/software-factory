# Create Procedure

**Usage:** `/rfc create <context>`

The `<context>` is free-form text describing the feature, design, or proposal. It can include requirements, spec references, architecture, or any technical detail. Attached files and conversation history are also used as context.

## Step 1: Read the RFC README for instructions

Read `references/README.md` to understand:

- The current directory structure and conventions
- The next available RFC number (from the Index table in `docs/rfc/UPDATES.md` and the existing `docs/rfc/NNNN-*` directories; `0001` if neither exists)
- How files should be organized

Then read the templates:

- `references/overview.md` — structure for the shared overview
- `references/platform.md` — structure for each platform file

Also read `../../../factory/docs/self-improvement/rejected-proposals.md` (the factory's shared record of declined proposals — see `../../self-improvement/references/standard.md`) if it exists. If the requested RFC substantially overlaps a previously rejected one, do **NOT** silently re-propose it: surface the prior rejection and its rationale to the user and confirm they still want to proceed before scaffolding.

## Step 2: Ask clarifying questions

Using the context provided, determine what is missing and ask the user (if needed):

- **Short title** (kebab-case slug): infer from context if obvious, otherwise ask
- **Platforms** (ios, android, web): infer from context if obvious, otherwise default to all three
- **Authors:** ask if not inferable from the conversation
- **Backend platform** (when the RFC stores data server-side or needs server-side logic): factory default per ADR-0002 (remote/managed Supabase per environment) applies unless the context states otherwise — confirm rather than re-ask when the default fits; ask only when the context suggests a custom backend or a non-Supabase managed service (which additionally requires a project exception ADR per ADR-0002 `## Exception conditions`)

Do NOT ask if the context already makes these clear.

## Step 3: Create the RFC directory

Assign the next sequential number (zero-padded to 4 digits) and create:

```bash
mkdir -p docs/rfc/NNNN-short-title
[ -e docs/rfc/UPDATES.md ] || printf '# RFC Index\n\n| RFC | Title | Status | Date |\n|---|---|---|---|\n' > docs/rfc/UPDATES.md
```

`docs/rfc/UPDATES.md` is the RFC index file. If it is a directory, tell the user and ask before you replace it.



## Step 4: Generate overview.md

Follow the structure in `references/overview.md` exactly and create it under `docs/rfc/NNNN-short-title`.

**No factory details in generated files.** RFC files belong to the project. Factory ADRs, policies, and procedures guide your choices, but `overview.md` and the platform files MUST NOT contain factory ADR numbers, factory file paths, or factory policy IDs. State the choice or requirement itself, with its reason in project terms. References to the project's own RFCs and ADRs are allowed.

Fill all sections from the user-provided context:

- **Status:** Always `Proposed`
- **Date:** Today's date
- **Authors:** From step 2
- **Context and scope:** Why this RFC exists
- **Goals:** Actionable deliverables
- **Non-goals:** Explicitly out of scope
- **System-context diagram:** Mermaid diagram of component relationships
- **Design principles:** Key architectural principles guiding the design
- **Platform-specific designs:** Table linking to the platform files
- **Cross-platform security checklist:** Security considerations across all platforms
- **Cross-cutting concerns:** Testing, backwards compatibility, logging
- **Implementation phases:** Sequential phases
- **Work breakdown:** Proposed implementation tickets as a table (`# | Task | Epic | Platform | Phase | Depends-on | Files | Type | Ticket`) — the deterministic source of truth for what gets built. One row per self-contained ticket; the Phase column references the delivering phase; name each task's owning Epic (default to this RFC's Epic). Fill `Depends-on` with the comma-separated row numbers (or ticket keys) a row must merge after (`-` if none) and `Files` with the comma-separated repo-relative source paths the row edits — these make `rfc build` wave scheduling deterministic. Leave `Ticket` as `TBD` until created.
- **Foundation check:** before finalizing the table, verify every framework path in `Files` (`app/`, `pages/`, Activities, ViewControllers, Gradle/Xcode project files, CI workflows, backend projects, etc.) against the repo. If the framework/scaffold those paths assume is not present, row 1 must be the scaffold ticket (framework install, router/shell, CI wiring) and every row that needs it lists row 1 in `Depends-on`. If the scaffold already exists, record the evidence instead of a ticket (e.g. `verified: Next.js 14 in package.json`). Never leave the foundation assumed but unscheduled — an RFC whose feature rows cannot build without unlisted setup work must not be accepted.
- **Alternatives considered:** From context, or leave for team discussion



## Step 5: Generate platform files

For each platform, follow the structure in `references/platform.md` exactly. Fill **Backend platform** with the concrete platform and its reasons in project terms (the factory default, remote/managed Supabase per environment, guides the choice but is not cited; cite the project exception ADR when one exists) and map every Data storage row to its platform service with expiry and secret-boundary notes. Use platform-idiomatic patterns:


| Platform | File         | Language   | Async                   | Error Pattern                         | Storage                    |
| -------- | ------------ | ---------- | ----------------------- | ------------------------------------- | -------------------------- |
| iOS      | `ios.md`     | Swift      | `async throws`          | Public Error enum with explicit cases | Keychain                   |
| Android  | `android.md` | Kotlin     | `suspend` + `Result<T>` | sealed class                          | EncryptedSharedPreferences |
| Web      | `web.md`     | TypeScript | `Promise<T>`            | Error class + code union              | `sessionStorage`           |




## Step 6: Update the RFC index

Append a row to the Index table in `docs/rfc/UPDATES.md`:

```text
| NNNN | [Title](NNNN-short-title/overview.md) | Proposed | YYYY-MM-DD |
```



## Quality Checks

Before completing, verify:

- [ ] `overview.md` has all template sections filled (no placeholder `...` or `<!-- →` comments remaining)
- [ ] The Work breakdown table is populated (one row per ticket, each mapped to an Epic and a phase); no placeholder rows remain
- [ ] Foundation is scheduled or verified: no `Files` entry assumes a framework/scaffold that has neither a breakdown row nor recorded in-repo evidence
- [ ] Platform files match the template structure (APIs, Error Model, Data storage, Code, Degree of constraint, Alternatives, File structure)
- [ ] Every platform file with server-side data or logic declares **Backend platform** (the concrete platform with project-specific reasons, plus the project exception ADR when one exists) and every Data storage row names its platform service with expiry and secret-boundary notes — no bare "server-side"
- [ ] No generated RFC file contains a factory ADR number, factory file path, or factory policy ID
- [ ] Platform file headers link back to `overview.md`
- [ ] The RFC index (`docs/rfc/UPDATES.md`) has the new entry
- [ ] RFC number is sequential and doesn't conflict with existing entries.