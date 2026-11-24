# TMR test for the adaptive mode controller.
# The TB upsets one copy of the controller on I/O writes to 0x20c:
#   data[9:8] = copy, data[7:4] = target (0 mode register, 1 healthy-window counter), data[2:0] = bit.
# Phase A (NORMAL): upset three different copies. The voted mode must stay NORMAL (no MODE_REQ),
#   every copy must resync, and all 6000 loads must be correct. Result: IO 0x10.
# Phase B: a real single-bit L1D error moves the core to PROTECTED. While it is in PROTECTED,
#   upset one copy's healthy-window counter. The core must still return to NORMAL after
#   three clean windows. Result: IO 0x14 (loads correct after the error).
        li   s1, 0xffff0000
        li   s2, 0x2000
        li   s3, 0x11111111
        store_32 s3, 0(s2)
        store_32 s3, 4(s2)
        load_32 s4, 4(s2)
# ---- phase A
        li   s5, 0x00000000          # copy 0, mode register, bit 0 (that copy reads PROTECTED)
        store_32 s5, 0x20c(s1)
        li   s5, 0x00000201          # copy 2, mode register, bit 1 (that copy reads RESILIENT)
        store_32 s5, 0x20c(s1)
        li   s5, 0x00000110          # copy 1, healthy-window counter, bit 0
        store_32 s5, 0x20c(s1)
        li   s6, 6000
        move s7, s0
pa:     load_32 s4, 4(s2)
        xor  s8, s4, s3
        bnz  s8, pabad
        add  s7, s7, 1
pabad:  sub  s6, s6, 1
        bnz  s6, pa
        store_32 s7, 0x10(s1)
# ---- phase B
        li   s5, 0x03002004          # single-bit L1D error in 0x2004
        store_32 s5, 0x200(s1)
        li   s6, 5000
pb1:    load_32 s4, 4(s2)
        sub  s6, s6, 1
        bnz  s6, pb1
        li   s5, 0x00000012          # copy 0, healthy-window counter, bit 2 (now in PROTECTED)
        store_32 s5, 0x20c(s1)
        li   s6, 20000
        move s7, s0
pb2:    load_32 s4, 4(s2)
        xor  s8, s4, s3
        bnz  s8, pbbad
        add  s7, s7, 1
pbbad:  sub  s6, s6, 1
        bnz  s6, pb2
        store_32 s7, 0x14(s1)
        li   s11, 0x600d
        store_32 s11, 0x100(s1)
done:   b done
