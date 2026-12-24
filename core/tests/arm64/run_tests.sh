#!/bin/bash

#
# FILE: run_tests.sh
#
# DESCRIPTION:
# Native AArch64 test runner for the fasmg port.
#
# BRIEF:
# Builds and runs every explicit-assembly regression test against the native
# source modules, then removes the temporary binaries.
#
# AUTHOR: Kevin Thomas
# CREATION DATE: December 23, 2026
# UPDATE DATE: December 23, 2026
#

# Exit on any error
set -e

# Change to the test directory
cd "$(dirname "$0")"

# Native source modules
ROOT="../../source/macos/arm64"
SOURCES="$ROOT/runtime.s $ROOT/string.s $ROOT/memory.s $ROOT/map.s $ROOT/symbol.s $ROOT/expression.s $ROOT/engine.s $ROOT/instruction.s $ROOT/macro_expand.s $ROOT/macho.s $ROOT/fasmg.s $ROOT/reader.s"

# Temporary output directory
OUTPUT=$(mktemp -d)
trap 'rm -rf "$OUTPUT"' EXIT

# Print building message
echo "Building..."

# run: assemble, sign, and execute one test
run() {
  local test=$1
  local entry=$2
  echo "== $test"
  clang -arch arm64 -nostdlib -Wl,-e,"$entry" $SOURCES "$test.s" -o "$OUTPUT/$test" -lSystem
  codesign --force --sign - "$OUTPUT/$test" >/dev/null 2>&1
  "$OUTPUT/$test"
}

# Run every native test
run runtime_test _Runtime_Test_Start
run string_test _String_Test_Start
run memory_test _Memory_Test_Start
run map_test _Map_Test_Start
run symbol_test _Symbol_Test_Start
run expression_test _Expression_Test_Start
run engine_test _Engine_Test_Start
run address_test _Address_Test_Start
run instruction_test _Instruction_Test_Start
run macro_expand_test _Macro_Expand_Test_Start
run macro_engine_test _Macro_Engine_Test_Start
run reader_test _Reader_Test_Start
run reader_cache_test _Reader_Test_Start

# Print success message
echo ""
echo "================================="
echo "SUCCESS! All native tests passed"
echo "================================="
