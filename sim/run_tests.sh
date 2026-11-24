#!/bin/bash
# Build the Verilator model of user_project_wrapper (corrected RTL) and run every test program.
# Usage: ./run_tests.sh [rtl_root]   (default ../rtl). Needs verilator 5.x and python3.
set -e
cd "$(dirname "$0")"
RTL=${1:-../rtl}
OBJ=obj
ls $RTL/nyuzi_v_files/*.v | grep -v defines_pkg > files.f
echo "Building..."
verilator --binary --timing -j 8 -O1 -Wno-fatal -Wno-lint -Wno-style -Wno-MULTIDRIVEN -Wno-TIMESCALEMOD \
  -Wno-PINMISSING -Wno-UNOPTFLAT -Wno-UNSIGNED -Wno-CMPCONST --top-module tb -DMPRJ_IO_PADS=38 \
  tb.v fram.v cf_sram_model.v $RTL/user_project_wrapper.v -f files.f -Mdir $OBJ -o vsim > build.log 2>&1 \
  || { tail -20 build.log; exit 1; }
mkdir -p out
fail=0
check() { if grep -q "$2" out/$1.log; then echo "PASS  $1  ($3)"; else echo "FAIL  $1  ($3)"; fail=1; fi; }
for p in smoke evict threads vector modes resil tmr; do python3 nasm.py progs/$p.s out/$p.hex >/dev/null; done
./$OBJ/vsim +CYCLES=200000  +HEX=out/smoke.hex +DUMP=1000 +DUMPLEN=64 > out/smoke.log
check smoke   "FRAM 0000103c = a500000f" "boot from FRAM, ALU, branches, L1D/L2, write-back to FRAM"
./$OBJ/vsim +CYCLES=2000000 +HEX=out/evict.hex > out/evict.log
check evict   "IOWRITE addr=00000030 data=00000000" "L1D/L2 evictions, dirty write-back and re-read, 0 errors"
./$OBJ/vsim +CYCLES=200000  +HEX=out/threads.hex > out/threads.log
check threads "addr=0000005c data=00001007" "threads 1-7 resumed and running"
./$OBJ/vsim +CYCLES=400000  +HEX=out/vector.hex > out/vector.log
python3 check_vector.py out/vector.log > out/vector.check; cat out/vector.check >> out/vector.log
check vector  "VECTOR PASS" "vector ALU, folded FP and multiply, getlane"
./$OBJ/vsim +CYCLES=14000000 +HEX=out/modes.hex > out/modes.log
grep -q "addr=00000014 data=00001068" out/modes.log && grep -q "addr=00000018 data=0000012c" out/modes.log && \
  grep -q "addr=0000001c data=00006590" out/modes.log && grep -q "addr=00000020 data=11111111" out/modes.log && \
  grep -q "MODE_REQ -> 2" out/modes.log && grep -q "MODE_REQ -> 1 (current 2)" out/modes.log && grep -q "mode=0 " out/modes.log && echo modes_ok > out/modes.ok || true
[ -f out/modes.ok ] && echo "PASS  modes  (SECDED inject, NORMAL->PROTECTED->RESILIENT->PROTECTED->NORMAL, scrub)" || { echo "FAIL  modes"; fail=1; }
rm -f out/modes.ok
./$OBJ/vsim +CYCLES=40000000 +HEX=out/resil.hex +DUMP=5800 +DUMPLEN=36 > out/resil.log
grep -q "addr=00000010 data=a1a1a1a1" out/resil.log && grep -q "addr=00000014 data=000000c8" out/resil.log && \
  grep -q "addr=00000018 data=c3c3c3c3" out/resil.log && grep -q "addr=0000001c data=00002ee0" out/resil.log && \
  grep -q "addr=00000020 data=a1a1a1a1" out/resil.log && grep -q "probe_err=[1-9]" out/resil.log && \
  grep -q "MODE_REQ -> 1 (current 2)" out/resil.log && grep -q "FRAM 00005800 = a1a1a1a1" out/resil.log && \
  grep -q "FRAM 00005820 = c3c3c3c3" out/resil.log && echo ok > out/resil.ok || true
[ -f out/resil.ok ] && echo "PASS  resil  (RESILIENT: entry flush, loads from FRAM, write-through, L2 probe and repair, exit)" || { echo "FAIL  resil"; fail=1; }
rm -f out/resil.ok
./$OBJ/vsim +CYCLES=3000000 +HEX=out/tmr.hex > out/tmr.log
[ "$(grep -c TMR_FLIP out/tmr.log)" = 4 ] && [ "$(grep -c TMR_RESYNC out/tmr.log)" = 4 ] && \
  grep -q "addr=00000010 data=00001770" out/tmr.log && grep -q "addr=00000014 data=00004e20" out/tmr.log && \
  [ "$(grep -c "MODE_REQ" out/tmr.log)" = 2 ] && grep -q "MODE_REQ -> 1 (current 0)" out/tmr.log && \
  grep -q "MODE_REQ -> 0 (current 1)" out/tmr.log && echo ok > out/tmr.ok || true
[ -f out/tmr.ok ] && echo "PASS  tmr    (single-copy upsets masked and resynced; step-down unaffected)" || { echo "FAIL  tmr"; fail=1; }
rm -f out/tmr.ok
grep -h "mosi_setup_viol=[1-9]" out/*.log && { echo "FAIL  SPI MOSI setup violations"; fail=1; } || true
exit $fail
