# Proposal

## Why

Compiled HashLink/C can deliver the address of a boxed argument to a callback that expects a Bool when the callback comes from an array in an unspecialized generic function. This can change the value received by the callback.

## What Changes

- Preserve Bool callback arguments through unspecialized generic array dispatch on HashLink.
- Run the same regression on HL/JIT and compiled HL/C.

## Capabilities

### New Capabilities

- `hl-generic-callback-dispatch` covers argument delivery to typed callbacks held in arrays passed to unspecialized generic functions.

### Modified Capabilities

## Impact

The change affects HashLink compiler generation and the target-neutral generics unit suite.
