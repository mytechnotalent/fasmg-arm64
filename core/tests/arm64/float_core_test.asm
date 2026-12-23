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
.start_Test_Round_Even:
  adr   x9, mantissa_tail                             ; tail address
  movz  w10, 8000h, lsl 16                            ; half-way tail
  str   w10, [x9]                                     ; store the tail
  adr   x0, round_even                                ; even mantissa
  bl    round_float                                   ; round the mantissa
  adr   x9, round_even                                ; even mantissa
  ldr   w10, [x9, FloatData.mantissa+12]              ; load the lowest segment
  cmp   w10, #2                                       ; check for no change
  bne   .start_Failed                                 ; branch on mismatch
.start_Test_Round_Odd:
  adr   x9, mantissa_tail                             ; tail address
  movz  w10, 8000h, lsl 16                            ; half-way tail
  str   w10, [x9]                                     ; store the tail
  adr   x0, round_odd                                 ; odd mantissa
  bl    round_float                                   ; round the mantissa
  adr   x9, round_odd                                 ; odd mantissa
  ldr   w10, [x9, FloatData.mantissa+12]              ; load the lowest segment
  cmp   w10, #4                                       ; check for rounding up
  bne   .start_Failed                                 ; branch on mismatch
.start_Test_Round_Carry:
  adr   x9, mantissa_tail                             ; tail address
  movz  w10, 0C000h, lsl 16                           ; round-up tail
  str   w10, [x9]                                     ; store the tail
  adr   x0, round_carry                               ; saturated mantissa
  bl    round_float                                   ; round the mantissa
  adr   x9, round_carry                               ; saturated mantissa
  ldr   w10, [x9, FloatData.mantissa]                 ; load the top segment
  movz  w11, 8000h, lsl 16                            ; expected top bit
  cmp   w10, w11                                      ; check the top segment
  bne   .start_Failed                                 ; branch on mismatch
  ldr   w10, [x9, FloatData.exponent]                 ; load the exponent
  cmp   w10, #1                                       ; check the exponent
  bne   .start_Failed                                 ; branch on mismatch
.start_Test_Round_Overflow:
  adr   x9, mantissa_tail                             ; tail address
  movz  w10, 0C000h, lsl 16                           ; round-up tail
  str   w10, [x9]                                     ; store the tail
  adr   x0, round_overflow                            ; overflowing mantissa
  bl    round_float                                   ; round the mantissa
  adr   x9, round_overflow                            ; overflowing mantissa
  ldr   w10, [x9, FloatData.attributes]               ; load the attributes
  cmp   w10, #2                                       ; check the infinite flag
  bne   .start_Failed                                 ; branch on mismatch
.start_Success:
  mov   x0, #0                                        ; success status
  b     .start_Exit                                   ; exit the process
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
mantissa_tail dq ?                                    ; extra mantissa bits
round_even:                                           ; even rounding value
  dd 0                                                ; attributes
  dd 0                                                ; exponent
  dd 0,0,0,2                                          ; mantissa segments
round_odd:                                            ; odd rounding value
  dd 0                                                ; attributes
  dd 0                                                ; exponent
  dd 0,0,0,3                                          ; mantissa segments
round_carry:                                          ; saturated value
  dd 0                                                ; attributes
  dd 0                                                ; exponent
  dd 0FFFFFFFFh,0FFFFFFFFh,0FFFFFFFFh,0FFFFFFFFh      ; mantissa segments
round_overflow:                                       ; overflowing value
  dd 0                                                ; attributes
  dd 7FFFFFFFh                                        ; exponent
  dd 0FFFFFFFFh,0FFFFFFFFh,0FFFFFFFFh,0FFFFFFFFh      ; mantissa segments
