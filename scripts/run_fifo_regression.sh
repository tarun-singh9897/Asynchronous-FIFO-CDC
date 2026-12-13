#!/bin/bash

set -u
set -o pipefail

PROJECT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$PROJECT_DIR" || exit 1

SIM_DIR="simulation"
LOG_DIR="$SIM_DIR/regression_logs"

mkdir -p "$LOG_DIR"

RTL_FILES=(
    rtl/fifo_memory/fifo_mem.sv
    rtl/pointers/*.sv
    rtl/synchronizers/*.sv
    rtl/async_fifo.sv
)

TESTBENCHES=(
    async_fifo_tb
    async_fifo_full_tb
    async_fifo_wrap_tb
    async_fifo_simultaneous_tb
    async_fifo_reset_tb
    async_fifo_random_tb
    async_fifo_random_v2_tb
    async_fifo_coverage_tb
    async_fifo_boundary_tb
    async_fifo_assert_tb
    async_fifo_random_multiseed_tb
)

PASS_COUNT=0
FAIL_COUNT=0

echo "=========================================="
echo " ASYNCHRONOUS FIFO REGRESSION"
echo "=========================================="
echo

for TB in "${TESTBENCHES[@]}"; do

    echo "------------------------------------------"
    echo "Running: $TB"
    echo "------------------------------------------"

    SIM_FILE="$SIM_DIR/${TB}_regression_sim"
    LOG_FILE="$LOG_DIR/${TB}.log"

    if ! iverilog -g2012 -s "$TB" -o "$SIM_FILE" \
        "${RTL_FILES[@]}" "tb/${TB}.sv" 2>&1 | tee "$LOG_DIR/${TB}_compile.log"; then

        echo "RESULT: FAIL (Compilation)"
        echo "Compilation failed for $TB" > "$LOG_FILE"
        FAIL_COUNT=$((FAIL_COUNT + 1))
        continue
    fi

    if ! vvp "$SIM_FILE" > "$LOG_FILE" 2>&1; then
        cat "$LOG_FILE"
        echo "RESULT: FAIL (Simulation)"
        FAIL_COUNT=$((FAIL_COUNT + 1))
        continue
    fi

    cat "$LOG_FILE"

    if grep -q "FINAL RESULT:.*PASS" "$LOG_FILE" &&
       ! grep -qE "ERROR:|Assertion errors = [1-9]|Errors = [1-9]" "$LOG_FILE"; then

        echo "RESULT: PASS"
        PASS_COUNT=$((PASS_COUNT + 1))
    else
        echo "RESULT: FAIL (Pass marker missing or errors detected)"
        FAIL_COUNT=$((FAIL_COUNT + 1))
    fi

    echo
done

echo "=========================================="
echo " FINAL REGRESSION SUMMARY"
echo "=========================================="
echo "Total tests : ${#TESTBENCHES[@]}"
echo "Passed      : $PASS_COUNT"
echo "Failed      : $FAIL_COUNT"
echo "Logs        : $LOG_DIR"
echo "=========================================="

if [ "$FAIL_COUNT" -eq 0 ]; then
    echo "FINAL REGRESSION: ALL TESTS PASSED"
    exit 0
else
    echo "FINAL REGRESSION: FAILURES DETECTED"
    exit 1
fi
