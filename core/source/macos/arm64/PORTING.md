# Native AArch64 port of fasmg

Status: the ARM64 output pipeline is proven; the fasmg host core is not yet
ported.

## Bootstrap (QEMU, no Rosetta)

The official x86-64 fasmg runs in an amd64 Linux container under
`qemu-x86_64`:

```sh
docker run --rm --platform linux/amd64 \
  -v /Users/kevinthomas/Desktop/fasm_fun:/work \
  -w /work/fasmg/core/examples/arm64 \
  alpine /work/bootstrap/fasmg.x64 00_hello.asm hello
```

QEMU is provided by the Colima VM's binfmt registration (`qemu-x86_64`).
Rosetta is never used.

## Proven

`core/examples/arm64/00_hello.asm` assembles with the bootstrap fasmg plus the
ARM64 Mach-O support, is ad-hoc signed with `codesign --sign -`, and runs
natively on Apple Silicon.

## Key constraint

macOS/arm64 rejects every mapping below 4 GiB (`VM_MIN_ADDRESS` is
`0x100000000`), even with `MAP_FIXED`. The x86-64 fasmg is a 32-bit engine
(`use32on64`) that relies on code, data, stack, and heap all living below
4 GiB. That model cannot be reproduced on Apple Silicon.

Therefore the port must choose one of:

1. Widen the engine to 64-bit registers and pointers.
2. Emulate 32-bit addressing through a base-register window.

Plain instruction translation is not enough: the address model has to be
decided first.

## Layout

- `selfhost.inc` - AArch64 instruction encoder, MachO64 settings, AAPCS64
  `ccall`.
- Still to port: the engine (`core/source/*.inc`) and the platform layer
  (`system.inc`, `fasmg.asm`).
