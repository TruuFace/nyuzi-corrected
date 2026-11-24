# Fixes relative to the taped-out RTL

Baseline: `TruuFace/nyuzi-tapeout` main, commit 548474b (May 22, 2026), the RTL that went to ChipFoundry CI2605.
The first commit in this repo is that RTL unchanged, so `git diff 4a57764` shows every change.

Every fix below is checked by the Verilator suite in `sim/` (`./sim/run_tests.sh`). The taped-out RTL fails all five
tests (it never produces an SPI clock); this tree passes all five.

How the issues were found:
- Post-tapeout simulation (Oct 2026): B1, B2, S1. Earlier review: K1 to K4.
- This pass (Nov 2026), building a full-system testbench (SPI FRAM model, SRAM model, fault injection) and fixing
  until each test passed: everything else. Several were hidden behind B1, since nothing past the first instruction
  fetch could run.

## 1. Boot path (each one alone stops the chip)

| ID | Problem | Effect on silicon | Fix | Files |
|---|---|---|---|---|
| B1 | L2 valid-bit init takes 64 cycles, I-cache init 16. The arbiter acked the first I-cache miss while the tag stage was still initializing, and the tag stage dropped it. The miss queue has no retry. | Hangs on the first instruction fetch. SCK never toggles. | Tag stage exports `l2t_init_busy`; arbiter does not accept requests until init is done. | l2_cache_tag_stage.v, l2_cache_arb_stage.v, l2_cache.v |
| B2 | The L2 data array is a serialized SRAM (data 4 cycles after read_en), but the read stage re-registered request, fill and hit flags every cycle. By the time data returned, the flags described an idle cycle. Requests already in flight also collided with the multi-cycle SRAM. | First L2 fill is never written or answered; L2 livelocks. | Read stage captures metadata only when a request is accepted. The L2 pipeline takes one request at a time (`l2_pipe_busy`). Fill and flush re-injection from the bus interface wait for the pipeline. | l2_cache_read_stage.v, l2_cache_arb_stage.v, l2_axi_bus_interface.v, l2_cache.v |
| B3 | Lines were cut from 64 B to 32 B but address math kept the 64 B layout: offset width 6, set index [9:6], tag [31:10], lane index 4 bits (`~pc[5:2]`), AXI address with 6 zero bits. Address bit 5 was dropped everywhere. | Two different 32 B halves alias to one line; instruction fetch selects a lane that does not exist. | 32 B layout: offset [4:0], set [8:5], tag [30:9] (22 bits, so tag widths and packet formats are unchanged), lane [4:2]. Cached physical addresses use bits [30:0]; the FRAM only decodes 24 address bits and the I/O region is uncached, so nothing is lost. Includes handoff issue K2. | ifetch_tag_stage.v, ifetch_data_stage.v, dcache_tag_stage.v, dcache_data_stage.v, writeback_stage.v, l2_axi_bus_interface.v, all `CACHE_LINE_OFFSET_WIDTH` |
| L1V, L2V | I-cache and L2 valid bits were registered twice (registered SRAM output, then another register), so they described the previous lookup. | A line just filled looks invalid; fetch loops on the same line. | Use the SRAM output directly. | ifetch_tag_stage.v, l2_cache_tag_stage.v |
| M1 | `sram_1r1w` ignored `READ_DURING_WRITE("NEW_DATA")`, which every instance requests (original Nyuzi behavior). | Lookup in the same cycle as an update returns stale tag, valid or data. | Add the write-to-read bypass. | sram_1r1w.v |
| V1 | The SRAM-backed vector register file took 4 to 8 cycles per read. While busy it forced `of_instruction_valid` low, so instructions issued behind the read were dropped with no rollback, and the instruction that started the read used the previous read's data. Scalar loads also trigger a vector read (decoder sets `has_vector1` for loads, as in the original). | Ordinary code silently loses instructions. | Restore the original structure: one 2R1W array per lane, one-cycle read, same timing as the scalar RF. The old module is kept as `rtl/vector_rf_backing.unused.v`. | operand_fetch_stage.v |

## 2. SPI master (GPIO 32 SCK, 33 MOSI, 34 MISO, 35 CS_N)

