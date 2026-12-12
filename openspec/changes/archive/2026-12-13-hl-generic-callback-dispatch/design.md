# Design

## Context

HashLink stores callbacks in dynamic-backed arrays. On read, the compiler can give the closure the signature expected by an unspecialized generic caller while keeping the original function pointer. A Bool callback expects an unboxed scalar even though the generic caller passes a boxed value.

## Decision

Use the existing checked HashLink cast when a dynamic value becomes a typed function. The runtime keeps compatible closures and uses its existing wrapper to adapt closures with different representations. This gives both execution modes a closure with the required calling convention.

## Verification

Run an unspecialized generic loop that invokes a Bool callback twice and records both values. Compare HL/JIT and compiled HL/C, and run the HashLink unit suite to check other callback uses.
