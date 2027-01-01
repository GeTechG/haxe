# Proposal

## Why

Linux eval exposes only permission bits in `FileStat.mode`, so callers cannot distinguish regular files from special files without spawning a process.

## What Changes

- Expose Linux file type bits alongside unchanged permission bits in eval's `stat` result.
- Document platform-dependent additional mode bits and test file types, symlinks and errors.

## Capabilities

### New Capabilities

- `eval-file-stat-mode`: File type and permission information returned by eval filesystem stat on Linux.

### Modified Capabilities

None.

## Impact

Eval filesystem implementation, `sys.FileStat` documentation, and system tests. Consumers can mask the type bits on Linux eval; other platforms remain platform-dependent.
