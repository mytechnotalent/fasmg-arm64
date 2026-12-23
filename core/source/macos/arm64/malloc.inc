; FILE: malloc.inc
;
; DESCRIPTION:
; AArch64 memory allocator for fasmg. Implements malloc, realloc, and free
; on top of the valloc interface provided by the system layer.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 23, 2026
; UPDATE DATE: December 23, 2026

struct MemoryHeader
  size dq ?                                           ; block size, bit 0 set when in use
  preceding_size dq ?                                 ; size of the preceding block
ends

struct FreeMemory
  header MemoryHeader                                 ; block header
  right dq ?                                          ; next free block
  left dq ?                                           ; previous free block
ends

; @brief   Allocates a memory block.
;
; @details Rounds the request up to a 16-byte boundary, searches the free
;          list for a fitting block and splits it when the remainder is large
;          enough. Otherwise a new block is obtained from valloc.
;
; @param   x0  requested minimum size
; @retval  x0  allocated block
; @retval  x1  allocated size
malloc:
malloc_fixed:
malloc_growable:
.malloc_Prologue:
  sub   sp, sp, #64                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  stp   x21, x22, [sp, #32]                           ; save callee-saved registers
  stp   x23, x24, [sp, #48]                           ; save callee-saved registers
  mov   x19, x0                                       ; keep the requested size
.malloc_Round:
  add   x19, x19, #15                                 ; round up to a 16-byte boundary
  lsr   x19, x19, #4                                  ; drop the low bits
  lsl   x19, x19, #4                                  ; restore the alignment
  add   x19, x19, #16                                 ; add the block header
  cmp   x19, #32                                      ; check the minimum block size
  bhs   .malloc_Size_Ok                               ; branch if large enough
  mov   x19, #32                                      ; enforce the minimum block size
.malloc_Size_Ok:
  adr   x0, malloc_freelist                           ; free list address
  ldr   x20, [x0]                                     ; load the first free block
  cbz   x20, .malloc_New                              ; branch if the list is empty
.malloc_Find_Fit:
  ldr   x21, [x20, MemoryHeader.size]                 ; load the block size
  cmp   x19, x21                                      ; check whether it fits
  bls   .malloc_Use_Block                             ; branch if it fits
  ldr   x20, [x20, FreeMemory.left]                   ; move to the next free block
  adr   x0, malloc_freelist                           ; free list address
  ldr   x0, [x0]                                      ; load the first free block
  cmp   x20, x0                                       ; check for a full cycle
  bne   .malloc_Find_Fit                              ; branch if not back at the start
.malloc_New:
  mov   x0, x19                                       ; requested size
  add   x0, x0, #16                                   ; include the block header
  bl    valloc                                        ; obtain raw memory
  cbz   x1, .malloc_Out_Of_Memory                     ; branch if allocation failed
  mov   x20, x0                                       ; keep the new block
  mov   x22, x1                                       ; keep the obtained size
  str   xzr, [x20, MemoryHeader.preceding_size]       ; no preceding block
  sub   x22, x22, x19                                 ; size left after the request
  cmp   x22, #48                                      ; room for a free block and header?
  blo   .malloc_No_Space_For_Free_Block               ; branch if not
  str   x19, [x20, MemoryHeader.size]                 ; set the requested block size
  add   x0, x20, x19                                  ; remainder block address
  str   x19, [x0, MemoryHeader.preceding_size]        ; link the remainder header
  sub   x21, x22, #16                                 ; remainder data size
  add   x21, x21, #15                                 ; round up to a 16-byte boundary
  lsr   x21, x21, #4                                  ; drop the low bits
  lsl   x21, x21, #4                                  ; restore the alignment
  str   x21, [x0, MemoryHeader.size]                  ; set the remainder size
  adr   x1, malloc_freelist                           ; free list address
  ldr   x1, [x1]                                      ; load the first free block
  cbz   x1, .malloc_Freelist_Empty                    ; branch if the list is empty
  str   x1, [x0, FreeMemory.left]                     ; link the previous block
  ldr   x2, [x1, FreeMemory.right]                    ; load the next block
  str   x0, [x1, FreeMemory.right]                    ; link the new block
  str   x2, [x0, FreeMemory.right]                    ; link the next block
  str   x0, [x2, FreeMemory.left]                     ; link back to the new block
  b     .malloc_Free_Block_Ready                      ; link the free block
.malloc_Freelist_Empty:
  str   x0, [x0, FreeMemory.left]                     ; single free block
  str   x0, [x0, FreeMemory.right]                    ; single free block
.malloc_Free_Block_Ready:
  adr   x1, malloc_freelist                           ; free list address
  str   x0, [x1]                                      ; make it the first free block
  ldr   x21, [x0, MemoryHeader.size]                  ; load the remainder size
  b     .malloc_Append_Limiter                        ; append the limiter
.malloc_No_Space_For_Free_Block:
  sub   x22, x22, #16                                 ; remove the header
  add   x22, x19, x22                                 ; total block size
  str   x22, [x20, MemoryHeader.size]                 ; set the whole block size
  mov   x0, x20                                       ; block address
  mov   x21, x22                                      ; block size
.malloc_Append_Limiter:
  add   x1, x0, x21                                   ; limiter address
  str   x21, [x1, MemoryHeader.preceding_size]        ; set the preceding size
  mov   x2, #16                                       ; limiter header size
  add   x2, x2, #1                                    ; mark the limiter as in use
  str   x2, [x1, MemoryHeader.size]                   ; cannot be freed
  b     .malloc_Finish                                ; finish the block
.malloc_Use_Block:
  ldr   x21, [x20, MemoryHeader.size]                 ; load the block size
  sub   x21, x21, x19                                 ; size left after the request
  cmp   x21, #32                                      ; room for a free block?
  blo   .malloc_Use_Whole_Block                       ; branch if not
  str   x19, [x20, MemoryHeader.size]                 ; set the requested block size
  add   x0, x20, x19                                  ; remainder block address
  str   x19, [x0, MemoryHeader.preceding_size]        ; link the remainder header
  adr   x1, malloc_freelist                           ; free list address
  str   x0, [x1]                                      ; make it the first free block
  str   x21, [x0, MemoryHeader.size]                  ; set the remainder size
  add   x1, x0, x21                                   ; following block address
  str   x21, [x1, MemoryHeader.preceding_size]        ; set the preceding size
  ldr   x1, [x20, FreeMemory.right]                   ; load the next free block
  cmp   x1, x20                                       ; is it the only free block?
  beq   .malloc_Update_Free_Singleton                 ; branch if it is
  str   x1, [x0, FreeMemory.right]                    ; link the next block
  str   x0, [x1, FreeMemory.left]                     ; link back to the remainder
  ldr   x1, [x20, FreeMemory.left]                    ; load the previous free block
  str   x1, [x0, FreeMemory.left]                     ; link the previous block
  str   x0, [x1, FreeMemory.right]                    ; link the remainder
  b     .malloc_Finish                                ; finish the block
.malloc_Update_Free_Singleton:
  str   x0, [x0, FreeMemory.left]                     ; single free block
  str   x0, [x0, FreeMemory.right]                    ; single free block
  b     .malloc_Finish                                ; finish the block
.malloc_Use_Whole_Block:
  ldr   x0, [x20, FreeMemory.right]                   ; load the next free block
  cmp   x0, x20                                       ; is it the only free block?
  beq   .malloc_Depleted_Freelist                     ; branch if it is
  ldr   x1, [x20, FreeMemory.left]                    ; load the previous free block
  str   x0, [x1, FreeMemory.right]                    ; unlink the block
  str   x1, [x0, FreeMemory.left]                     ; unlink the block
  adr   x1, malloc_freelist                           ; free list address
  str   x0, [x1]                                      ; update the first free block
  b     .malloc_Finish                                ; finish the block
.malloc_Depleted_Freelist:
  adr   x0, malloc_freelist                           ; free list address
  str   xzr, [x0]                                     ; clear the free list
.malloc_Finish:
  ldr   x1, [x20, MemoryHeader.size]                  ; load the block size
  add   x2, x1, #1                                    ; mark the block as in use
  str   x2, [x20, MemoryHeader.size]                  ; store the marked size
  add   x0, x20, #16                                  ; return the data address
  sub   x1, x1, #16                                   ; return the data size
.malloc_Epilogue:
  ldp   x23, x24, [sp, #48]                           ; restore callee-saved registers
  ldp   x21, x22, [sp, #32]                           ; restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #64                                   ; release the stack frame
  ret                                                 ; return to caller
.malloc_Out_Of_Memory:
  b     out_of_memory                                 ; report a fatal allocation error

; @brief   Releases a memory block.
;
; @details Validates the block header, coalesces it with adjacent free
;          blocks and returns it to the free list.
;
; @param   x0  memory block
; @retval  x0  zero on success, one on error
mfree:
.mfree_Prologue:
  sub   sp, sp, #64                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  stp   x21, x22, [sp, #32]                           ; save callee-saved registers
  stp   x23, x24, [sp, #48]                           ; save callee-saved registers
  mov   x19, x0                                       ; keep the block address
.mfree_Validate:
  cbz   x19, .mfree_Error                             ; branch if the block is null
  mvn   x1, xzr                                       ; invalid sentinel
  cmp   x19, x1                                       ; check the sentinel
  beq   .mfree_Error                                  ; branch if invalid
  sub   x19, x19, #16                                 ; block header address
  ldr   x20, [x19, MemoryHeader.size]                 ; load the block size
  tst   x20, #1                                       ; check the in-use bit
  beq   .mfree_Error                                  ; branch if the block is free
  mov   x1, #1                                        ; low-bit mask
  bic   x20, x20, x1                                  ; clear the in-use bit
  cmp   x20, #32                                      ; check the minimum size
  blo   .mfree_Error                                  ; branch if too small
  add   x1, x19, x20                                  ; following block address
  ldr   x2, [x1, MemoryHeader.preceding_size]         ; load its preceding size
  cmp   x2, x20                                       ; check the block size
  bne   .mfree_Error                                  ; branch on a corrupt header
  str   x20, [x19, MemoryHeader.size]                 ; store the clean size
  mov   x21, x19                                      ; preceding block address
  ldr   x2, [x19, MemoryHeader.preceding_size]        ; load the preceding size
  sub   x21, x21, x2                                  ; compute the preceding block
  cmp   x21, x19                                      ; is there a preceding block?
  beq   .mfree_No_Preceding_Block                     ; branch if not
  ldr   x2, [x21, MemoryHeader.size]                  ; load its size
  tst   x2, #1                                        ; check the in-use bit
  beq   .mfree_Coalesce_With_Preceding                ; branch if free
.mfree_No_Preceding_Block:
  add   x2, x19, x20                                  ; following block address
  ldr   x2, [x2, MemoryHeader.size]                   ; load its size
  tst   x2, #1                                        ; check the in-use bit
  beq   .mfree_Coalesce_With_Following                ; branch if free
  adr   x1, malloc_freelist                           ; free list address
  ldr   x20, [x1]                                     ; load the first free block
  cbz   x20, .mfree_Init_Freelist                     ; branch if the list is empty
  ldr   x21, [x20, FreeMemory.right]                  ; load the next free block
  str   x20, [x19, FreeMemory.left]                   ; link the previous block
  str   x19, [x21, FreeMemory.left]                   ; link back to the block
  str   x21, [x19, FreeMemory.right]                  ; link the next block
  str   x19, [x20, FreeMemory.right]                  ; link the block
.mfree_Ok:
  adr   x1, malloc_freelist                           ; free list address
  str   x19, [x1]                                     ; make it the first free block
  mov   x0, #0                                        ; report success
  b     .mfree_Epilogue                               ; return to the caller
.mfree_Init_Freelist:
  str   x19, [x19, FreeMemory.left]                   ; single free block
  str   x19, [x19, FreeMemory.right]                  ; single free block
  b     .mfree_Ok                                     ; return the block to the list
.mfree_Error:
  mov   x0, #1                                        ; report an error
  b     .mfree_Epilogue                               ; return to the caller
.mfree_Coalesce_With_Preceding:
  ldr   x2, [x21, MemoryHeader.size]                  ; load the preceding size
  add   x20, x20, x2                                  ; combined size
  add   x3, x21, x20                                  ; following block address
  ldr   x3, [x3, MemoryHeader.size]                   ; load its size
  tst   x3, #1                                        ; check the in-use bit
  beq   .mfree_Coalesce_On_Both_Ends                  ; branch if free
  str   x20, [x21, MemoryHeader.size]                 ; store the combined size
  add   x3, x21, x20                                  ; following block address
  str   x20, [x3, MemoryHeader.preceding_size]        ; store the preceding size
  mov   x0, #0                                        ; report success
  b     .mfree_Epilogue                               ; return to the caller
.mfree_Coalesce_On_Both_Ends:
  add   x19, x21, x20                                 ; following block address
  ldr   x2, [x19, MemoryHeader.size]                  ; load the following size
  add   x20, x20, x2                                  ; combined size
  str   x20, [x21, MemoryHeader.size]                 ; store the combined size
  add   x3, x21, x20                                  ; following block address
  str   x20, [x3, MemoryHeader.preceding_size]        ; store the preceding size
  adr   x1, malloc_freelist                           ; free list address
  str   x21, [x1]                                     ; make it the first free block
  ldr   x2, [x19, FreeMemory.left]                    ; load the following left link
  ldr   x3, [x19, FreeMemory.right]                   ; load the following right link
  str   x2, [x3, FreeMemory.left]                     ; unlink the following block
  str   x3, [x2, FreeMemory.right]                    ; unlink the following block
  mov   x0, #0                                        ; report success
  b     .mfree_Epilogue                               ; return to the caller
.mfree_Coalesce_With_Following:
  add   x21, x19, x20                                 ; following block address
  ldr   x2, [x21, MemoryHeader.size]                  ; load the following size
  add   x20, x20, x2                                  ; combined size
  str   x20, [x19, MemoryHeader.size]                 ; store the combined size
  add   x2, x19, x20                                  ; following block address
  str   x20, [x2, MemoryHeader.preceding_size]        ; store the preceding size
  ldr   x2, [x21, FreeMemory.left]                    ; load the following left link
  ldr   x3, [x21, FreeMemory.right]                   ; load the following right link
  str   x19, [x2, FreeMemory.right]                   ; relink to the block
  str   x19, [x3, FreeMemory.left]                    ; relink to the block
  ldr   x2, [x21, FreeMemory.left]                    ; load the following left link
  ldr   x3, [x21, FreeMemory.right]                   ; load the following right link
  str   x2, [x19, FreeMemory.left]                    ; link the block
  str   x3, [x19, FreeMemory.right]                   ; link the block
  b     .mfree_Ok                                     ; return the block to the list
.mfree_Epilogue:
  ldp   x23, x24, [sp, #48]                           ; restore callee-saved registers
  ldp   x21, x22, [sp, #32]                           ; restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #64                                   ; release the stack frame
  ret                                                 ; return to caller

; @brief   Resizes a memory block.
;
; @details Grows the block in place when the following block is free,
;          otherwise allocates a new block and copies the contents.
;
; @param   x0  existing block
; @param   x1  requested minimum size
; @retval  x0  resized block
; @retval  x1  allocated size
realloc:
.realloc_Prologue:
  sub   sp, sp, #64                                   ; reserve the stack frame
  stp   x29, x30, [sp]                                ; save frame pointer and link register
  mov   x29, sp                                       ; set frame pointer
  stp   x19, x20, [sp, #16]                           ; save callee-saved registers
  stp   x21, x22, [sp, #32]                           ; save callee-saved registers
  stp   x23, x24, [sp, #48]                           ; save callee-saved registers
  mov   x19, x0                                       ; keep the block address
  mov   x20, x1                                       ; keep the requested size
.realloc_Round:
  add   x20, x20, #15                                 ; round up to a 16-byte boundary
  lsr   x20, x20, #4                                  ; drop the low bits
  lsl   x20, x20, #4                                  ; restore the alignment
  add   x20, x20, #16                                 ; add the block header
  cmp   x20, #32                                      ; check the minimum block size
  bhs   .realloc_Size_Ok                              ; branch if large enough
  mov   x20, #32                                      ; enforce the minimum block size
.realloc_Size_Ok:
  sub   x19, x19, #16                                 ; block header address
  ldr   x21, [x19, MemoryHeader.size]                 ; load the block size
  mov   x2, #1                                        ; low-bit mask
  bic   x21, x21, x2                                  ; clear the in-use bit
  cmp   x20, x21                                      ; check whether it fits
  bls   .realloc_Retain                               ; branch if it fits
  add   x2, x19, x21                                  ; following block address
  ldr   x2, [x2, MemoryHeader.size]                   ; load the following size
  tst   x2, #1                                        ; check the in-use bit
  bne   .realloc_And_Copy                             ; branch if in use
  add   x21, x21, x2                                  ; combined size
  cmp   x20, x21                                      ; check whether it fits now
  bhi   .realloc_And_Copy                             ; branch if still too small
  sub   x21, x21, x20                                 ; size left after the request
  cmp   x21, #32                                      ; room for a free block?
  blo   .realloc_Append_Whole_Block                   ; branch if not
  mov   x22, x20                                      ; keep the new block size
  add   x23, x19, x20                                 ; remainder block address
  ldr   x2, [x19, MemoryHeader.size]                  ; load the old size
  mov   x3, #1                                        ; low-bit mask
  bic   x2, x2, x3                                    ; clear the in-use bit
  add   x24, x19, x2                                  ; old following block address
  ldr   x2, [x24, FreeMemory.left]                    ; load its left link
  ldr   x3, [x24, FreeMemory.right]                   ; load its right link
  str   x23, [x3, FreeMemory.left]                    ; relink to the remainder
  str   x23, [x2, FreeMemory.right]                   ; relink to the remainder
  ldr   x2, [x24, FreeMemory.left]                    ; load its left link
  ldr   x3, [x24, FreeMemory.right]                   ; load its right link
  str   x2, [x23, FreeMemory.left]                    ; link the remainder
  str   x3, [x23, FreeMemory.right]                   ; link the remainder
  adr   x2, malloc_freelist                           ; free list address
  str   x23, [x2]                                     ; make it the first free block
  str   x21, [x23, MemoryHeader.size]                 ; set the remainder size
  add   x2, x23, x21                                  ; following block address
  str   x21, [x2, MemoryHeader.preceding_size]        ; set the preceding size
  str   x22, [x23, MemoryHeader.preceding_size]       ; set the block preceding size
  str   x20, [x19, MemoryHeader.size]                 ; set the block size
  mov x20, x22                                        ; keep the new block size
  b     .realloc_Finish                               ; finish the resize
.realloc_Append_Whole_Block:
  add   x21, x21, x20                                 ; combined size
  str   x21, [x19, MemoryHeader.size]                 ; set the combined size
  add   x2, x19, x21                                  ; following block address
  str   x21, [x2, MemoryHeader.preceding_size]        ; store the preceding size
  ldr   x2, [x19, MemoryHeader.size]                  ; load the old size
  mov   x3, #1                                        ; low-bit mask
  bic   x2, x2, x3                                    ; clear the in-use bit
  add   x2, x2, x19                                   ; following block address
  ldr   x3, [x2, FreeMemory.left]                     ; load its left link
  cmp   x3, x2                                        ; is it the only free block?
  beq   .realloc_Depleted_Freelist                    ; branch if it is
  ldr   x2, [x2, FreeMemory.right]                    ; load its right link
  str   x2, [x3, FreeMemory.right]                    ; unlink the block
  str   x3, [x2, FreeMemory.left]                     ; unlink the block
  adr   x2, malloc_freelist                           ; free list address
  str   x3, [x2]                                      ; update the first free block
  b     .realloc_Finish                               ; finish the resize
.realloc_Depleted_Freelist:
  adr   x2, malloc_freelist                           ; free list address
  str   xzr, [x2]                                     ; clear the free list
  b     .realloc_Finish                               ; finish the resize
.realloc_Retain:
  str   x21, [x19, MemoryHeader.size]                 ; clear the in-use bit
  b     .realloc_Finish                               ; finish the resize
.realloc_And_Copy:
  add   x23, x19, #16                                 ; source data address
  mov   x0, x20                                       ; requested size
  bl    malloc_growable                               ; allocate a new block
  sub   sp, sp, #16                                   ; reserve temporary storage
  stp   x0, x1, [sp]                                  ; save the new block
  mov   x24, x0                                       ; destination data address
  mov   x0, x23                                       ; source data address
  ldr   x2, [x19, MemoryHeader.size]                  ; load the old size
  mov   x3, #1                                        ; low-bit mask
  bic   x2, x2, x3                                    ; clear the in-use bit
  sub   x2, x2, #16                                   ; old data size
  lsr   x2, x2, #3                                    ; 8-byte words
.realloc_Copy_Loop:
  cbz   x2, .realloc_Copy_Done                        ; branch when done
  ldr   x3, [x0]                                      ; load a word
  add   x0, x0, #8                                    ; advance the source
  str   x3, [x24]                                     ; store a word
  add   x24, x24, #8                                  ; advance the destination
  sub   x2, x2, #1                                    ; count the word
  b     .realloc_Copy_Loop                            ; copy the next word
.realloc_Copy_Done:
  mov   x0, x23                                       ; old data address
  sub   x0, x0, #16                                   ; old block header
  bl    mfree                                         ; release the old block
  ldp   x0, x1, [sp]                                  ; restore the new block
  add   sp, sp, #16                                   ; release temporary storage
  b     .realloc_Epilogue                             ; return the new block
.realloc_Finish:
  ldr   x1, [x19, MemoryHeader.size]                  ; load the block size
  add   x2, x1, #1                                    ; mark the block as in use
  str   x2, [x19, MemoryHeader.size]                  ; store the marked size
  add   x0, x19, #16                                  ; return the data address
  sub   x1, x1, #16                                   ; return the data size
.realloc_Epilogue:
  ldp   x23, x24, [sp, #48]                           ; restore callee-saved registers
  ldp   x21, x22, [sp, #32]                           ; restore callee-saved registers
  ldp   x19, x20, [sp, #16]                           ; restore callee-saved registers
  ldp   x29, x30, [sp]                                ; restore frame pointer and link register
  add   sp, sp, #64                                   ; release the stack frame
  ret                                                 ; return to caller
