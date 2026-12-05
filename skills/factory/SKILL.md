---
name: factory
description: Guides agents through managing and evolving the software factory itself. Use for factory-level architecture, provisioning, workflow design, capability planning, and self-improvement when working on factory capabilities, repository provisioning, Jira project provisioning, iOS development environment provisioning, or GitHub PR workflows.
---

# Software Factory

The software factory is the global engineering system that coordinates
product discovery, RFCs, ADRs, Jira planning, implementation, verification,
delivery, and continuous improvement.

## Available operations
- `/factory provision` — inspect and provision the current project's GitHub repository according to the factory GitHub provisioning specification.
- `/factory provision-jira` — inspect and provision the current project's Jira project according to the factory Jira provisioning specification (RFC-0005, ADR-0003).
- `/factory provision-ios` — check that this Mac is ready for iOS development, hand the user the manual steps, and install the rest only after approval (RFC-0008).
- `/factory pr open` — prepare, review, and create a GitHub Pull Request for completed implementation work according to the GitHub Pull Request workflow.
- `/factory pr resolve-conflicts` — diagnose and resolve Git merge conflicts for the current Pull Request or implementation branch.
- `/factory pr fix-build` — diagnose and resolve failed GitHub Actions builds for the current Pull Request.
- `/factory pr review <PR#|branch>` — produce a review report for a single Pull Request, rendered locally first; the single-PR inline invocation then asks once whether to also post it to GitHub as inline review comments (RFC-0007). For several PRs in one request, dispatch the `pr-review-orchestrator` agent instead, which stays read-only.
- `/factory pr address-comments [<PR#>]` — triage the unresolved review comments on a Pull Request with the user, implement the approved fixes, answer the reviewers, and record reviewer-stated standing rules in project memory.

## Scope

This skill governs the factory itself, not a specific product.

Factory-level concerns include:

- Factory architecture
- Factory capabilities
- Global skills and workflows
- Repository provisioning
- GitHub integration
- Jira project provisioning
- CI/CD provisioning
- Factory security and permissions
- Factory self-improvement
- Factory observability and health

Project-specific requirements belong to the project's own RFCs, ADRs,
Jira tickets, and source code.

## When to Use

Use when:
- Inspecting, provisioning, or changing the factory itself (architecture, capabilities, global skills/workflows)
- Running `/factory provision`, `/factory provision-jira`, `/factory provision-ios`, `/factory pr open`, `pr resolve-conflicts`, `pr fix-build`, or `pr address-comments`
- Planning capability improvements or self-improvement evaluations

Do not use when:
- Implementing product requirements, RFCs, ADRs, or Jira tickets (use project skills)
- Writing product code or product-specific infrastructure

## Principles

1. Prefer deterministic workflows over unnecessary agent autonomy.
2. Keep human approval at important decision boundaries.
3. Do not silently make product, legal, compliance, security, or architectural
   decisions.
4. Prefer reusable factory capabilities over project-specific automation.
5. Keep project artifacts separate from factory artifacts.
6. Every factory capability should have a clear purpose, inputs, outputs,
   permissions, and failure behavior.
7. Improve the factory from observed evidence rather than speculation.
8. When a default depends on external-system state that varies by site,
   account, or plan (for example, which Jira project template a site
   supports), verify against real state and fall back through an
   evidence-grounded sequence — never hardcode a single untested guess.

## Factory lifecycle

The intended lifecycle is:

Discovery
→ RFC
→ ADR
→ Jira
→ Implementation
→ Verification
→ Delivery
→ Operation
→ Self-improvement

> Lifecycle stage names map to references/architecture.md: Design covers RFC/ADR, Planning covers Jira; see that file for canonical 8-stage definition.

## Workflow

1. Identify factory operation from ## Available operations.
2. Read the corresponding reference: `references/github-provisioning.md`, `references/jira-provisioning.md`, `references/ios-provisioning.md`, `references/github-pr.md`, `references/conflict-resolution.md`, `references/pipeline-debug.md`, or `references/pr-review.md` — see ## References.
3. Follow the reference's numbered phases and approval boundaries.
4. Verify completion per reference verification steps and propose self-improvement only with evidence.

## Factory capability development

When adding a significant factory capability:

1. Define the problem.
2. Determine whether the capability is global or project-specific.
3. Create a factory RFC when the capability is architecturally significant.
4. Create a factory ADR when an architectural decision is required.
5. Define implementation work.
6. Implement and test the capability.
7. Document how it is used.
8. Evaluate the result and improve the factory when justified.

Do not add a new agent, skill, or script merely because it appears convenient.
Prefer the smallest reusable capability that solves the problem.

## Self-improvement

After significant factory runs, evaluate whether the factory itself should
be improved.

