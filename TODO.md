# TODO: Native AArch64 fasmg Port

Tracking document for remaining work toward 100% completion of the native
Apple Silicon (AArch64) port of fasmg. See README.md for port status and
constraints.

## Instruction Encoder (`core/source/macos/arm64/instruction.s`)

- [ ] Conditional branches: `b.ne`, `b.lt`, `b.gt`, `b.le`, `b.ge`, `b.lo`,
      `b.hi`, `b.ls`, `b.hs`, `b.cs`, `b.cc`, `b.mi`, `b.pl`, `b.vs`,
      `b.vc`, `b.al`, `b.nv` (dispatch exists for `b.cond`, needs tests)
- [ ] `and`/`orr`/`eor` immediate forms (bitmask immediates)
- [ ] Shifts: `lsl`, `lsr`, `asr`, `ror` (register and immediate)
- [ ] `mov` variants: `movz`, `movn`, `movk` with `lsl #0/#16/#32/#48`
- [ ] `adr` (done), `adrp` (done) — verify pc-relative ranges
- [ ] `ldr`/`str` all forms: pre/post-index, register offset, scaled/unscaled
      immediate, load/store pair, load/store exclusive
- [ ] `ldrb`/`strb`, `ldrh`/`strh`, `ldrsw`, `ldrsb`, `ldrsh`
- [ ] `cmp` (done), `cmn`, `tst`, `ands`, `bics`
- [ ] `add`/`sub` with shift/extend, `adds`/`subs`
- [ ] `mul`, `madd`, `msub`, `sdiv`, `udiv`, `smull`, `umull`
- [ ] `cbz`/`cbnz` (done), `tbz`/`tbnz`
- [ ] `b`/`bl` (done), `br`, `blr`, `ret` (done), `eret`, `drps`
- [ ] `svc` (done), `hvc`, `smc`
- [ ] `nop`/`ret`/`isb`/`dsb`/`dmb`/`yield`/`wfe`/`wfi`/`sev` (done)
- [ ] `mrs`/`msr`, `sys`, `at`, `dc`, `ic`, `tlbi`
- [ ] `stp`/`ldp` (load/store pair)
- [ ] `adr` pc-relative (done)
- [ ] `lea`-style and other pseudo-instructions as needed

## Directives and Engine (`core/source/macos/arm64/engine.s`)

- [ ] `while` with condition re-evaluation (basic version done, needs
      full condition support and counter variables)
- [ ] `repeat` with counter variable (`repeat N, i`) and starting value
- [ ] `virtual` blocks (virtual at address ... end virtual)
- [ ] `load`/`store` directives (load data from file, store to file)
- [ ] `display` directive (output messages during assembly)
- [ ] `assert`/`err` directives
- [ ] `org` (done), `align` (done)
- [ ] `section`/`segment` with Mach-O section attributes
- [ ] `format`/`binary` output format selection (fasmg DSL — evaluate
      whether to support or skip; native engine uses Mach-O objects)
- [ ] `include` (done) — path resolution relative to source file
- [ ] `include?` (optional include)
- [ ] `file` directive (include binary file)
- [ ] `external`/`extrn` declarations
- [ ] `public`/`export` declarations
- [ ] `align` (done)
- [ ] Conditional assembly `if`/`else`/`end if` (done)
- [ ] Macros: parameterless (done), parameterized (done), local labels,
      nested macros, macro arguments with default values, `purge`
- [ ] `struc`/`struct` (fasmg DSL — evaluate)
- [ ] `calminstruction` (fasmg DSL — evaluate)
- [ ] `namespace` directive
- [ ] `restore`/`revoke` directives

## Expression Evaluator (`core/source/macos/arm64/expression.s`)

- [ ] Comparison operators (done: `<`, `>`, `=`, `<=`, `>=`, `<>`)
- [ ] Bitwise operators: `and`, `or`, `xor`, `not`, `shl`, `shr`
- [ ] Logical operators: `&`, `|`, `~`
- [ ] Modulo: `mod`
- [ ] String operations: ``, length, concatenation
- [ ] Floating-point literals and operations
- [ ] `$` current address (done)
- [ ] `$$` section base address
- [ ] `sizeof` operator
- [ ] Type conversions and size operators
- [ ] Relocatable expression support (for Mach-O relocations)

## Mach-O Writer (`core/source/macos/arm64/macho.s`)

- [ ] Multiple sections (__text, __data, __bss, __const, etc.)
- [ ] Symbol table with proper symbol names and types
- [ ] Relocations for external symbols and pc-relative references
- [ ] __LINKEDIT segment with chained fixups / exports trie
- [ ] LC_MAIN or LC_UNIXTHREAD for executables (currently only objects)
- [ ] LC_LOAD_DYLIB for libSystem (if using libc)
- [ ] LC_DYLD_INFO_ONLY / chained fixups
- [ ] UUID, build version, source version load commands
- [ ] Archive (.a) output support
- [ ] Dynamic library (.dylib) output support

## Reader and File Handling (`core/source/macos/arm64/reader.s`)

- [ ] `include` path resolution relative to source file (currently absolute)
- [ ] Source file caching and incremental reads (done for files)
- [ ] Environment variable expansion in paths
- [ ] Preprocessor: line continuation, comment handling (done)

## CLI Entry Point (`core/source/macos/arm64/fasmg.s`)

- [ ] Argument parsing: `-i` (include paths), `-o` (output), `-f` (format)
- [ ] Error reporting with file/line numbers
- [ ] Warning levels
- [ ] Exit codes
- [ ] Help/usage message
- [ ] Multiple input files

## Self-Hosting

- [ ] Convert native `.s` sources to fasmg syntax (or keep as GNU as)
- [ ] Assemble the port's own sources with the native engine
- [ ] Verify byte-identical output vs. clang
- [ ] Bootstrap: build fasmg using fasmg

## Testing

- [ ] Add tests for all new instructions (each with expected encoding)
- [ ] Add tests for all new directives
- [ ] Add integration tests (full programs)
- [ ] Add Mach-O writer tests (link and run output)
- [ ] Add fuzzing for the expression evaluator and instruction encoder

## Documentation

- [ ] Update README.md with current capabilities
- [ ] Update PORTING.md with new findings
- [ ] Document all native modules and their APIs
- [ ] Add build instructions for the native fasmg binary

## Estimated Completion

The core engine is functional for non-trivial programs. The largest remaining
items are the Mach-O writer enhancements (relocations, symbols, multiple
sections) and the full instruction set. These are substantial but incremental.
Self-hosting is the final milestone.
