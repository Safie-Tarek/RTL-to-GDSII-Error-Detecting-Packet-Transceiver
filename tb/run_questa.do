if {![file exists sim_out]} { file mkdir sim_out }
if {![file exists work]} { vlib work }
transcript file sim_out/questa.log
vlog -sv -work work rtl/parity_gen.v rtl/syndrome_check.v rtl/tx.v rtl/rx.v rtl/packet_transceiver_top.v tb/tb_tx.sv tb/tb_rx.sv tb/tb_top.sv tb/tb_golden_vectors.sv
foreach test {tb_tx tb_rx tb_top tb_golden_vectors} {
    echo "=== Questa: $test ==="
    vsim -c -wlf "sim_out/${test}.wlf" work.$test
    log -r /*
    run -all
    quit -sim
}
transcript off
quit -f
