#!/bin/bash
# Mode cost benchmark: same program with the mode held at NORMAL, PROTECTED and RESILIENT.
# Prints cycles for the load-heavy phase (A) and the ALU-only phase (B). Run ./run_tests.sh first (builds obj/vsim).
cd "$(dirname "$0")"; mkdir -p out
python3 nasm.py progs/bench.s out/bench.hex >/dev/null
for m in 0 1 2; do
  ./obj/vsim +CYCLES=30000000 +HEX=out/bench.hex +FORCEMODE=$m > out/bench_$m.log
  python3 - "$m" <<'P'
import re,sys
m=int(sys.argv[1]); t={}
for l in open(f'out/bench_{m}.log'):
    r=re.search(r'\[(\d+)\] IOWRITE addr=000003(\w\w)',l)
    if r: t[r.group(2)]=int(r.group(1))
print(['NORMAL   ','PROTECTED','RESILIENT'][m], 'loads:', t['04']-t['00'], 'cycles   alu:', t['0c']-t['08'], 'cycles')
P
done
