# ===== EDIT THIS FILE ONLY: match it to the library on your VM =====
set TOP        packet_transceiver_top
set RTL_DIR    ../rtl
set RTL_FILES  [list parity_gen.v syndrome_check.v tx.v rx.v packet_transceiver_top.v]

# Folder that contains the .db file (find it with: find / -name "*.db")
set LIB_DIR    /CHANGE/ME/db_nldm
# Slow corner, used for setup timing
set TARGET_DB  saed32rvt_ss0p95v125c.db

# SAED32 RVT:  NBUFFX2_RVT  Y  5      (capacitance unit = fF)
# SAED90:      NBUFFX2      Z  0.005  (capacitance unit = pF)
set DRIVE_CELL NBUFFX2_RVT
set DRIVE_PIN  Y
set OUT_LOAD   5

set CLK_PERIOD 10.0   ;# ns, 100 MHz (same as your testbenches)