| ID | Problem | Fix |
|---|---|---|
| S1 | The received byte was captured from `spi_rx` in the same cycle it shifted in the last bit, so every byte lost its last bit (0xA0 read as 0x50). | Sample MISO on the SCK rising edge; take the byte after all 8 bits are in. |
| S2 | Reads put the first FRAM word in `burst_buf[7]` and send it as beat 0; writes stored beat 0 in `burst_buf[0]` but sent `burst_buf[7]` first. | Writes store beat k in `burst_buf[7-k]`. A line written and read back now matches. |
| S3 | MOSI changed on the same clock edge that raised SCK (setup race at the FRAM). | MOSI changes only while SCK falls, or before the first rising edge. The FRAM model counts violations (0). |
| S4 | Read beats advanced on `rready` alone, not on `rvalid && rready`. | Advance on the handshake. |

## 3. Issues from the handoff list

| ID | Problem | Fix |
|---|---|---|
| K1 | ECC error flags were gated by `mode_protected`, so in NORMAL they were always 0 and only the miss threshold could escalate. | SECDED detection runs on every cached load hit in every mode. Correction stays in PROTECTED and RESILIENT. |
| K2 | `CACHE_LINE_OFFSET_WIDTH = 6` left over from 64 B lines. | Part of B3. |
| K3 | L2 tag, valid, dirty and data arrays are 4-way, but the LRU was 2-way with a 1-bit `fill_way`. Only ways 0 and 1 ever filled. | 4-way LRU, 2-bit fill and hit way. |
| K4 | L2 valid reset walked 64 of 128 sets. | 8-bit counter, all 128 sets. |

## 4. ECC and the adaptive controller

