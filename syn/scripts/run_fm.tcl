source scripts/setup.tcl
set_app_var synopsys_auto_setup true
set_svf outputs/$TOP.svf
read_db $LIB_DIR/$TARGET_DB

set SRC {}
foreach f $RTL_FILES { lappend SRC $RTL_DIR/$f }
read_verilog -r $SRC
set_top r:/WORK/$TOP
read_verilog -i outputs/${TOP}_netlist.v
set_top i:/WORK/$TOP

match
if {![verify]} {
    report_failing_points > reports/fm_failing.rpt
}
report_status
exit
