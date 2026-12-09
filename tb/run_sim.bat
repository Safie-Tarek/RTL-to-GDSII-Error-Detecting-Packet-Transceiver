@echo off
setlocal
cd /d "%~dp0\.."
if not exist sim_out mkdir sim_out

where iverilog >nul 2>nul
if %errorlevel%==0 (
  call :run_iverilog tb_tx
  if errorlevel 1 exit /b 1
  call :run_iverilog tb_rx
  if errorlevel 1 exit /b 1
  call :run_iverilog tb_top
  if errorlevel 1 exit /b 1
  call :run_iverilog tb_golden_vectors
  if errorlevel 1 exit /b 1
  exit /b 0
)

where vsim >nul 2>nul
if %errorlevel%==0 (
  vsim -c -do tb/run_questa.do
  exit /b %errorlevel%
)

echo ERROR: Neither Icarus (iverilog) nor Questa/ModelSim (vsim) was found.
exit /b 1

:run_iverilog
echo === Icarus: %1 ===
iverilog -g2012 -Wall -s %1 -o sim_out\%1.vvp rtl\parity_gen.v rtl\syndrome_check.v rtl\tx.v rtl\rx.v rtl\packet_transceiver_top.v tb\%1.sv
if errorlevel 1 exit /b 1
vvp sim_out\%1.vvp > sim_out\%1.log 2>&1
if errorlevel 1 (
  type sim_out\%1.log
  exit /b 1
)
type sim_out\%1.log
exit /b 0
