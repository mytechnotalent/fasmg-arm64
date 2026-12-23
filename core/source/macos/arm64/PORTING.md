# Native AArch64 port of fasmg

Status: the ARM64 output pipeline and the macOS platform layer are ported and
tested; the fasmg engine core is next.

## Bootstrap (QEMU, no Rosetta)

The official x86-64 fasmg runs in an amd64 Linux container under
`qemu-x86_64`:

```sh
docker run --rm --platform linux/amd64 \
  -v /Users/kevinthomas/Desktop/fasm_fun:/work \
  -w /work/fasmg/core/tests/arm64 \
  alpine /work/bootstrap/fasmg.x64 system_test.asm system_test
```

QEMU is provided by the Colima VM's binfmt registration (`qemu-x86_64`).
Rosetta is never used.

## Proven

- `core/examples/arm64/00_hello.asm` assembles, is ad-hoc signed with
  `codesign --sign -`, and runs natively on Apple Silicon.
- `core/tests/arm64/system_test.asm` exercises the ported platform layer
  (file I/O, `valloc`, console output, environment access) and exits zero.

## Key constraint: 64-bit widening

macOS/arm64 rejects every mapping below 4 GiB (`VM_MIN_ADDRESS` is
`0x100000000`), even with `MAP_FIXED`. The x86-64 fasmg is a 32-bit engine
(`use32on64`) that relies on code, data, stack, and heap all living below
4 GiB. That model cannot be reproduced on Apple Silicon.

Decision: widen the engine to 64-bit registers and pointers. Pointers and
addresses are 64-bit; genuinely 32-bit values (hashes, lengths, bit fields)
stay in `w` registers.

## AArch64 porting findings

- The executable is PIE and always slides (ASLR), so absolute addresses
  (`movz`/`movk` of a link-time address) are invalid. Use PC-relative `adr`
  for symbols in the same image; it is slide-invariant.
- A non-PIE arm64 executable is killed by the system. Do not clear `MH_PIE`.
- The fasmg AArch64 package dialect differs from GNU as:
  - condition suffixes have no dot: `beq`, `bne`, `bhs`, `blo`, `bhi`;
  - negative address immediates are unsupported: use `sub sp`/`add sp` and
    positive offsets instead of `[sp, #-16]!` / `[sp], #16`;
  - `mov x0, #-1` is unsupported: use `mvn x0, xzr`;
  - some bitmask immediates are rejected (`bic x, x, #0FFF`): load the mask
    into a register first;
  - `adr`/`bl` to a symbol range-check eagerly; source order and section
    placement matter.
- `call_import` in `system.inc` materializes a libc stub with `adr` and calls
  it with `blr`, which keeps calls slide-invariant.

## Layout

- `selfhost.inc` - AArch64 instruction encoder, MachO64 settings, AAPCS64
  `ccall`.
- `system.inc` - ported macOS platform layer (64-bit).
- `malloc.inc` - ported allocator (64-bit).
- `map.inc` - ported string map (64-bit).
- `tables.inc` - native symbol tables with 64-bit value fields.
- `types.inc` - shared 64-bit engine structures.
- `variables.inc` - engine state with 64-bit scalars and pointers.
- `reader.inc` - source/file caches and tokenizer (64-bit).
- `errors.inc` - error registration, formatting, and chaining (64-bit).
- `messages.inc` - assembler message strings.
- `display.inc` - display buffer, decimal conversion (64-bit).
- `console.inc` - error message formatting and symbol name display.
- `float_core.inc` - float representation, exponent and normalization helpers.
- `core/tests/arm64/system_test.asm` - platform and allocator regression test.
- `core/tests/arm64/map_test.asm` - string map regression test.
- Still to port: the engine (`core/source/*.inc`) and the `fasmg.asm` entry.
