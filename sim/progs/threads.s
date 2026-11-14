# Multithread test: thread 0 resumes threads 1-7 (CR 21). Every thread writes 0x1000+id to I/O 0x40+4*id.
        li   s1, 0xffff0000
        getcr s2, 0               # thread id
        bnz  s2, worker
        li   s3, 0xfe
        setcr s3, 21              # resume threads 1-7
worker: shl  s4, s2, 2
        add  s4, s4, s1
        add  s5, s2, 0x1000
        store_32 s5, 0x40(s4)
        bnz  s2, park
        li   s6, 3000             # thread 0 waits, then ends the test
wait:   sub  s6, s6, 1
        bnz  s6, wait
        li   s11, 0x600d
        store_32 s11, 0x100(s1)
park:   b park
