source scripts/setup.tcl
file mkdir work reports outputs

# Libraries
set_app_var search_path    [concat $search_path $LIB_DIR $RTL_DIR]
set_app_var target_library $TARGET_DB
set_app_var link_library   [list * $TARGET_DB]
define_design_lib WORK -path ./work

# Keep synchronous reset close to the flip-flop (helps gate-level simulation)
set_app_var hdlin_ff_always_sync_set_reset true

# Record changes for Formality
set_svf outputs/$TOP.svf

# Read RTL
if {![analyze -format verilog $RTL_FILES]} { echo "ERROR: analyze failed"; exit 1 }
if {![elaborate $TOP]}                     { echo "ERROR: elaborate failed"; exit 1 }
current_design $TOP
if {![link]} { echo "ERROR: link failed"; exit 1 }
redirect reports/check_design_pre.rpt {check_design}

# Constraints
source scripts/constraints.tcl
redirect reports/check_timing.rpt {check_timing}

# Synthesize
set_fix_multiple_port_nets -all -buffer_constants
compile_ultra -no_autoungroup
# If there is no DC Ultra license, use instead:  compile -map_effort high

# Reports
redirect reports/check_design_post.rpt {check_design}
redirect reports/qor.rpt          {report_qor}
redirect reports/area.rpt         {report_area -hierarchy}
redirect reports/cells.rpt        {report_reference -hierarchy}
redirect reports/timing_setup.rpt {report_timing -delay_type max -max_paths 10}
redirect reports/timing_hold.rpt  {report_timing -delay_type min -max_paths 10}
redirect reports/violations.rpt   {report_constraint -all_violators}
redirect reports/power.rpt        {report_power -hierarchy}

# Outputs
change_names -rules verilog -hierarchy
write -format verilog -hierarchy -output outputs/${TOP}_netlist.v
write -format ddc     -hierarchy -output outputs/$TOP.ddc
write_sdc outputs/$TOP.sdc
write_sdf outputs/$TOP.sdf
set_svf -off

echo "Flip-flops: [sizeof_collection [all_registers -edge_triggered]]"
echo "Latches:    [sizeof_collection [all_registers -level_sensitive]]"
exit
