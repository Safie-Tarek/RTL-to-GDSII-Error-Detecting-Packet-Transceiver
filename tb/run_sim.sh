#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p sim_out
rtl=(rtl/parity_gen.v rtl/syndrome_check.v rtl/tx.v rtl/rx.v rtl/packet_transceiver_top.v)
tests=(tb_tx tb_rx tb_top tb_golden_vectors)

for test in "${tests[@]}"; do
  echo "=== Icarus: ${test} ==="
  iverilog -g2012 -Wall -s "$test" -o "sim_out/${test}.vvp" "${rtl[@]}" "tb/${test}.sv"
  vvp "sim_out/${test}.vvp" 2>&1 | tee "sim_out/${test}.log"
done