| ID | Problem | Fix |
|---|---|---|
| E1 | Error events were delayed one cycle, but the window counters only count an error in a cycle that also has a hit or miss event. Lone errors were dropped. | Error events aligned with hit/miss events. |
| E2 | SECDED overall parity used the recomputed check bits instead of the stored ones. Single-bit errors in data bits covered by 3 or 5 check bits were reported uncorrectable; some double-bit errors were reported correctable and miscorrected (silent corruption). | Overall parity over stored data, stored check bits and stored parity bit. |
| E3 | The L1D data/ECC arrays are registered SRAMs read in the dd cycle; data is valid one cycle later. SECDED was evaluated in the dd cycle on the previous load's data. | Check runs in the cycle the data is valid. Uncorrectable in PROTECTED/RESILIENT: roll back the load and invalidate the line, so the replay refills a good copy from L2 (L1D is write-through). Multi-way hits also invalidate all hit ways. |
| A1 | NORMAL ignored uncorrectable errors when deciding to escalate. | Any uncorrectable error in a window also escalates NORMAL to PROTECTED. |
| A2 | No scrubbing. A corrected error stayed in the array and was reported on every access, so the controller could never return to NORMAL. | PROTECTED/RESILIENT write the corrected line back into the L1D the next cycle. |
| R1, R2 | RESILIENT forced every L1D load to miss and also blocked L1D refills, so a load could never complete (livelock until the probe windows dropped the mode). Store acks were also dropped, leaving stale L1D data. | Each load is forced to miss once; the refill brings a fresh copy from L2 and the replay hits it (per-thread flag). Refills and store acks are allowed in every mode. |
| R3 | RESILIENT also disabled L2 hits and L2 writes, meaning to read data from FRAM. But the L2 is write-back, so it can hold the only current copy of a line: a forced miss refetched stale FRAM data, the fill allocated a second way with the same tag, and store data was dropped. | Implemented as intended (Austin's design), made correct: (1) on entry to RESILIENT a walker flushes every dirty L2 line to FRAM; (2) stores in RESILIENT write through to FRAM and leave the L2 line clean; (3) data loads skip the L2 copy and read FRAM, without allocating a second copy; (4) if the L2 holds that line, its copy is compared with the FRAM data (probe). A mismatch counts as an error in the probe window, and the L2 copy is rewritten with the FRAM data; (5) after 2 clean probe windows of 4,096 accesses the mode steps down to PROTECTED and the caches are used again. A fill for a line that is already in the L2 no longer allocates a duplicate way. |

Thresholds: window 4096 accesses, probe window 4096 (was 64); NORMAL to PROTECTED at 1 corrected error,
any uncorrectable error (new) or 256 misses; PROTECTED to RESILIENT at any uncorrectable or (4 corrected and 512 misses);
3 clean windows back to NORMAL; 2 clean probe windows back to PROTECTED. A window is clean with 0 errors, and for
NORMAL also fewer than 256 misses. Every window counts the same and the counts reset each window.

Cost (sim/bench.sh, mode held fixed, SPI clock = system clock / 4): NORMAL 110,622 cycles for 5,120 loads, PROTECTED
156,702 (1.42x, see P1); 96,186 for the ALU loop in every mode. RESILIENT: 6,152,491 cycles for the same loads (about 56x, about 1,200 cycles
per load, one 32 B SPI read each); the ALU loop is unchanged. Instruction fetches still use the caches.
At / 8 (the taped-out setting) RESILIENT was 12,058,933 cycles (about 107x).

## 4a. NORMAL vs PROTECTED

| ID | Change | Why |
|---|---|---|
| P1 | PROTECTED now checks each load before using it. A load's first L1D read is a check pass: SECDED runs on the line, a 1-bit error is scrubbed and a 2-bit error invalidates the line. The load is rolled back and replayed, and the replay uses the checked line (per-thread flag `protected_verified` in `dcache_data_stage.v`). | Before this, PROTECTED corrected in the same cycle the data arrived, so NORMAL and PROTECTED ran at exactly the same speed and NORMAL had no reason to exist. Now NORMAL keeps the corrector off its load path (detect and count only) and PROTECTED never uses unchecked data. Cost: one replay per load, 156,702 vs 110,622 cycles on the load benchmark (1.42x, one thread). Each load reads the L1D twice in PROTECTED, so a 4,096-access window holds 2,048 loads, the same as RESILIENT. |

## 4b. SPI speed

| ID | Change | Why |
|---|---|---|
| S5 | SPI clock raised from system clock / 8 (`CLK_DIV(4)`) to / 4 (`CLK_DIV(2)`) in `user_project_wrapper.v`. | Halves the cost of every FRAM access, which is what RESILIENT pays on each load. At the Caravel board's 10 MHz clock the SPI clock is 2.5 MHz, well inside SPI FRAM limits. `CLK_DIV(1)` (/ 2) breaks FRAM writes in the SPI engine and is not used. |

## 4c. TMR on the mode controller

| ID | Change | Why |
|---|---|---|
| TMR | New `mode_controller_tmr.v`: three copies of `adaptive_mode_manager` (window decision logic, healthy-window counter, request registers) and three copies of `execution_mode_ctrl` (mode register). The mode-change request, requested mode, healthy-window counter and mode register are each majority-voted bit by bit, and the core sees only voted values. Every copy computes its next state from the voted state (`healthy_window_count_voted`, `execution_mode_voted` ports), so an upset copy is back in agreement on the next clock. `tmr_mismatch` output is high while any copy disagrees. | One upset in the controller could otherwise drop the core to NORMAL while the cache still holds errors. Cost: 8 flip-flops plus the window comparators per copy. The window statistics counters in `nyuzi.v` feed all three copies and are not triplicated. With TMR added, all six tests and the cost benchmark give cycle-for-cycle the same logs as before. |

## 5. Other

| ID | Problem | Fix |
|---|---|---|
| T1 | `nyuzi.v` passed `thread_en[3:0]` into an 8-bit port. Threads 4 to 7 could never start. | Pass all 8 bits. |
| F1 | Integer multiply (mull/mulh, which runs in the folded FP pipe) ignored the subcycle and always used lanes 0-3. | Use the folded operands like the float paths. |
| X1 | `getlane`/`shuffle` indexed with the 32-bit `~lane_operand2`, an out-of-range part select. Simulators wrap it; synthesis may not. | Index with the low 3 bits. |

## Design notes and limits

- The vector register file (V1) is now 8 threads x 32 registers x 256 bits in 2R1W arrays. That maps to FPGA RAM
  but is large in SKY130 flip-flops; a future ASIC revision needs a different macro arrangement with proper stalls.
- The L2 processes one request at a time (B2). Throughput is lower, but every L2 miss goes to a SPI FRAM that takes
  thousands of cycles, so L2 hit latency is not the bottleneck.
- RESILIENT (R3) trusts FRAM, which is far less sensitive to upsets than SRAM. Instruction fetches still use the
  L1I and L2. Loads cost one SPI line read each, so RESILIENT is a short emergency mode: leaving it takes at least
  8,192 data accesses. A faster or quad SPI link would cut the cost directly.
- A probe compares the L2 copy only when the line is present; a mismatch cannot tell which copy is wrong, so the
  design trusts FRAM. If a load's FRAM read is still in flight when a store to the same line writes through, the
  probe can report a false mismatch (rare; it only delays leaving RESILIENT).
- NORMAL is detect-only, and escalation happens at the end of a 4096-access window, so a NORMAL-mode error is
  returned to software until the window closes. Escalating on the first event would remove that gap.
- Not yet run through Yosys/OpenLane or on the ZC702. That is the next step.
