# fasmg-arm64

**flat assembler g - adaptable assembly engine for arm64**

A native ARM64 (AArch64) port of [fasmg](https://flatassembler.net/), the
macro-driven assembly engine by Tomasz Grysztar. The goal is a Rosetta-free
`fasmg` executable that runs natively on Apple Silicon macOS while still
assembling for other targets through fasmg's instruction-set packages.

## Status

Work in progress. The macOS platform layer and the memory allocator are ported
to 64-bit AArch64 and tested; the assembler engine itself is next.

| Component | State |
| --- | --- |
| ARM64 Mach-O output | working |
| macOS platform layer (`core/source/macos/arm64/system.inc`) | ported, tested |
| Allocator (`core/source/macos/arm64/malloc.inc`) | ported, tested |
| String map (`core/source/macos/arm64/map.inc`) | ported, tested |
| Symbol tables (`core/source/macos/arm64/tables.inc`) | ported (syntax-checked) |
| Engine types (`core/source/macos/arm64/types.inc`) | ported |
| Engine variables (`core/source/macos/arm64/variables.inc`) | ported (syntax-checked) |
| Source reader (`core/source/macos/arm64/reader.inc`) | ported, tested |
| Error handling (`core/source/macos/arm64/errors.inc`) | ported, tested |
| Messages (`core/source/macos/arm64/messages.inc`) | ported |
| Display buffer (`core/source/macos/arm64/display.inc`) | ported, tested |
| Error and symbol display (`core/source/macos/arm64/console.inc`) | ported, tested |
| Floating-point core (`core/source/macos/arm64/float_core.inc`) | ported, tested |
| Darwin runtime wrappers (`core/source/macos/arm64/runtime.s`) | native, tested, no macros |
| String/memory primitives (`core/source/macos/arm64/string.s`) | native, tested, no macros |
| Memory allocator (`core/source/macos/arm64/memory.s`) | native, tested, no macros |
| String map (`core/source/macos/arm64/map.s`) | native, tested, no macros |
| Source tokenizer (`core/source/macos/arm64/reader.s`) | native, tested, no macros |
| Source/file caches (`core/source/macos/arm64/reader.s`) | native, tested, no macros |
| Symbol table (`core/source/macos/arm64/symbol.s`) | native, tested, no macros |
| Expression evaluator (`core/source/macos/arm64/expression.s`) | native, tested, resolves symbols |
| Macro expansion (`core/source/macos/arm64/macro_expand.s`) | native, tested, no macros |
| Assembler engine (`core/source/macos/arm64/engine.s`) | native, tested, no macros, parameterized macros |
| fasmg engine core (`core/source/*.inc`) | not yet ported |
| `fasmg.asm` entry point | not yet ported |

## Why 64-bit?

macOS/arm64 refuses any mapping below 4 GiB (`VM_MIN_ADDRESS` is
`0x100000000`). The x86-64 fasmg is a 32-bit engine (`use32on64`) that assumes
code, data, stack, and heap all live below 4 GiB, so the ARM64 port widens the
engine to 64-bit pointers and registers instead.

## Bootstrap (QEMU, no Rosetta)

The official x86-64 fasmg is used once as the bootstrap assembler, running in
an amd64 Linux container under `qemu-x86_64` (Colima binfmt). Once the port is
complete, the ARM64 fasmg will self-host.

1. Put the Linux x86-64 fasmg from the official package at
   `bootstrap/fasmg.x64` (ignored by git).
2. Assemble, sign, and run the platform test:

```sh
docker run --rm --platform linux/amd64 \
  -v "$PWD:/work" -w /work/core/tests/arm64 \
  alpine /work/bootstrap/fasmg.x64 system_test.asm system_test

chmod +x core/tests/arm64/system_test
codesign --force --sign - core/tests/arm64/system_test
core/tests/arm64/system_test
```

Expected: `hello arm64 system layer` and the `HOME` value, exit status 0.

The native AArch64 test suite is run with:

```sh
core/tests/arm64/run_tests.sh
```

## Layout

```
core/source/macos/arm64/   ARM64 host port
  selfhost.inc            AArch64 instruction encoder, MachO64 settings, AAPCS64 ccall
  system.inc              macOS platform layer
  malloc.inc              allocator
  map.inc                 string map
  tables.inc              native symbol tables
  types.inc               shared engine types
  variables.inc           engine state variables
  reader.inc              source reader and tokenizer
  errors.inc              error registration and chaining
  messages.inc            assembler messages
  display.inc             display buffer and decimal conversion
  console.inc             error message and symbol name display
  float_core.inc          float representation and normalization helpers
  PORTING.md              decisions and findings
core/tests/arm64/         ARM64 regression tests
core/examples/arm64/      ARM64 examples
```

## Roadmap

1. Port the remaining engine modules.
2. Port the `fasmg.asm` entry point.
3. Self-host on ARM64 and compare the output with the x86 reference.
4. Drop the bootstrap requirement.

## Credits

- Tomasz Grysztar for fasmg and flat assembler.
- Pawel Piecuch (ppiecuch) for the ARM64 Mach-O formatter work and the
  AArch64 example suite.
- The Apple Silicon bring-up and AArch64 port in this repository.

## License

fasmg is distributed under its original license; see `core/license.txt`.
