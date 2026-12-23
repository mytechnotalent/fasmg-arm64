; FILE: float_core_test.asm
;
; DESCRIPTION:
; AArch64 floating-point core test. Verifies exponent and leading-zero
; inspection for normalized, shifted, and zero mantissas.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 23, 2026
; UPDATE DATE: December 23, 2026

include '../../source/macos/arm64/selfhost.inc'       ; arm64 self-host scaffolding

format MachO64 executable                             ; 64-bit Mach-O executable
include '../../examples/x86/include/format/macho.inc' ; Mach-O format macros

entry start                                           ; entry point symbol

interpreter '/usr/lib/dyld'                           ; dynamic loader path
uses '/usr/lib/libSystem.B.dylib'                     ; system library

import libc.exit,'_exit'

TEXT_FLAGS = S_ATTR_PURE_INSTRUCTIONS+S_ATTR_SOME_INSTRUCTIONS ; code attributes

segment '__TEXT' readable executable notwritable      ; executable segment

section '__text' flags(TEXT_FLAGS) align 16           ; code section

include '../../source/macos/arm64/float_core.inc'     ; floating-point core under test

; @brief   Entry point for the floating-point core test.
;
; @param   None
; @retval  None
start:
.start_Test_Normalized:
  adr   x0, float_one                                 ; normalized mantissa
  bl    get_float_exponent                            ; inspect the exponent
  cbnz  x0, .start_Failed                             ; branch on mismatch
  cmp   x1, #1                                        ; check the zero flag
  bne   .start_Failed                                 ; branch on mismatch
  adr   x0, float_one                                 ; normalized mantissa
  bl    get_float_unnormalization                     ; inspect the leading zeros
  cbnz  x0, .start_Failed                             ; branch on mismatch
  cbnz  x1, .start_Failed                             ; branch on mismatch
.start_Test_Shifted:
  adr   x0, float_two                                 ; shifted mantissa
  bl    get_float_exponent                            ; inspect the exponent
  cbnz  x0, .start_Failed                             ; branch on mismatch
  cmp   x1, #1                                        ; check the zero flag
  bne   .start_Failed                                 ; branch on mismatch
  adr   x0, float_two                                 ; shifted mantissa
  bl    get_float_unnormalization                     ; inspect the leading zeros
  cmp   x0, #32                                       ; check the leading zeros
  bne   .start_Failed                                 ; branch on mismatch
  cbnz  x1, .start_Failed                             ; branch on mismatch
.start_Test_Zero:
  adr   x0, float_zero                                ; zero mantissa
  bl    get_float_exponent                            ; inspect the exponent
  movz  w2, 8000h, lsl 16                             ; smallest exponent
  cmp   w0, w2                                        ; check the exponent
  bne   .start_Failed                                 ; branch on mismatch
  cbnz  x1, .start_Failed                             ; branch on mismatch
  adr   x0, float_zero                                ; zero mantissa
  bl    get_float_unnormalization                     ; inspect the leading zeros
  cmp   x1, #1                                        ; check the zero flag
  bne   .start_Failed                                 ; branch on mismatch
.start_Success:
  mov   x0, #0                                        ; success status
  b     .start_Exit
.start_Failed:
  mov   x0, #1                                        ; failure status
.start_Exit:
  adr   x9, libc.exit                                 ; exit stub address
  blr   x9                                            ; exit the process

segment '__DATA' readable writable notexecutable      ; writable data segment

section '__data' align 8                              ; data section

float_one:                                            ; normalized value
  dd 0                                                ; attributes
  dd 0                                                ; exponent
  dd 80000000h                                        ; mantissa segment 0
  dd 0,0,0                                            ; mantissa segments 1-3
float_two:                                            ; shifted value
  dd 0                                                ; attributes
  dd 32                                               ; exponent
  dd 0                                                ; mantissa segment 0
  dd 80000000h                                        ; mantissa segment 1
  dd 0,0                                              ; mantissa segments 2-3
float_zero:                                           ; zero value
  dd 0                                                ; attributes
  dd 0                                                ; exponent
  dd 0,0,0,0                                          ; mantissa segments
