# Adaptive mode test. TB injects L1D bit flips on I/O writes to 0x200 (single) / 0x204 (double).
# Results: IO 0x10 phase1 good-count, 0x14 phase2 good-count, 0x18 phase3 value, 0x1c phase4 values
        li   s1, 0xffff0000
        li   s2, 0x2000
        li   s3, 0x11111111
        store_32 s3, 0(s2)
        store_32 s3, 4(s2)
        load_32 s4, 4(s2)
# ---- phase 1 (NORMAL): single-bit error in 0x2004, 5000 loads
        li   s5, 0x03002004
        store_32 s5, 0x200(s1)
        li   s6, 5000
        move s7, s0
p1:     load_32 s4, 4(s2)
        xor  s8, s4, s3
        bnz  s8, p1bad
        add  s7, s7, 1
p1bad:  sub  s6, s6, 1
        bnz  s6, p1
        store_32 s7, 0x10(s1)
# ---- phase 2 (expect PROTECTED): double-bit error in line 0x3000, 4200 loads
        li   s2, 0x3000
        li   s3, 0x33333333
        store_32 s3, 4(s2)
        load_32 s4, 4(s2)
        li   s5, 0x05003004
        store_32 s5, 0x204(s1)
        li   s6, 4200
        move s7, s0
p2:     load_32 s4, 4(s2)
        xor  s8, s4, s3
        bnz  s8, p2bad
        add  s7, s7, 1
p2bad:  sub  s6, s6, 1
        bnz  s6, p2
        store_32 s7, 0x14(s1)
# ---- phase 3 (expect RESILIENT): store new value, read it back many times
        li   s2, 0x2000
        li   s3, 0x22222222
        store_32 s3, 0(s2)
        li   s6, 300
        move s7, s0
p3:     load_32 s4, 0(s2)
        xor  s8, s4, s3
        bnz  s8, p3bad
        add  s7, s7, 1
p3bad:  sub  s6, s6, 1
        bnz  s6, p3
        store_32 s7, 0x18(s1)
# ---- phase 4: run 26000 loads (lets the controller step back down), then check both words
        li   s6, 26000
        move s7, s0
p4:     load_32 s4, 0(s2)
        xor  s8, s4, s3
        bnz  s8, p4bad
        add  s7, s7, 1
p4bad:  sub  s6, s6, 1
        bnz  s6, p4
        store_32 s7, 0x1c(s1)
        load_32 s4, 4(s2)
        store_32 s4, 0x20(s1)
        li   s11, 0x600d
        store_32 s11, 0x100(s1)
done:   b done
