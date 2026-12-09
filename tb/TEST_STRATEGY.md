# Part II RTL Verification Strategy

## Protocol timing and assumptions

All sequential logic uses a synchronous active-low reset sampled on `posedge
clk`. The transmitter samples `tx_start` and latches `tx_data` only while in
`TX_IDLE`. It drives the header for one full cycle, then the payload for one
full cycle, then returns to idle. A one-cycle `tx_start` pulse while busy is
ignored. If `tx_start` remains high until the transmitter is idle, it is
accepted on the next idle sampling edge. Thus a held level repeats packets
with one idle cycle between them; the sender should use a one-cycle pulse or
observe `tx_busy`.

The receiver reports `rx_valid` for a valid header and again for a valid
payload. On payload reception it captures `rx_data`, including when the
payload has a parity error; `rx_error` identifies the bad word. In `RX_IDLE`,
zero is idle. A nonzero word that is not a valid SOF header is reported as an
error and the next word is discarded in `RX_DROP` as the malformed frame's
payload. This prevents a header-valued payload after a bad header from being
misread as a new SOF. The protocol has no separate valid/ready signal, so
arbitrary noise and a damaged header whose entire received word becomes zero
cannot be distinguished from idle.

## Unit-level verification

### `tb_tx.sv`

- Check synchronous reset, idle output (`15'h0000`), and `tx_busy` timing.
- Check one-cycle header and payload words against an independent testbench
  parity function.
- Change `tx_data` after acceptance to prove the payload was latched.
- Check `11'h000`, `11'h7FF`, a payload equal to the header, and held
  `tx_start` behavior.
- Each mismatch calls `$fatal`; success prints a check count.

### `tb_rx.sv`

- Check idle, valid header and payload, payload capture, and header-valued
  payload handling.
- Inject header data/parity errors, payload data/parity errors, two data-bit
  errors, and mixed data/parity errors.
- Confirm that the word following a rejected header is dropped, and test reset
  while waiting for payload.
- Check pulse behavior of `rx_valid` and `rx_error` and reset recovery.

## System-level verification

### `tb_top.sv`

The top-level testbench loops `tx_link_out` to `rx_link_in` through an XOR
channel controlled by `inject_enable` and `inject_mask`. It checks clean
packets, idle gaps, consecutive packets, boundary data, header-equal payload,
header and payload single/double errors, mixed data/parity flips, and reset
mid-frame. A corrupt header followed by a payload equal to `11'h7EB` checks
the receiver's drop/recovery behavior.

Expected clean waveform: after reset, TX is idle; a `tx_start` sample is
followed by one header cycle and one payload cycle; RX pulses `rx_valid` for
the header and payload, captures the payload on the latter, then both blocks
return to idle. An injected error causes `rx_error` for the affected word and
does not cause correction.

## MATLAB golden-vector comparison

Run `run_hamming1511_golden.m` from the project root. Besides the CSV, it
writes `matlab/hamming1511_rtl_vectors.mem`, a whitespace-separated file with
columns `DATA_HEX TX_HEX RX_HEX EXPECTED_SYNDROME_HEX EXPECTED_WORD_ERR`.
`tb_golden_vectors.sv` reads every row, drives one vector per clock cycle, and
compares the RTL parity generator, received data extraction, syndrome, and
error flag against the generated values. The timed packet protocol is checked
by `tb_rx.sv` and `tb_top.sv`.

## FSM diagrams

TX:

```text
                 tx_start / latch tx_data
       +------------------------------------------+
       |                                          v
   +--------+       next clock                +--------+
   | TX_IDLE| -------------------------------->| TX_HDR |
   +--------+                                  +--------+
       ^                                           |
       |                                           | next clock
       |                                           v
       |                                      +------------+
       +------------ next clock --------------| TX_PAYLOAD |
                                              +------------+
```

RX:

```text
   +--------+  valid SOF, syndrome=0  +------------+
   | RX_IDLE| ----------------------->| RX_PAYLOAD |
   +--------+                         +------------+
       |                                    |
       | nonzero invalid/SOF error          | capture/check one word
       v                                    v
   +---------+  discard one word       +--------+
   | RX_DROP | ----------------------->| RX_IDLE|
   +---------+                         +--------+
```

## Running and artifacts

- Windows: `tb\\run_sim.bat` (uses Icarus if available, otherwise Questa).
- Bash: `bash tb/run_sim.sh` (Icarus Verilog).
- Questa/ModelSim: `vsim -c -do tb/run_questa.do`.
- Logs and VCD/WLF waveforms are written under `sim_out/`.
- For Icarus, testbench assertions use `$fatal`; a nonzero simulator exit or
  any `FAIL` output indicates failure. A clean run prints `PASS` per testbench.
