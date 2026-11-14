# Smoke test: fetch, ALU, branch, I/O write, data cache, L2 write-back to FRAM.
        li   s1, 0xffff0000        # I/O base
        li   s2, 0x1234
        store_32 s2, 0(s1)         # IOWRITE ffff0000 = 00001234  (proves first fetch + execute)
# loop: sum 1..10 = 55
        move s3, s0
        li   s4, 10
loop:   add  s3, s3, s4
        sub  s4, s4, 1
        bnz  s4, loop
        store_32 s3, 4(s1)         # IOWRITE ffff0004 = 00000037
# memory: write 16 words at 0x1000..0x103c (two cache lines), read back and checksum
        li   s5, 0x1000
        li   s6, 0xa5000000
        li   s7, 16
        move s8, s5
wloop:  store_32 s6, 0(s8)
        add  s6, s6, 1
        add  s8, s8, 4
        sub  s7, s7, 1
        bnz  s7, wloop
        li   s7, 16
        move s8, s5
        move s9, s0
rloop:  load_32 s10, 0(s8)
        add  s9, s9, s10
        add  s8, s8, 4
        sub  s7, s7, 1
        bnz  s7, rloop
        store_32 s9, 8(s1)         # IOWRITE ffff0008 = 16*0xa5000000 + 120 = 0x50000078
        load_32 s10, 0x20(s5)      # word 8 (second line) = 0xa5000008
        store_32 s10, 12(s1)
        load_32 s10, 0x3c(s5)      # word 15 = 0xa500000f
        store_32 s10, 16(s1)
        dflush 0(s5)
        dflush 0x20(s5)
        membar
        li   s11, 0x600d
        store_32 s11, 0x100(s1)    # TEST_DONE
done:   b done
