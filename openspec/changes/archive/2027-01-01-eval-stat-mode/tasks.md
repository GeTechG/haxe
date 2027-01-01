# Tasks

## 1. Linux eval stat

- [x] 1.1 Reproduce missing type bits on the base compiler and record a process-count and timing baseline.
- [x] 1.2 Return type and permission bits on Linux eval and document the mode contract; verify regular files, directories, FIFO, links, missing paths and permissions in system tests.
- [x] 1.3 Run affected tests on eval and another target, and compare the same benchmark after the change.

## Workflow follow-up

- Review the branch, archive the change and run the required checks before delivery.

## Benchmark results

On Linux, 1,000 checks of `/etc/passwd` returned regular-file results in both runs. The base compiler (`ac7c98567`) returned mode `0x01A4` and ran `/usr/bin/test -f` 1,000 times. The fixed compiler returned `0x81A4` and started no child commands. The median loop time over three untraced runs was 1.681 s before the fix and 0.000708 s after it.

### Reproducing the benchmark

Save this as /tmp/HX40Benchmark.hx and run the same program with each compiler, passing /etc/passwd to both.

```haxe
class HX40Benchmark {
	static function main() {
		var path = Sys.args()[0];
		var mode = sys.FileSystem.stat(path).mode;
		var regular = 0;
		var start = Sys.time();
		for (_ in 0...1000) {
			var kind = sys.FileSystem.stat(path).mode & 0xF000;
			if (kind == 0x8000 || (kind == 0 && Sys.command("/usr/bin/test", ["-f", path]) == 0))
				regular++;
		}
		Sys.println('mode=0x${StringTools.hex(mode, 4)} regular=$regular seconds=${Sys.time() - start}');
		if (regular != 1000)
			Sys.exit(1);
	}
}
```

Use `timeout 40 /path/to/haxe -cp /tmp --run HX40Benchmark /etc/passwd` with the standard library matching the compiler. Measure elapsed time without tracing. To count commands, prefix the compiler invocation with `strace -f -qq -e trace=execve,execveat -o /tmp/hx40.exec` and count `execve("/usr/bin/test", ...)` entries.
