# hl-generic-callback-dispatch Specification

## Purpose
Preserve callback argument values when HashLink programs dispatch typed callbacks through arrays in unspecialized generic functions.

## Requirements

### Requirement: Generic array dispatch preserves Bool arguments

HashLink SHALL pass Bool arguments unchanged to callbacks read from an array in an unspecialized generic function.

#### Scenario: Dispatch both Bool values

- **WHEN** an unspecialized generic function iterates over an array of Bool callbacks and dispatches true followed by false
- **THEN** the callback receives true followed by false under both HL/JIT and compiled HL/C