Only propose a factory change when there is meaningful evidence such as:

- repeated failure,
- repeated workaround,
- repeated user correction,
- missing workflow control,
- recurring manual work,
- or a reusable capability discovered during implementation.

Follow the common self-improvement standard in:

`../self-improvement/references/standard.md`

Factory self-improvements require explicit human approval before modifying
factory instructions or workflows.

## Verification

After a factory operation, confirm with evidence:
- [ ] Correct reference workflow was followed (provisioning or PR phases)
- [ ] Human approvals obtained where defined in references
- [ ] Factory artifacts remain separate from project artifacts
- [ ] No product-specific requirement was encoded into global instructions

## Common Rationalizations
| Rationalization | Reality |
|---|---|
| It’s just a small factory tweak, skip RFC | Significant capabilities require RFC/ADR per Factory capability development :63 |
| Provisioning can silently fix repo settings | Follow references/github-provisioning.md approval boundaries and verification steps |
| ADR-0003 is basically accepted already, skip asking | A Proposed ADR is not approved; follow references/jira-provisioning.md and ask before creating a Jira project |

## Red Flags
- Project-specific requirement encoded into global instruction
- New agent/skill/script added merely for convenience without reusable value
- Factory lifecycle changed without referencing references/architecture.md
- Self-improvement proposed without evidence

## References

Read `references/architecture.md` when:

- designing or reviewing factory architecture,
- adding a new factory capability,
- deciding whether something belongs to the factory or a project,
- changing the factory lifecycle,
- or evaluating whether an existing skill/script should be replaced,
  extended, or kept separate.

The architecture reference describes the stable structure and boundaries
of the software factory. Do not treat it as a list of implementation tasks
or a backlog.

Read `references/github-provisioning.md` when the user invokes
`/factory provision`.

The GitHub provisioning reference defines the detailed workflow,
approval boundaries, safety rules, and verification steps.

Read `references/jira-provisioning.md` when the user invokes
`/factory provision-jira`.

The Jira provisioning reference defines the detailed workflow, approval
boundaries, safety rules, and verification steps for creating and
recording a Jira project (RFC-0005, ADR-0003). It reuses the `ticket`
skill's Jira API scripts rather than duplicating Jira API logic.

Read `references/ios-provisioning.md` when the user invokes
`/factory provision-ios`.

The iOS provisioning reference defines the requirement check, the read-only
inspection (`scripts/ios-doctor.sh`), the steps that only the user can do, and
the approval boundary for installs (RFC-0008). The factory never runs `sudo`,
signs in, or accepts a license.

Read `references/github-pr.md` when the user invokes `/factory pr open`.
Read `references/conflict-resolution.md` when the user invokes `/factory pr resolve-conflicts`.
Read `references/pipeline-debug.md` when the user invokes `/factory pr fix-build`.
Read `references/pr-review.md` when the user invokes `/factory pr review`.
Read `references/address-comments.md` when the user invokes `/factory pr address-comments`.

The GitHub PR reference defines the branch, push, Pull Request, CI,
Jira synchronization, approval, idempotency, and self-improvement rules.

The PR review reference defines the review procedure (context
acquisition, then review-and-render), the R1 report template, when to
dispatch the `pr-review-orchestrator` agent for several PRs at once
(RFC-0004), and the single-PR invocation's one-time, opt-in step to post
the report to GitHub as inline review comments instead of a plain issue
comment (RFC-0007). It never commits or merges, and never approves or
requests changes on the Pull Request.

The address-comments reference defines how to work through a Pull
Request's unresolved review comments (RFC-0006): fetch, two-reviewer
investigation, user triage, approved fixes, approved replies, and
standing-rules memory. Every reply, resolve, ticket, and memory write
needs the user's approval first.

## Policies

Use:
- `policies/guardrails.md` for scope, approval, and evidence reporting. Do not silently make product, security, or architectural decisions.
- `policies/security.md` for secrets, permissions, and branch protection.
- `policies/git-safety.md` for branch safety, push safety, and Pull Request base safety.
- `policies/verification.md` for verification evidence and completion gates.
- `policies/observability.md` for factory run and audit records.

## Factory documents

Factory RFCs and ADRs are stored under:

- `/factory/docs/rfc/`
- `/factory/docs/adr/`

Use the global `rfc` and `adr` skills when creating or reviewing these
documents.

Factory self-improvement memory — known limitations and rejected
proposals that didn't result in an immediate change — is stored under
`/factory/docs/self-improvement/`. A project's own, project-scoped
memory lives in that project's `.factory/memory.md`, together with its
standing rules (rules that reviewers state in Pull Request review). See
the `## Memory` sections of `../self-improvement/references/standard.md`
for when each gets read and written.

Do not duplicate the RFC or ADR skill inside the factory skill.
