; FILE: variables.inc
;
; DESCRIPTION:
; AArch64 native engine variables for fasmg. Declares the assembler state
; with 64-bit fields for every scalar and pointer.
;
; AUTHOR: Kevin Thomas
; CREATION DATE: December 23, 2026
; UPDATE DATE: December 23, 2026

include 'types.inc'                                  ; shared engine types

  characters db 256 dup ?                             ; character classification table

  maximum_number_of_errors dq ?                       ; maximum number of errors
  maximum_depth_of_stack dq ?                         ; maximum depth of stack

; Engine state variables.
variables:

  temporary_value dq 4 dup ?                          ; temporary value array
  accumulator dq 3 dup ?                              ; accumulator array

  source_file dq ?                                    ; source file

  include_paths dq ?                                  ; include paths

  storage_blocks dq ?                                 ; storage blocks
  storage_free_space dq ?                             ; storage free space
  storage_free_space_length dq ?                      ; storage free space length

  tree_blocks dq ?                                    ; tree blocks
  tree_reserve dq ?                                   ; tree reserve
  tree_reserve_length dq ?                            ; tree reserve length

  value_definition_chain dq ?                         ; value definition chain
  retired_definition dq ?                             ; retired definition

  file_source_cache dq ?                              ; file source cache
  memory_source_cache dq ?                            ; memory source cache
  file_data_cache dq ?                                ; file data cache

  operator_table dq ?                                 ; operator table
  root_namespace dq ?                                 ; root namespace
  root_parameter_namespace dq ?                       ; root parameter namespace
  local_parameter_namespace dq ?                      ; local parameter namespace
  interceptor_symbol dq ?                             ; interceptor symbol
  label_interceptor_symbol dq ?                       ; label interceptor symbol
  other_interceptor_symbol dq ?                       ; other interceptor symbol
  proxy_number dq ?                                   ; proxy number

  source_context dq ?                                 ; source context
  source_context_maximum_length dq ?                  ; source context maximum length
  current_pass dq ?                                   ; current pass
  current_context RecognitionContext                  ; current context
  local_namespace dq ?                                ; local namespace
  parameter_namespace dq ?                            ; parameter namespace

  directives_stack dq ?                               ; directives stack
  directives_stack_base dq ?                          ; directives stack base
  directives_stack_end dq ?                           ; directives stack end

  current_counter dq ?                                ; current counter
  counters_stack_base dq ?                            ; counters stack base
  counters_stack_end dq ?                             ; counters stack end

  first_error dq ?                                    ; first error

  current_area dq ?                                   ; current area
  output_areas_list dq ?                              ; output areas list
  output_areas_list_end dq ?                          ; output areas list end
  initial_output_area_entry dq ?                      ; initial output area entry
  current_output_area_entry dq ?                      ; current output area entry
  prior_uninitialized_length dq ?                     ; prior uninitialized length
  virtual_area dq ?                                   ; virtual area
  auxiliary_output_areas dq ?                         ; auxiliary output areas
  void_symbol dq ?                                    ; void symbol

  base_path dq ?                                      ; base path
  output_extension dq ?                               ; output extension
  output_extension_length dq ?                        ; output extension length
  output_failures dq ?                                ; output failures

  preprocessing_workspace Workspace                   ; preprocessing workspace
  assembly_workspace Workspace                        ; assembly workspace
  identifier_workspace Workspace                      ; identifier workspace
  value_workspace Workspace                           ; value workspace
  expression_workspace Workspace                      ; expression workspace
  calculation_workspace Workspace                     ; calculation workspace
  auxiliary_workspace Workspace                       ; auxiliary workspace

  line_start dq ?                                     ; line start
  line_end dq ?                                       ; line end
  line_embeddings dq ?                                ; line embeddings
  line_embeddings_maximum_length dq ?                 ; line embeddings maximum length
  number_of_line_embeddings dq ?                      ; number of line embeddings
  preprocessed_context dq ?                           ; preprocessed context
  line_context dq ?                                   ; line context
  embedded_context dq ?                               ; embedded context
  number_of_enclosings dq ?                           ; number of enclosings

  recognition_context RecognitionContext              ; recognition context
  name_token dq ?                                     ; name token
  case_sensitive_hash dq ?                            ; case sensitive hash
  case_insensitive_hash dq ?                          ; case insensitive hash
  kept_symbol dq ?                                    ; kept symbol
  current_symbol dq ?                                 ; current symbol
  tree_stack_base dq ?                                ; tree stack base
  tree_stack_end dq ?                                 ; tree stack end
  symbol_root dq ?                                    ; symbol root
  symbol_branch dq ?                                  ; symbol branch
  minor_identifier dq ?                               ; minor identifier

  source_end dq ?                                     ; source end
  symbol_start dq ?                                   ; symbol start
  symbol_data dq ?                                    ; symbol data
  symbol_value_start dq ?                             ; symbol value start
  symbol_value_end dq ?                               ; symbol value end

  interceptor dq ?                                    ; interceptor
  label_branch dq ?                                   ; label branch
  label_leaf dq ?                                     ; label leaf
  label_interceptor dq ?                              ; label interceptor
  label_instruction_start dq ?                        ; label instruction start
  label_instruction_context dq ?                      ; label instruction context

  display_buffer dq ?                                 ; display buffer
  display_buffer_length dq ?                          ; display buffer length
  display_data_length dq ?                            ; display data length

  macro_buffer dq ?                                   ; macro buffer
  macro_buffer_length dq ?                            ; macro buffer length
  macro_leaf dq ?                                     ; macro leaf
  macro_end_position dq ?                             ; macro end position

  component_symbol dq ?                               ; component symbol
  component_value dq ?                                ; component value
  component_whitespace dq ?                           ; component whitespace

  alm_namespace dq ?                                  ; alm namespace
  alm_adjusted_context RecognitionContext             ; alm adjusted context
  calm_code_buffer Workspace                          ; calm code buffer
  calm_code_cursor dq ?                               ; calm code cursor
  calm_literals_buffer Workspace                      ; calm literals buffer
  calm_literals_cursor dq ?                           ; calm literals cursor
  calm_auxiliary_buffer Workspace                     ; calm auxiliary buffer
  calm_auxiliary_cursor dq ?                          ; calm auxiliary cursor
  calm_line_number dq ?                               ; calm line number
  calm_instruction_number dq ?                        ; calm instruction number
  calm_value dq ?                                     ; calm value
  calm_literals dq ?                                  ; calm literals
  calm_source_pointer dq ?                            ; calm source pointer
  calm_rollback_offset dq ?                           ; calm rollback offset
  calm_preprocessed_source dq ?                       ; calm preprocessed source
  calm_preprocessed_source_offset dq ?                ; calm preprocessed source offset

  value_position dq ?                                 ; value position
  kept_value dq ?                                     ; kept value
  converter_position dq ?                             ; converter position
  expression_position dq ?                            ; expression position
  expression_end dq ?                                 ; expression end
  operator_stack dq ?                                 ; operator stack
  operator_stack_position dq ?                        ; operator stack position
  operator_stack_base dq ?                            ; operator stack base
  operator_stack_end dq ?                             ; operator stack end
  calculation_position dq ?                           ; calculation position
  source_term dq ?                                    ; source term
  destination_term dq ?                               ; destination term
  temporary_terms dq ?                                ; temporary terms
  free_temporary_terms dq ?                           ; free temporary terms
  temporary_floats dq ?                               ; temporary floats
  iterations dq ?                                     ; iterations
  exponent dq ?                                       ; exponent
  multiplier dq ?                                     ; multiplier
  divisor dq ?                                        ; divisor
  long_dividend_term dq ?                             ; long dividend term
  long_divisor_term dq ?                              ; long divisor term
  long_divisor_length dq ?                            ; long divisor length
  division_temporary_terms dq ?                       ; division temporary terms
  mantissa_tail dq ?                                  ; mantissa tail
  predicted_shift dq ?                                ; predicted shift
  subexpression_end dq ?                              ; subexpression end

  condition_stack dq ?                                ; condition stack
  condition_stack_base dq ?                           ; condition stack base
  condition_stack_end dq ?                            ; condition stack end
  initial_parentheses dq ?                            ; initial parentheses
  comparator dq ?                                     ; comparator
  outer_expression dq ?                               ; outer expression

  assembly_stack_base dq ?                            ; assembly stack base
  assembly_stack_end dq ?                             ; assembly stack end
  previous_symbol_end dq ?                            ; previous symbol end
  further_whitespace dq ?                             ; further whitespace
  zero_digits dq ?                                    ; zero digits
  decimal_places dq ?                                 ; decimal places
  literal_exponent dq ?                               ; literal exponent
  update_function dq ?                                ; update function
  argument_start dq ?                                 ; argument start
  macro_parameters_context dq ?                       ; macro parameters context
  new_local_namespace dq ?                            ; new local namespace
  file_name dq ?                                      ; file name
  string_end dq ?                                     ; string end
  message_end dq ?                                    ; message end
  data_area_symbol dq ?                               ; data area symbol
  data_area dq ?                                      ; data area
  data_offset dq ?                                    ; data offset
  file_offset dq ?                                    ; file offset
  data_length dq ?                                    ; data length
  local_path dq ?                                     ; local path

  error_line_start dq ?                               ; error line start
  error_line_end dq ?                                 ; error line end
  error_symbol dq ?                                   ; error symbol
  last_source_entry dq ?                              ; last source entry
  last_file_source_entry dq ?                         ; last file source entry
  preprocessed_text_end dq ?                          ; preprocessed text end

  source_text dq ?                                    ; source text
  source_text_length dq ?                             ; source text length
  tokenization_buffer dq ?                            ; tokenization buffer
  tokenization_buffer_length dq ?                     ; tokenization buffer length
  buffer_end_offset dq ?                              ; buffer end offset
  file_data dq ?                                      ; file data
  file_cache_pointer dq ?                             ; file cache pointer

  address_length dq ?                                 ; address length
  data_unit_length dq ?                               ; data unit length
  uninitialized_length dq ?                           ; uninitialized length

  directive_block dq ?                                ; directive block
  number_of_iterations dq ?                           ; number of iterations
  number_of_parameters dq ?                           ; number of parameters
  number_of_values dq ?                               ; number of values
  parameter_index dq ?                                ; parameter index
  value_index dq ?                                    ; value index
  value dq ?                                          ; value
  value_length dq ?                                   ; value length
  metadata_length dq ?                                ; metadata length
  sequence_header_cursor dq ?                         ; sequence header cursor
  sequence_header_length dq ?                         ; sequence header length
  expression_sequence_cursor dq ?                     ; expression sequence cursor
  expression_sequence_end dq ?                        ; expression sequence end
  context_boundary dq ?                               ; context boundary
  whitespace_boundary dq ?                            ; whitespace boundary
  transforming_namespace dq ?                         ; transforming namespace

  pattern_start dq ?                                  ; pattern start
  pattern_end dq ?                                    ; pattern end
  matched_context dq ?                                ; matched context
  substitutions_end dq ?                              ; substitutions end
  stored_position dq ?                                ; stored position
  stored_substitution dq ?                            ; stored substitution
  stored_context dq ?                                 ; stored context
  stored_pattern dq ?                                 ; stored pattern
  brackets dq ?                                       ; brackets

  instruction_value dq ?                              ; instruction value
  instruction_branch dq ?                             ; instruction branch
  instruction_body dq ?                               ; instruction body

  number_of_lines dq ?                                ; number of lines

  output_executable db ?                              ; output executable

  preprocessing_mode db ?                             ; preprocessing mode
  assembly_mode db ?                                  ; assembly mode
  next_pass_needed db ?                               ; next pass needed
  shift_tracking db ?                                 ; shift tracking

  name_kind db ?                                      ; name kind
  name_volatile db ?                                  ; name volatile
  symbol_class db ?                                   ; symbol class
  symbol_required db ?                                ; symbol required
  symbol_expected db ?                                ; symbol expected
  kept_symbol_flags db ?                              ; kept symbol flags
  chosen_class db ?                                   ; chosen class
  expected_class db ?                                 ; expected class
  symbol_definition db ?                              ; symbol definition
  symbol_independent db ?                             ; symbol independent
  recognizer_setting db ?                             ; recognizer setting
  label_independent db ?                              ; label independent
  value_type db ?                                     ; value type
  waiting_for_digit db ?                              ; waiting for digit
  literal_exponent_sign db ?                          ; literal exponent sign
  literal_fractional_part db ?                        ; literal fractional part
  float_literal_status db ?                           ; float literal status
  use_raw_values db ?                                 ; use raw values

  last_token db ?                                     ; last token
  breakpoint_token db ?                               ; breakpoint token
  current_component db ?                              ; current component
  kept_value_in_workspace db ?                        ; kept value in workspace
  leave_opening_parentheses db ?                      ; leave opening parentheses
  operation_argument_expected db ?                    ; operation argument expected
  term_type db ?                                      ; term type
  bit_shift db ?                                      ; bit shift
  shift_overflow db ?                                 ; shift overflow
  multiplier_sign db ?                                ; multiplier sign
  high_bits_count db ?                                ; high bits count
  first_sign db ?                                     ; first sign
  second_sign db ?                                    ; second sign
  comparator_priority db ?                            ; comparator priority
  result_type db ?                                    ; result type
  defined_element db ?                                ; defined element

  source_context_affected db ?                        ; source context affected
  raw_value db ?                                      ; raw value
  substitution_active db ?                            ; substitution active
  stored_substitution_activity db ?                   ; stored substitution activity
  unprocessed_matching db ?                           ; unprocessed matching
  whitespace_matching db ?                            ; whitespace matching
  macro_definition_active db ?                        ; macro definition active
  macro_flags db ?                                    ; macro flags
  macro_greedy db ?                                   ; macro greedy
  calm_definition_active db ?                         ; calm definition active

  size_specified db ?                                 ; size specified

  message_volatile db ?                               ; message volatile
  displayed_byte db ?                                 ; displayed byte

  alm_statement db ?                                  ; alm statement
  calm_result db ?                                    ; calm result
  hidden_context db ?                                 ; hidden context
  contextless_processing db ?                         ; contextless processing
  wildcard_modifier db ?                              ; wildcard modifier

variables_end:

  trace_mode db ?                                     ; trace mode
