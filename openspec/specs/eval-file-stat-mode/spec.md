# eval-file-stat-mode Specification

## Purpose

Allow Linux eval programs to identify file types from filesystem metadata without starting external processes.

## Requirements

### Requirement: Linux eval reports file type and permissions
On Linux, eval `sys.FileSystem.stat` SHALL include the Linux file type bits and permission bits in `mode`. It SHALL obtain this information without starting an external process.

#### Scenario: Regular file
- **WHEN** a regular file is inspected
- **THEN** `mode & 0xF000` equals `0x8000` and permission bits match the file

#### Scenario: Directory and special files
- **WHEN** a directory, FIFO, socket, character device or block device is inspected
- **THEN** `mode & 0xF000` identifies its POSIX file type

### Requirement: Stat follows symbolic links
On Linux, eval `sys.FileSystem.stat` SHALL report the target of a symbolic link.

#### Scenario: Link to regular file
- **WHEN** a symbolic link to a regular file is inspected
- **THEN** the mode identifies a regular file and contains the target's permissions

### Requirement: Missing paths fail
On Linux, eval `sys.FileSystem.stat` SHALL raise an error for a missing path.

#### Scenario: Missing target
- **WHEN** a missing path or dangling symbolic link is inspected
- **THEN** stat raises an error
