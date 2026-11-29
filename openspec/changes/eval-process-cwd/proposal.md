## Why

The eval compiler can fail to launch an existing program after `Sys.setCwd`. In the reported Linux failure, libuv passes a corrupted directory to `chdir` before the child can execute the program.

## What Changes

- Keep the subprocess launch buffers alive until the native spawn call returns.
- Exercise subprocess launches from a changed working directory under garbage collection pressure.

## Capabilities

### New Capabilities

- `eval-process-cwd` covers the working directory inherited by children started through the eval sys APIs.

### Modified Capabilities

None.

## Impact

The change affects the compiler's native subprocess binding and the eval sys tests.
