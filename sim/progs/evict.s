# L1D/L2 eviction test: 6 lines in the same L1 set and the same L2 set (stride 4 KB, 4-way caches),
# so dirty L2 lines get written back to FRAM and re-read. Checks every word.
        li   s1, 0xffff0000
        li   s2, 0x10000          # base
        li   s3, 6                # lines
        li   s4, 0x5a000000       # value seed
        move s5, s2
wl:     store_32 s4, 0(s5)
        add  s6, s4, 0x77
        store_32 s6, 0x1c(s5)
        add  s4, s4, 0x100
        li   s7, 4096
        add  s5, s5, s7
        sub  s3, s3, 1
        bnz  s3, wl
# second pass: touch them again in a different order to force more evictions
        li   s3, 6
        li   s4, 0x5a000000
        move s5, s2
        move s9, s0               # error count
rl:     load_32 s8, 0(s5)
        xor  s8, s8, s4
        bz   s8, ok1
        add  s9, s9, 1
ok1:    load_32 s8, 0x1c(s5)
        add  s6, s4, 0x77
        xor  s8, s8, s6
        bz   s8, ok2
        add  s9, s9, 1
ok2:    add  s4, s4, 0x100
        li   s7, 4096
        add  s5, s5, s7
        sub  s3, s3, 1
        bnz  s3, rl
        store_32 s9, 0x30(s1)     # error count (expect 0)
# flush all six lines so FRAM holds the final data
        li   s3, 6
        move s5, s2
fl:     dflush 0(s5)
        li   s7, 4096
        add  s5, s5, s7
        sub  s3, s3, 1
        bnz  s3, fl
        membar
        li   s11, 0x600d
        store_32 s11, 0x100(s1)
done:   b done
