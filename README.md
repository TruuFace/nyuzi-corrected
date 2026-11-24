# nyuzi-corrected

Corrected RTL for the adaptive radiation-resilient Nyuzi processor (thesis: "Adaptive Radiation-Resilient
Architecture Using the Nyuzi Processor", Austin Bryant, UTEP).

- Taped-out version: [TruuFace/nyuzi-tapeout](https://github.com/TruuFace/nyuzi-tapeout) (ChipFoundry CI2605, SKY130), left unchanged as the fab record.
- Core: Jeff Bush's open-source [Nyuzi](https://github.com/jbush001/NyuziProcessor). The adaptive mode controller, L1D SECDED, SPI memory path and Caravel integration are additions on top of it.
- This repo: the taped-out RTL plus the fixes listed in [FIXES.md](FIXES.md), with a Verilator test suite.

## Layout

```
rtl/user_project_wrapper.v     Caravel wrapper (SPI FRAM on GPIO 32-35, user_irq[2:0])
rtl/nyuzi_v_files/             Verilog (sv2v output plus additions)
sim/                           Verilator testbench, SPI FRAM and SRAM models, mini assembler, tests
FIXES.md                       Every change, why, and how it was verified
```

## Running the tests

Needs Verilator 5.x and Python 3.

```
./sim/run_tests.sh               # corrected RTL
./sim/run_tests.sh <tapeout>/verilog/rtl   # same tests on the taped-out RTL (all fail: no SPI clock)
```

| Test | What it checks |
|---|---|
| smoke | Boot from SPI FRAM, ALU, branches, I/O writes, L1D and L2, write-back of dirty lines to FRAM |
| evict | Six lines in one L1D set and one L2 set: evictions, dirty write-back, re-read from FRAM |
| threads | Thread 0 resumes threads 1-7; all eight run |
| vector | Vector ALU, folded FP add/multiply, integer multiply, itof/ftoi, getlane |
| modes | Injects single- and double-bit L1D upsets and checks NORMAL to PROTECTED to RESILIENT and back to NORMAL, correction, refetch and scrub |
| resil | RESILIENT: dirty L2 line flushed to FRAM on entry, loads served from FRAM, stores written through, a corrupted L2 copy caught by the probe and repaired, exit after 2 clean probe windows |
| tmr | Upsets single copies of the TMR mode controller (two mode registers, two healthy-window counters, in NORMAL and in PROTECTED): the voted mode never changes, each copy resyncs on the next clock, and the step-down from PROTECTED still takes three clean windows |

The testbench injects L1D bit flips when software writes to I/O 0x200 (single bit) or 0x204 (two adjacent bits),
with data = `{bit[7:0], address[23:0]}`. I/O 0x208 (data = address) flips one bit of that line's L2 copy.
I/O 0x20C upsets one copy of the TMR mode controller: data[9:8] = copy, data[4] = target (0 mode register,
1 healthy-window counter), data[2:0] = bit. Writing to I/O 0x100 ends a test. `sim/bench.sh` measures the cost of each mode.

`sim/nasm.py` is a small assembler for the instruction subset the tests use; it is not a full Nyuzi toolchain.
