# Mode cost benchmark. Phase A: load-heavy (sum a 1 KB array, 20 passes, fits in the L1D).
# Phase B: ALU-only loop. I/O markers: 0x300/0x304 around A, 0x308/0x30c around B.
        li   s1, 0xffff0000
        li   s2, 0x8000
        li   s3, 256
        move s4, s0
        move s5, s2
init:   store_32 s4, 0(s5)
        add  s4, s4, 1
        add  s5, s5, 4
        sub  s3, s3, 1
        bnz  s3, init
        store_32 s0, 0x300(s1)
        li   s6, 20
        move s7, s0
pass:   li   s3, 256
        move s5, s2
sum:    load_32 s8, 0(s5)
        add  s7, s7, s8
        add  s5, s5, 4
        sub  s3, s3, 1
        bnz  s3, sum
        sub  s6, s6, 1
        bnz  s6, pass
        store_32 s7, 0x304(s1)     # expect 20 * 32640 = 652800 = 0x9f600
        store_32 s0, 0x308(s1)
        li   s3, 5000
        move s9, s0
alu:    add  s9, s9, 3
        xor  s9, s9, 5
        sub  s3, s3, 1
        bnz  s3, alu
        store_32 s9, 0x30c(s1)
        li   s11, 0x600d
        store_32 s11, 0x100(s1)
done:   b done
