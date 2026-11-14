# Vector and FP pipeline test (8 lanes; FP/multiply use 4 physical lanes folded over 2 subcycles).
# Results go out as a stream of I/O writes to 0x60; the checker compares them.
        li   s1, 0xffff0000
        li   s2, 0x4000
        li   s3, 8
        li   s4, 1
        move s5, s2
init:   store_32 s4, 0(s5)        # word k = 3k+1
        add  s4, s4, 3
        add  s5, s5, 4
        sub  s3, s3, 1
        bnz  s3, init
        load_v v1, 0(s2)          # v1 = {1,4,7,...,22}
        vadd v2, v1, 10           # +10 (vector-immediate)
        vadd v3, v1, v2           # 2x+10 (vector-vector)
        vmull v4, v1, v1          # x*x (multiplier, FP pipe)
        itof v5, v1
        fmul v6, v5, v5           # float x*x
        fadd v7, v6, v5           # float x*x + x
        ftoi v8, v7
        li   s6, 5
        vadd v9, v1, s6           # vector + scalar
        store_v v2, 0x100(s2)
        store_v v3, 0x120(s2)
        store_v v4, 0x140(s2)
        store_v v8, 0x160(s2)
        store_v v9, 0x180(s2)
        li   s3, 40               # 5 buffers x 8 words
        li   s5, 0x4100
out:    load_32 s7, 0(s5)
        store_32 s7, 0x60(s1)
        add  s5, s5, 4
        sub  s3, s3, 1
        bnz  s3, out
        move s8, s0               # getlane for lanes 0..7 of v1
        li   s3, 8
gl:     getlane s7, v1, s8
        store_32 s7, 0x64(s1)
        add  s8, s8, 1
        sub  s3, s3, 1
        bnz  s3, gl
        li   s11, 0x600d
        store_32 s11, 0x100(s1)
done:   b done
