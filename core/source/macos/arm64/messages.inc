; FILE: messages.inc
;
; DESCRIPTION:
; AArch64 native assembler messages for fasmg. Defines the prefixes and
; diagnostic texts used by the console and error modules.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 23, 2026
; UPDATE DATE: December 23, 2026

  _macro_source db 'macro ',0                         ; macro source
  _preprocessed_source db 'assemble ',0               ; preprocessed source
  _unnamed_source db '?',0                            ; unnamed source
  _memory_source db 'eval',0                          ; memory source
  _space db ' ',0                                     ; space
  _line_number_prefix db ' [',0                       ; line number prefix
  _line_number_suffix db ']',0                        ; line number suffix
  _line_content_prefix db ':'                         ; line content prefix
  _line_segment_prefix db LINE_FEED,9,0               ; line segment prefix
  _calm_source db ' (CALM)',0                         ; calm source
  _single_quote db 27h,0                              ; single quote
  _preprocessed_text_prefix db 'Processed: ',0        ; preprocessed text prefix
  _error_prefix db 'Error: ',0                        ; error prefix
  _custom_error_prefix db 'Custom error: ',0          ; custom error prefix
  _message_suffix db '.'                              ; message suffix
  _new_line db LINE_FEED,0                            ; new line
  _source_file_not_found db "source file '%s' not found",0 ; source file not found
  _error_reading_file db "error reading file '%s'",0  ; error reading file
  _missing_end_quote db "missing end quote",0         ; missing end quote
  _illegal_instruction db "illegal instruction",0     ; illegal instruction
  _invalid_argument db "invalid argument",0           ; invalid argument
  _missing_argument db "missing argument",0           ; missing argument
  _extra_characters_on_line db "extra characters on line",0 ; extra characters on line
  _invalid_identifier db "invalid identifier",0       ; invalid identifier
  _invalid_number db "invalid number",0               ; invalid number
  _undefined_symbol db "symbol '%i' is undefined or out of scope",0 ; undefined symbol
  _invalid_symbol_value db "the value of symbol '%i' is not valid for this use",0 ; invalid symbol value
  _conflicting_definition db "definition of '%i' in conflict with already defined symbol",0 ; conflicting definition
  _cannot_apply_to_constant db "cannot apply this operation to constant",0 ; cannot apply to constant
  _symbolic_self_reference db "detected a circular reference of symbolic values",0 ; symbolic self reference
  _unexpected_instruction db "unexpected instruction",0 ; unexpected instruction
  _missing_end_directive db "missing end directive",0 ; missing end directive
  _missing_closing_chevron db "missing closing chevron",0 ; missing closing chevron
  _invalid_value db "value of type not allowed in this context",0 ; invalid value
  _invalid_expression db "invalid expression",0       ; invalid expression
  _missing_closing_parenthesis db "missing closing parenthesis",0 ; missing closing parenthesis
  _excess_closing_parenthesis db "excess closing parenthesis",0 ; excess closing parenthesis
  _value_out_of_range db "value out of allowed range",0 ; value out of range
  _indeterminate_result db "expression has indeterminate, infinite, or infinitesimal result",0 ; indeterminate result
  _misused_variable_term db "variable term used where not expected",0 ; misused variable term
  _nonlinear_polynomial db "cannot multiply variable terms",0 ; nonlinear polynomial
  _subdivided_variable_term db "cannot subdivide variable term",0 ; subdivided variable term
  _values_not_comparable db "values not comparable",0 ; values not comparable
  _assertion_failed db "assertion failed",0           ; assertion failed
  _area_overflow db "exceeded the maximum allowed length of output area",0 ; area overflow
  _address_out_of_range db "address out of range",0   ; address out of range
  _invalid_area db "invalid or inaccessible addressing area",0 ; invalid area
  _stack_limit_exceeded db "exceeded the maximum allowed depth of the stack",0 ; stack limit exceeded
  _repeated_declaration db "choice has already been declared",0 ; repeated declaration
  _undefined_jump_target db "the target of the jump is not defined in this instruction",0 ; undefined jump target
