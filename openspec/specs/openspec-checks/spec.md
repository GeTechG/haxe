# openspec-checks Specification

## Purpose
Keep this fork's OpenSpec on one pinned CLI version with machine-wide global skills, and have CI reject specs, changes and committed skills that drift from it.

## Requirements

### Requirement: The OpenSpec version is pinned
`openspec/cli.pin` SHALL hold one line, the exact version of `@fission-ai/openspec` this repository uses. CI SHALL run OpenSpec at that version and no other.

#### Scenario: CI runs the pinned version
- **WHEN** `openspec/cli.pin` holds `2.4.1` and the `openspec` CI job runs
- **THEN** every `openspec` command of the job is `@fission-ai/openspec@2.4.1`, whatever else is installed on the runner

### Requirement: OpenSpec skills are not committed
The `openspec` CI job SHALL fail when `.claude/skills/` or `.agents/skills/` contains any `openspec`, `openspec-*`, or `.openspec-target` entry.

#### Scenario: Project-local skill committed
- **WHEN** `.claude/skills/` or `.agents/skills/` contains `openspec`, `openspec-*`, or `.openspec-target`
- **THEN** the `openspec` CI job fails and names each committed entry

### Requirement: Specs and active changes validate strictly
CI SHALL run `openspec validate --all --strict` and fail on any finding of it, a warning included.

#### Scenario: Requirement longer than 500 characters
- **WHEN** a main spec holds a requirement whose text is longer than 500 characters
- **THEN** the `openspec` CI job fails

### Requirement: A main spec has a real Purpose
CI SHALL fail when the Purpose of a spec under `openspec/specs/` starts with `TBD - created by archiving change`, the placeholder an archive leaves for a new capability.

#### Scenario: Placeholder Purpose
- **WHEN** a change that adds a capability is archived and its main spec keeps the placeholder Purpose
- **THEN** the `openspec` CI job fails and names the spec

### Requirement: An active change is created by the CLI
Every change under `openspec/changes/` other than `archive/` SHALL hold `.openspec.yaml`, the file `openspec new change` writes. CI SHALL fail when one does not.

#### Scenario: Change written by hand
- **WHEN** `openspec/changes/foo/` holds a `proposal.md` but no `.openspec.yaml`
- **THEN** the `openspec` CI job fails and names `foo`

### Requirement: An archived change leaves no open task but a human one
CI SHALL fail when a `tasks.md` under `openspec/changes/archive/` holds an unticked task (`- [ ]`) that is not marked `[human]`. An unticked `[human]` task is allowed.

#### Scenario: Open agent task in the archive
- **WHEN** an archived change holds `- [ ] 2.1 Run the tests`
- **THEN** the `openspec` CI job fails and names the file

#### Scenario: Open human task in the archive
- **WHEN** an archived change holds `- [ ] 3.1 [human] Try it in the editor` and no other open task
- **THEN** this check passes
