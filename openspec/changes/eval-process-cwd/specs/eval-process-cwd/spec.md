# Eval child process working directory

## Purpose

Define which working directory children of an eval program inherit when it uses the sys process APIs.

## ADDED Requirements

### Requirement: Child processes inherit the eval program's working directory
A process started by `sys.io.Process` or `Sys.command` on eval SHALL start in the directory returned by `Sys.getCwd()` at the time it is launched.

#### Scenario: Spawn after changing the working directory
- **WHEN** eval code calls `Sys.setCwd` to select an accessible directory and starts an executable child with `sys.io.Process`
- **THEN** the child starts in that directory even while the garbage collector runs

#### Scenario: Shell command after changing the working directory
- **WHEN** eval code changes to an accessible directory and uses `Sys.command` to run a shell command
- **THEN** the shell starts in the selected directory
