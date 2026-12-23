; FILE: float_core.inc
;
; DESCRIPTION:
; AArch64 floating-point core for fasmg. Defines the extended precision
; representation and the exponent inspection helpers.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 23, 2026
; UPDATE DATE: December 23, 2026

MANTISSA_SEGMENTS = 4                                 ; mantissa segments

struct FloatData
  attributes dd ?                                     ; FLOAT_#
  exponent dd ?                                       ; binary exponent
  mantissa rd MANTISSA_SEGMENTS                       ; mantissa segments
ends

; @brief   Returns the exponent of a normalized value.
;
; @details The value is normalized by shifting the mantissa until its highest
;          bit is at the top of the first segment.
;
; @param   x0  FloatData
; @retval  x0  exponent of the normalized value
; @retval  x1  zero when the value is zero, one otherwise
get_float_exponent:
.get_float_exponent_Prologue:
  mov   x9, x0                                        ; float address
  mov   w10, #0                                       ; segment index
.get_float_exponent_Find:
  add   w10, w10, #1                                  ; next segment
  sub   x11, x10, #1                                  ; segment offset
  add   x12, x9, #FloatData.mantissa                  ; mantissa address
  ldr   w13, [x12, x11, lsl #2]                       ; load the segment
  cbz   w13, .get_float_exponent_Next                 ; branch if it is zero
  clz   w13, w13                                      ; count leading zeros
  mov   w14, #31                                      ; highest bit index
  sub   w14, w14, w13                                 ; bit index
  add   w14, w14, #1                                  ; bit count
  lsl   w15, w10, #5                                  ; segment base
  sub   w14, w14, w15                                 ; exponent adjustment
  ldr   w15, [x9, FloatData.exponent]                 ; load the exponent
  adds  w0, w15, w14                                  ; add the adjustment
  bvs   .get_float_exponent_Minimal                   ; branch on overflow
  mov   x1, #1                                        ; value is not zero
  ret                                                 ; return to caller
.get_float_exponent_Next:
  cmp   w10, #MANTISSA_SEGMENTS                       ; check the segment count
  bne   .get_float_exponent_Find                      ; branch if more segments
.get_float_exponent_Minimal:
  movz  w0, 8000h, lsl 16                             ; smallest exponent
  mov   x1, #0                                        ; value is zero
  ret                                                 ; return to caller

; @brief   Returns the number of leading zero bits in the mantissa.
;
; @param   x0  FloatData
; @retval  x0  leading zero count
; @retval  x1  one when the value is zero, zero otherwise
get_float_unnormalization:
.get_float_unnormalization_Prologue:
  mov   x9, x0                                        ; float address
  mov   w10, #0                                       ; segment index
.get_float_unnormalization_Find:
  add   w10, w10, #1                                  ; next segment
  sub   x11, x10, #1                                  ; segment offset
  add   x12, x9, #FloatData.mantissa                  ; mantissa address
  ldr   w13, [x12, x11, lsl #2]                       ; load the segment
  cbz   w13, .get_float_unnormalization_Next          ; branch if it is zero
  clz   w13, w13                                      ; count leading zeros
  lsl   w10, w10, #5                                  ; segment base
  mov   w14, #32                                      ; bits per segment
  sub   w14, w14, w13                                 ; bit count
  sub   w0, w10, w14                                  ; leading zero count
  mov   x1, #0                                        ; value is not zero
  ret                                                 ; return to caller
.get_float_unnormalization_Next:
  cmp   w10, #MANTISSA_SEGMENTS                       ; check the segment count
  bne   .get_float_unnormalization_Find               ; branch if more segments
  mov   x0, #0                                        ; no leading zeros
  mov   x1, #1                                        ; value is zero
  ret                                                 ; return to caller

FLOAT_INFINITE = 2                                    ; infinite value flag

; @brief   Rounds the mantissa of a float to the nearest representable value.
;
; @details Rounds half to even using the extra mantissa tail bits.
;
; @param   x0  FloatData
; @retval  None
round_float:
.round_float_Prologue:
  adr   x9, mantissa_tail                             ; tail address
  ldr   w10, [x9]                                     ; load the tail
  tst   w10, #80000000h                               ; is the rounding bit set?
  beq   .round_float_Done                             ; branch if not
  mov   w11, #80000000h                               ; rounding bit mask
  bic   w12, w10, w11                                 ; check for lower bits
  cbnz  w12, .round_float_Up                          ; branch if any are set
  add   x12, x0, #FloatData.mantissa                  ; mantissa address
  ldr   w12, [x12, #12]                               ; load the lowest segment
  tst   w12, #1                                       ; is it odd?
  beq   .round_float_Done                             ; branch if it is even
.round_float_Up:
  mov   w13, #MANTISSA_SEGMENTS                       ; segment count
.round_float_Increment:
  sub   x14, x13, #1                                  ; segment offset
  lsl   x14, x14, #2                                  ; byte offset
  add   x15, x0, #FloatData.mantissa                  ; mantissa address
  ldr   w12, [x15, x14]                               ; load the segment
  add   w12, w12, #1                                  ; increment the segment
  str   w12, [x15, x14]                               ; store the segment
  cbnz  w12, .round_float_Done                        ; branch if it did not wrap
  sub   w13, w13, #1                                  ; previous segment
  cbnz  w13, .round_float_Increment                   ; branch if more segments
  mov   w12, #80000000h                               ; top bit
  str   w12, [x0, FloatData.mantissa]                 ; restore the mantissa
  ldr   w12, [x0, FloatData.exponent]                 ; load the exponent
  adds  w12, w12, #1                                  ; increment the exponent
  str   w12, [x0, FloatData.exponent]                 ; store the exponent
  bvs   .round_float_Overflow                         ; branch on overflow
.round_float_Done:
  ret                                                 ; return to caller
.round_float_Overflow:
  ldr   w12, [x0, FloatData.attributes]               ; load the attributes
  orr   w12, w12, #FLOAT_INFINITE                     ; mark it infinite
  str   w12, [x0, FloatData.attributes]               ; store the attributes
  ret                                                 ; return to caller
