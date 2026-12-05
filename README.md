# behold

A fast, minimal, dependency-free `cat` implementation written in pure x86-64 Linux assembly (Intel syntax).

`behold` reads files sequentially—or falls back to `stdin` when no arguments are passed—and streams them to `stdout` using raw Linux syscalls (`read`, `write`, `open`, `close`, `exit`) without `libc`.

---

## Features

* **Zero Dependencies:** Uses direct Linux x86-64 syscalls (`_start` entry point; no C runtime or `libc` required).
* **Multi-File Concatenation:** Reads and prints multiple files passed via `argv`, separating outputs cleanly.
* **Standard Input Support:** Automatically reads from `stdin` when invoked with no arguments (supports pipes and interactive input).
* **Partial Write Handling:** Safely retries `write` syscalls if fewer bytes than requested are written.
* **Descriptive `stderr` Error Reporting:** Translates kernel `errno` return values into readable messages prefixed with `behold: <target>: ...` and continues processing remaining files on non-fatal errors.

---

## Prerequisites

* **OS:** Linux (x86-64)
* **Toolchain (choose one):**
  * GNU Binutils (`as` and `ld`)
  * GCC (`gcc`)
  * Clang / LLVM (`clang` + `ld` / `lld`)

---

## Building

You can build `behold` directly with GNU Binutils (`as` + `ld`), `gcc`, or `clang` (using `-nostdlib` since `behold` defines its own `_start` entry point without `libc`):

### Using GNU Binutils (`as` & `ld`)
```bash
as --64 behold.s -o behold.o
ld behold.o -o behold
```

### Using GCC
```bash
gcc -nostdlib -static behold.s -o behold
```

### Using Clang
```bash
clang -nostdlib -static behold.s -o behold
```

*(Optional)* Strip symbols for an even smaller binary:
```bash
strip behold
```

---

## Usage

### Read one or more files
```bash
./behold file1.txt
./behold file1.txt file2.txt file3.txt
```

### Read from standard input (`stdin`)
```bash
echo "Hello, kernel!" | ./behold
./behold < file1.txt
```

---

## Error Handling

When a syscall returns a negative error code, `behold` writes a diagnostic message to `stderr` (`fd 2`), closes any open file descriptor, and continues to the next file (exiting with status `1` if the last/only target failed, or `0` otherwise):

| Kernel Code | `errno` | Output Message |
| :--- | :--- | :--- |
| `-2` | `ENOENT` | `behold: <file>: No such file or directory` |
| `-5` | `EIO` | `behold: <file>: Input/output error` |
| `-13` | `EACCES` | `behold: <file>: Permission denied` |
| `-20` | `ENOTDIR` | `behold: <file>: Not a directory` |
| `-21` | `EISDIR` | `behold: <file>: Is a directory` |
| `-28` | `ENOSPC` | `behold: <file>: No space left on device` |
| `-36` | `ENAMETOOLONG` | `behold: <file>: File name too long` |
| *Other* | — | `behold: <file>: Unknown or undetermined error` |

---

## Technical Details

* **Syntax:** `.intel_syntax noprefix`
* **Buffer Size:** `4096` bytes allocated in `.bss` (`BUFFER_SIZE`)
* **Syscalls Used:**
  * `0` — `sys_read`
  * `1` — `sys_write`
  * `2` — `sys_open`
  * `3` — `sys_close`
  * `60` — `sys_exit`

---
## License

This project is under the kforkernel Use License (KUL) v1.0.
For more details, read [LICENSE.md](LICENSE.md).
