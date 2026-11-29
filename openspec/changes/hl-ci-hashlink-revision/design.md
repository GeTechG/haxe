# Design

## Context

The runner can use a caller-supplied `hl` or install HashLink under its existing `haxe-ci` directory. Source, build, and installed files currently use unversioned directories in that cache.

## Goals

Keep a provisioned runtime, headers, libraries, and CI build helper on one compatible HashLink revision. Allow reruns to reuse a complete installation and recover from an interrupted install.

## Decisions

- Fetch the specific commit with a shallow fetch and check it out detached. HashLink `b7a46cd1b666eec163d35bf2335fabf7c6b24a3a` provided compatible headers and passed the native HL/C suite in HX-26.
- Include the revision in the managed source, build, and installation directory names. This lets existing caches stay in place and prevents the old source or CMake build output from entering the new installation.
- Record a completed installation after CMake install succeeds. Checking only for the executable could reuse an install interrupted before the headers or libraries were copied.
- Set up the managed installation's executable and build helper on both fresh and cached runs. Keep the existing handling of a caller-supplied executable.

## Migration

The first managed run creates a cache for the pinned revision. Later runs reuse it. Changing the pin creates a cache for the new revision.
