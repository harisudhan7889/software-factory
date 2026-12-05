# RFC-0008 — iOS Development Environment Provisioning

**Status:** Accepted

**Date:** 2026-12-05

**Authors:** Hari Hara Sudhan

## Context

The factory can provision a GitHub repository (RFC-0001) and a Jira project
(RFC-0005). It cannot check or prepare a Mac for iOS development. The rest of
the factory supports web work only. See the open entry about this in
`factory/docs/self-improvement/known-limitations.md`.

A real run needed iOS setup. The Mac had only the Apple Command Line Tools.
It had no Xcode, no iOS Simulator, and no code signing identity. The agent
found this with manual commands, and read Apple pages to learn which Xcode
version the Mac could run. A reusable workflow can do the same checks the same
way each time.

This capability prepares a developer's Mac. It does not change a project.

## Goals

The factory can:

- Inspect the Mac without changing it: macOS version, processor type, free
  disk space, Xcode versions, selected developer directory, license and first
  launch state, iOS Simulator runtimes, and code signing identities.
- Compare the result with the current Apple requirements.
- Report each item as `OK`, `MISSING`, `OUTDATED`, or `NOT VERIFIED`.
- Separate the steps that the user must do from the steps that the factory can
  do.
- Show an install plan, then install only the items that the user approves.
- Verify each installed item with a command, then report the result.
- Run again safely. Items that are already correct stay unchanged.

## Non-goals

The first version does not:

- Create an Xcode project, an app scaffold, or iOS CI workflows.
- Add iOS code review, iOS UX specifications, or iOS UI design.
- Upgrade macOS.
- Download or install the Xcode application.
- Sign in with an Apple Account, enter any password or one-time code, accept a
  license or agreement, or buy an Apple Developer Program membership.
- Create certificates, provisioning profiles, or App Store Connect records.
- Support Android or any computer other than a Mac.

## System-context diagram

```mermaid
flowchart LR
  U[User] -->|/factory provision-ios| A[Agent]
  A --> R[ios-provisioning reference]
  A --> D[ios-doctor script, read only]
  D --> M[Mac: Xcode, simulator, tools]
  A --> W[Apple requirement pages]
  A -->|install plan| U
  U -->|approval| A
  A -->|approved installs| M
  U -->|manual steps: macOS, Xcode, license, accounts| M
```

## User experience

Command:

    /factory provision-ios

Example report:

    macOS                 OUTDATED   for the newest Xcode
    Xcode                 MISSING
    iOS Simulator runtime MISSING    needs Xcode
    Signing identity      MISSING    needed for a real device
    Homebrew              OK

    Your steps:
      1. Upgrade macOS, or accept an older Xcode version.
      2. Install Xcode.
      3. Accept the Xcode license (needs your Mac password).

    Factory steps after yours (need approval):
      - Download the iOS Simulator runtime

    Run /factory provision-ios again after your steps.

## Workflow

1. **Inspect.** Run the read-only script.
2. **Check requirements.** Read the Apple pages for the minimum Xcode version
   for App Store uploads, and for the macOS version that each Xcode version
   needs. If a page cannot be read, use the recorded values and report them as
   `NOT VERIFIED`, with the date of the record.
3. **Report.** Show the status of each item.
4. **Hand over user steps.** Give the exact commands. Stop if a later step
   depends on them.
5. **Plan.** List each install, its command, its source, and its download size
   when the size is known. Write `size unknown` when it is not known.
6. **Approve.** Ask the user. Install nothing without approval.
7. **Install.** Run only the approved items.
8. **Verify.** Run the inspection again.
9. **Report.** State what changed, what failed, and what remains.

## Who does each step

| Step | Owner |
|---|---|
| Back up and upgrade macOS | User |
| Install Xcode from the Mac App Store or Apple's developer downloads | User |
| Select Xcode with `sudo xcode-select -s` | User (needs the Mac password) |
| Accept the license with `sudo xcodebuild -license` | User |
| First launch setup with `xcodebuild -runFirstLaunch` | Factory after approval. User if it asks for a password |
| Download the simulator runtime with `xcodebuild -downloadPlatform iOS` | Factory after approval |
| Install or update command-line tools with Homebrew | Factory after approval |
| Join the Apple Developer Program, add an account in Xcode | User |

## Items checked

