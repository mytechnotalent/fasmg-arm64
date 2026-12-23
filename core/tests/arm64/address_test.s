/**
 * FILE: address_test.s
 *
 * DESCRIPTION:
 * AArch64 current address test. Verifies that the $ symbol follows the
 * origin directive.
 *
 * AUTHOR: Kevin Thomas
 * CREATION DATE: December 23, 2026
 * UPDATE DATE: December 23, 2026
 */

.arch armv8-a                                         // target ARMv8-A

.equ OUTPUT_SIZE, 0x1000                              // output buffer size
.equ EXPECTED_ADDRESS, 0x40                           // expected address

/**
 * Initialize the .text section.
 * The .text section contains executable code.
 */
.section __TEXT,__text,regular,pure_instructions      // code section
.p2align 2                                            // align to 4-byte boundary

/**
 * @brief   Entry point.
 *
 * @param   None
 * @retval  None
 */
.global _Address_Test_Start                           // export the entry point
_Address_Test_Start:
.Address_Test_Start_Initialize:
  mov   x0, #OUTPUT_SIZE                              // output buffer size
  bl    _Engine_Initialize                            // initialize the engine
.Address_Test_Start_Origin:
  adrp  x0, line_origin@PAGE                          // source page
  add   x0, x0, line_origin@PAGEOFF                   // source address
  bl    _Engine_Assemble_String                       // assemble the origin line
  cbnz  x0, .Address_Test_Start_Failed                // branch on error
.Address_Test_Start_Evaluate:
  adrp  x0, text_dollar@PAGE                          // text page
  add   x0, x0, text_dollar@PAGEOFF                   // text address
  mov   x1, #1                                        // text length
  bl    _Expression_Evaluate                          // evaluate the address
  cbnz  x1, .Address_Test_Start_Failed                // branch on error
  cmp   x0, #EXPECTED_ADDRESS                         // check the address
  b.ne  .Address_Test_Start_Failed                    // branch on mismatch
.Address_Test_Start_Success:
  mov   x0, #0                                        // success status
  b     .Address_Test_Start_Exit
.Address_Test_Start_Failed:
  mov   x0, #1                                        // failure status
.Address_Test_Start_Exit:
  bl    _Runtime_Exit                                 // exit the process

/**
 * Test data and constants.
 * The data section is used for static data.
 */
.section __DATA,__data                                // data section

line_origin:
  .asciz "org 0x40"                                   // origin directive
text_dollar:
  .ascii "$"                                          // current address symbol
