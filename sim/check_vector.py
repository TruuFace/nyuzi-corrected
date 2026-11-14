import re, sys
f = sys.argv[1] if len(sys.argv) > 1 else 'vector.out'
vals=[int(m.group(1),16) for l in open(f) for m in [re.search(r'IOWRITE addr=00000060 data=([0-9a-f]+)',l)] if m]
lanes=[int(m.group(1),16) for l in open(f) for m in [re.search(r'IOWRITE addr=00000064 data=([0-9a-f]+)',l)] if m]
x=[3*k+1 for k in range(8)]
exp=[v+10 for v in x]+[2*v+10 for v in x]+[v*v for v in x]+[v*v+v for v in x]+[v+5 for v in x]
names=['vadd imm','vadd vv','vmull','fmul/fadd/ftoi','vadd scalar']
ok = len(vals) == 40
for i,n in enumerate(names):
    g=vals[i*8:i*8+8]; e=exp[i*8:i*8+8]
    ok &= g==e
    print(f'{n:16s}', 'OK ' if g==e else 'BAD', [hex(v) for v in g] if g!=e else '')
print('getlane', lanes, '(lane i holds word 7-i)' if lanes==x[::-1] else '(lane i holds word i)' if lanes==x else 'BAD')
ok &= lanes in (x, x[::-1])
print('VECTOR', 'PASS' if ok else 'FAIL')