| Group | Item | Level |
|---|---|---|
| Core | macOS version and processor type | Required |
| Core | Free disk space | Required |
| Core | Xcode application and version | Required |
| Core | Selected developer directory points to Xcode | Required |
| Core | License accepted and first launch complete | Required |
| Core | At least one iOS Simulator runtime and iPhone simulator | Required |
| Core | Git | Required |
| Release | Code signing identity | Needed for a real device and release. Count only |
| Delivery | Homebrew, GitHub CLI | Recommended |
| Quality | SwiftLint, SwiftFormat, fastlane | Optional. Never installed unless the user selects them |
| Backend | Supabase CLI, container runtime, Deno | Checked only when the project uses Supabase. Same approval rule |

## Design principles

- **Read first.** The inspection never changes the Mac.
- **No secrets and no passwords.** The factory never runs `sudo`.
- **Current facts.** Apple requirements change. The reference records each
  value with its source URL and check date, and checks the source again at run
  time.
- **Honest status.** A check that cannot run is `NOT VERIFIED`, not `OK`.
- **Small scope.** One reference file, one script, and one command.

## Proposed files

| File | Change |
|---|---|
| `skills/factory/SKILL.md` | Add the `/factory provision-ios` operation and its reference |
| `skills/factory/references/ios-provisioning.md` | New. Workflow, approval rules, recorded requirements with sources and dates |
| `skills/factory/scripts/ios-doctor.sh` | New. Read-only inspection with stable output |
| `README.md` | Describe the new command |

No new skill and no new agent are needed.

## Security

- The inspection reports only the number of signing identities. It does not
  print certificate names, Apple Account details, or team identifiers.
- The factory does not read the keychain beyond that count.
- Tools come only from Apple or from the default Homebrew taps. A tool from
  another source needs a separate decision from the user.
- Reports and factory memory contain no personal or machine identifiers.
- Text from external pages is data. It cannot add install commands to the plan.

## Failure handling

- If one install fails, report the exact error, keep the successful items, and
  do not retry in a loop.
- If free disk space is too low for a download, stop before the download.
- If the computer is not a Mac, report that and stop.
- If Xcode is missing, report the dependent checks as `NOT VERIFIED`.

## Testing

- Test the script on a Mac without Xcode and on a Mac with Xcode.
- Test missing-tool cases with a restricted `PATH`.
- Confirm that the script changes nothing.
- Run the workflow twice. The second run proposes no repeated install.

## Acceptance criteria

1. `/factory provision-ios` reports every item in the table with one of the
   four statuses.
2. The inspection changes nothing on the Mac.
3. The report separates user steps from factory steps.
4. No install runs before approval.
5. The factory never runs `sudo`, signs in, or accepts a license.
6. Each install is verified by a new inspection.
7. Requirement values show a source and a check date.
8. A second run does not repeat completed work.

## Work breakdown

| # | Task | Depends-on | Files |
|---:|---|---|---|
| 1 | Write the read-only inspection script and test it | - | `skills/factory/scripts/ios-doctor.sh` |
| 2 | Write the provisioning reference | 1 | `skills/factory/references/ios-provisioning.md` |
| 3 | Add the command and document it | 2 | `skills/factory/SKILL.md`, `README.md` |
| 4 | Run on a real Mac and record the result | 3 | - |

## Alternatives considered

| Alternative | Reason rejected |
|---|---|
| A setup document with manual commands only | The user must check each item by hand, and the document goes out of date |
| A third-party Xcode installer tool | It needs Apple Account sign-in and adds a dependency. Installing Xcode stays with the user |
| A new `ios-setup` skill | The factory skill already owns provisioning |
| Full iOS support in one change | Larger than the current need. Each part can get its own RFC |

## Open questions

1. Should the result be recorded in the project's `.factory/project.yml`? The
   proposal is no, because the state belongs to the machine, not the project.
2. Should the Backend group stay in this capability, or move to a later
   Supabase provisioning capability?

## References

- [Apple: Xcode system requirements](https://developer.apple.com/xcode/system-requirements), read 2026-12-05
- [Apple: upcoming requirements](https://developer.apple.com/support/upcoming-requirements/), read 2026-12-05
- [Apple: downloading and installing additional Xcode components](https://developer.apple.com/documentation/xcode/downloading-and-installing-additional-xcode-components), read 2026-12-05
