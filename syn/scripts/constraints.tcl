create_clock -name clk -period $CLK_PERIOD [get_ports clk]
set_clock_uncertainty -setup 0.20 [get_clocks clk]
set_clock_uncertainty -hold  0.05 [get_clocks clk]
set_clock_transition 0.10 [get_clocks clk]

set DATA_IN [remove_from_collection [all_inputs] [get_ports clk]]
set_input_delay  -max [expr {0.2 * $CLK_PERIOD}] -clock clk $DATA_IN
set_input_delay  -min 0.10 -clock clk $DATA_IN
set_output_delay -max [expr {0.2 * $CLK_PERIOD}] -clock clk [all_outputs]
set_output_delay -min 0.00 -clock clk [all_outputs]

set_driving_cell -lib_cell $DRIVE_CELL -pin $DRIVE_PIN $DATA_IN
set_load $OUT_LOAD [all_outputs]
set_max_area 0
