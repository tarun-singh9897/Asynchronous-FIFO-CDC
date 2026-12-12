#!/bin/bash

set -o pipefail

RTL=(
    rtl/fifo_memory/fifo_mem.sv
    rtl/pointers/fifo_write_ptr.sv
    rtl/pointers/fifo_read_ptr.sv
    rtl/pointers/bin_to_gray.sv
    rtl/pointers/fifo_full.sv
    rtl/pointers/fifo_empty.sv
    rtl/synchronizers/sync_2ff.sv
    rtl/synchronizers/reset_sync.sv
    rtl/async_fifo.sv
)

TOTAL=7
PASSED=0
FAILED=0

run_test() {
    local TOP="$1"
    local EXPECTED="$2"
    local OUTPUT="simulation/${TOP}_sim"
    local LOG="simulation/regression_logs/${TOP}.log"

    echo
    echo "========================================"
    echo "Running test: $TOP"
    echo "========================================"

    if ! iverilog -g2012 -s "$TOP" -o "$OUTPUT" "${RTL[@]}" "tb/${TOP}.sv"; then
        echo "COMPILE FAILED: $TOP"
        FAILED=$((FAILED + 1))
        return
    fi

    if ! timeout 30s vvp "$OUTPUT" | tee "$LOG"; then
        echo "SIMULATION FAILED: $TOP"
        FAILED=$((FAILED + 1))
        return
    fi

    if grep -Fq "$EXPECTED" "$LOG"; then
        echo "RESULT: PASS"
        PASSED=$((PASSED + 1))
    else
        echo "RESULT: FAIL - Expected PASS message not found"
        FAILED=$((FAILED + 1))
    fi
}

run_test async_fifo_tb "FINAL RESULT: ALL TESTS PASSED"
run_test async_fifo_full_tb "FINAL RESULT: ALL FULL TESTS PASSED"
run_test async_fifo_wrap_tb "FINAL RESULT: ALL WRAPAROUND TESTS PASSED"
run_test async_fifo_simultaneous_tb "FINAL RESULT: ALL TESTS PASSED"
run_test async_fifo_reset_tb "FINAL RESULT: ALL RESET TESTS PASSED"
run_test async_fifo_random_tb "FINAL RESULT: ALL RANDOM TESTS PASSED"
run_test async_fifo_stress_tb "FINAL RESULT: STRESS TEST PASSED"

echo
echo "========================================"
echo "       FIFO REGRESSION SUMMARY"
echo "========================================"
echo "Total tests : $TOTAL"
echo "Passed      : $PASSED"
echo "Failed      : $FAILED"
echo "========================================"

if [ "$FAILED" -eq 0 ]; then
    echo "FINAL REGRESSION RESULT: ALL TESTS PASSED"
    exit 0
else
    echo "FINAL REGRESSION RESULT: FAILURE DETECTED"
    exit 1
fi
