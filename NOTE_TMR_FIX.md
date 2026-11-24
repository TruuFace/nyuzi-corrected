# Note for GPT: TMR on the adaptive mode controller

Context: this is the corrected RTL for the adaptive radiation-resilient Nyuzi (not the taped-out
design). The taped-out design has a single, unprotected mode controller. This change adds triple
modular redundancy (TMR) to the mode controller only. Austin may already have his own TMR version
on his machine; compare the two before merging and keep one.

## What changed

- `rtl/nyuzi_v_files/mode_controller_tmr.v` (new). Three copies of `adaptive_mode_manager` and
  three copies of `execution_mode_ctrl`, all fed the same window statistics. Bitwise majority
  voters on: mode-change request, requested mode, healthy-window (step-down) counter, mode
  register. The rest of the core only sees voted values. Output `tmr_mismatch` is high while any
  copy disagrees (not connected to anything yet).
- `rtl/nyuzi_v_files/nyuzi.v`:
  - `adaptive_mode_manager` has two new ports: `healthy_window_count_voted` (in) and
    `healthy_window_count_out` (out). Every clock it reloads the voted count by default, and the
    threshold compares and increments use the voted value. This scrubs an upset copy in one cycle.
  - The old single `adaptive_mode_manager_u` and `execution_mode_ctrl_u` instances are replaced by
    one `mode_controller_tmr mode_ctrl_tmr` instance. Net names `execution_mode`, `mode_normal`,
    `mode_protected`, `mode_resilient`, `mode_request_valid`, `mode_request_from_adaptive` are
    unchanged.
- `rtl/nyuzi_v_files/execution_mode_ctrl.v`: new input `execution_mode_voted`. The hold value is
  the voted mode instead of the copy's own register, so an upset copy resyncs next clock.
- Not triplicated: the 32-bit window statistics counters in `nyuzi.v`.
- Cost per copy: 8 flip-flops (3-bit counter, 3 request bits, 2-bit mode) plus the window
  comparators.

## Testbench and test

- `sim/tb.v`: `+FORCEMODE` now forces all three mode registers
  (`dut.nyuzi.mode_ctrl_tmr.emc0/1/2.execution_mode`). I/O write to `0x20C` flips one copy on the
  next falling edge: data[9:8] = copy (0-2), data[4] = target (0 mode register, 1 healthy-window
  counter), data[2:0] = bit. Logs `TMR_FLIP`, `TMR_MISMATCH`, `TMR_RESYNC`.
- `sim/progs/tmr.s` (new), added to `sim/run_tests.sh`:
  - Phase A, in NORMAL: flip copy 0 mode reg bit 0, copy 2 mode reg bit 1, copy 1 counter bit 0.
    Expect voted mode stays NORMAL, no `MODE_REQ`, each copy resyncs one cycle later, 6000 of 6000
    loads correct (IO 0x10 = 0x1770).
  - Phase B: real single-bit L1D error moves the core to PROTECTED, then flip copy 0 counter bit 2.
    Expect exactly two `MODE_REQ` lines (to 1, then back to 0) after three clean PROTECTED windows,
    and 20000 of 20000 loads correct (IO 0x14 = 0x4E20).

## Verification done (Verilator)

- `cd sim && ./run_tests.sh`: smoke, evict, threads, vector, modes, resil, tmr all PASS.
- The six original test logs and the three `bench.sh` logs are byte-identical to the logs from
  before the TMR change (commit 745ce0c), so timing and results did not change.
- Bench (one thread, SPI at system clock / 4): NORMAL loads 110,622 / ALU 96,186; PROTECTED
  156,702 / 96,186; RESILIENT 6,152,491 / 96,185. RESILIENT at / 8 (`CLK_DIV(4)`): 12,058,933 /
  97,337.

## Still to do

- Run the full regression on the ZC702 with this version (only simulated so far).
- Not yet run through Yosys/LibreLane; check that the three copies are not merged by synthesis
  (keep hierarchy or add keep attributes on the copies) before any ASIC run.
- Optionally wire `tmr_mismatch` to a status bit or interrupt.
