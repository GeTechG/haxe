# Design

## Context

OCaml's `Unix.stat` returns file kind and permissions separately. The public field documents platform-dependent permission bits; callers masking permissions retain their results, but callers comparing the entire integer must account for the added type bits.

## Goals / Non-Goals

Preserve stat's existing link following and failure semantics. Do not change other targets or open special files.

## Decisions

Combine the existing permissions with the Linux file type encoding derived from the kind returned by `Unix.stat`. Select the mapping using the C compiler's `__linux__` macro through Extc. This keeps file type reporting independent of `PATH` and available in Linux sandboxes that deny `uname`. Other hosts continue to return the permission bits from `Unix.stat`.

## Risks / Trade-offs

Exact comparisons against the former permission-only integer change on Linux eval; document the additional bits and encourage permission masking. Other targets have platform-dependent mode representations and are not promised this encoding.
