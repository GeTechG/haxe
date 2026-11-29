## Context

`Sys.command` and `sys.io.Process` on eval already pass the request's working directory to the subprocess launcher in `libs/extc`. Luv 0.5.14 releases the OCaml runtime lock in its native spawn helper, then passes pointers to Ctypes-managed buffers to libuv. The upstream keep-alive assignment can be optimized away and its tuple omits the pointer and redirection arrays.

## Decisions

- Use the existing Luv native spawn helper for the compiler's subprocess launcher. Register all of its buffer owners as an OCaml global root and release the root when the native call finishes. This covers the runtime lock transition and keeps libuv's existing process and exit handling.
- Keep the adapter limited to the options the compiler's sys launcher uses. The native helper and types are internal to Luv, so the build dependency must match the supported binding version.
- Verify the child working directory through the normal eval sys APIs, with repeated launches from a changed directory while another thread collects garbage.

## Rollout

Publish the tested compiler through the standard build-key workflow. Verify the downloaded archive's checksum before scheduling the consumer pin updates.
