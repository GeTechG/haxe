# Design

## Context

The runner can use a caller-supplied `hl` or install HashLink under its existing `haxe-ci` directory. Source, build, and installed files currently use unversioned directories in that cache.

## Goals

Keep a provisioned runtime, headers, libraries, and CI build helper on one compatible HashLink revision. Allow reruns to reuse a complete installation and recover from an interrupted install.

## Decisions

- Fetch the specific commit with a shallow fetch and check it out detached. HashLink `b7a46cd1b666eec163d35bf2335fabf7c6b24a3a` provided compatible headers and passed the native HL/C suite in HX-26.
- Include the revision in the managed source, build, and installation directory names. This lets existing caches stay in place and prevents the old source or CMake build output from entering the new installation.
- Use CMake's install manifest to check that the recorded headers and libraries are present under the current installation prefix. Require the executable only when the runner will test the JIT.
- Compare the cached haxelib files with the pinned checkout to detect a missing build helper or template.
- Hold a per-revision CMake lock while checking and repairing a cache miss. The wait can outlast one bounded provisioning attempt. The next process checks again under the lock and can reuse the installation completed by the first.
- Start with fresh source and build directories when provisioning or repairing the installation. This clears stale Git locks and CMake cache entries that could block a retry.
- Set up the managed installation's executable and build helper on both fresh and cached runs. Keep the existing handling of a caller-supplied executable.

## Migration

The first managed run creates a cache for the pinned revision. Later runs reuse it. Changing the pin creates a cache for the new revision.
