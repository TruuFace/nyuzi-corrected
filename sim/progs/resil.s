# RESILIENT test (Austin's design): entry flush, loads from FRAM, write-through, L2 probe and repair.
# Results: IO 0x10 value of 0x5800 read in RESILIENT, 0x14 good count of 200 loads after the L2 copy
# is corrupted, 0x18 value of 0x5820 after the write-through store, 0x1c good count of the 12000-load
# step-down run, 0x20 value of 0x5800 read after leaving RESILIENT (from the repaired L2 copy).
# The TB dumps FRAM 0x5800..0x5823 at the end: 0x5800 must hold 0xa1a1a1a1 (flushed on entry)
# and 0x5820 must hold 0xc3c3c3c3 (written through).
        li   s1, 0xffff0000
# ---- setup (NORMAL): dirty line in the L2 that FRAM does not have yet
        li   s9, 0x5800
        li   s10, 0xa1a1a1a1
        store_32 s10, 0(s9)
        li   s2, 0x2000
        li   s3, 0x11111111
        store_32 s3, 4(s2)
        load_32 s4, 4(s2)
# ---- NORMAL -> PROTECTED: single-bit error, 5000 loads
        li   s5, 0x03002004
        store_32 s5, 0x200(s1)
        li   s6, 5000
e1:     load_32 s4, 4(s2)
        sub  s6, s6, 1
        bnz  s6, e1
# ---- PROTECTED -> RESILIENT: double-bit error, 4200 loads
        li   s2, 0x3000
        li   s3, 0x33333333
        store_32 s3, 4(s2)
        load_32 s4, 4(s2)
        li   s5, 0x05003004
        store_32 s5, 0x204(s1)
        li   s6, 4200
e2:     load_32 s4, 4(s2)
        sub  s6, s6, 1
        bnz  s6, e2
# ---- in RESILIENT: the dirty line must have been flushed to FRAM and is now read from FRAM
        load_32 s4, 0(s9)
        store_32 s4, 0x10(s1)
# ---- corrupt the L2 copy of 0x5800; loads still return the FRAM value, the probe flags it
        store_32 s9, 0x208(s1)
        li   s6, 200
        move s7, s0
r1:     load_32 s4, 0(s9)
        xor  s8, s4, s10
        bnz  s8, r1bad
        add  s7, s7, 1
r1bad:  sub  s6, s6, 1
        bnz  s6, r1
        store_32 s7, 0x14(s1)
# ---- write-through: a store in RESILIENT goes straight to FRAM
        li   s3, 0xc3c3c3c3
        store_32 s3, 0x20(s9)
        load_32 s4, 0x20(s9)
        store_32 s4, 0x18(s1)
# ---- 12000 loads: two clean probe windows, then RESILIENT steps down to PROTECTED
        li   s6, 12000
        move s7, s0
r2:     load_32 s4, 0(s9)
        xor  s8, s4, s10
        bnz  s8, r2bad
        add  s7, s7, 1
r2bad:  sub  s6, s6, 1
        bnz  s6, r2
        store_32 s7, 0x1c(s1)
        load_32 s4, 0(s9)
        store_32 s4, 0x20(s1)
        li   s11, 0x600d
        store_32 s11, 0x100(s1)
done:   b done
