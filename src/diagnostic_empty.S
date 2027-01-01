/* SPDX-License-Identifier: GPL-3.0-or-later
 * 8MiB diagnostic-only read-only empty guest TLB pair. Called only after
 * the existing exact-8MiB admission. No upper loader allocation.
 */
#include <regdef.h>
.set noreorder
.section keep.data.diagnostic_empty,"ax",@progbits
.align 2
.globl diagnostic_empty_init
.globl diagnostic_empty_fail
diagnostic_empty_init:
    la t0, diagnostic_empty_guard_lo
    la t1, diagnostic_empty_lease_end
1:
    cache 0x15, 0(t0)
    addiu t0, t0, 16
    bne t0, t1, 1b
    nop
    sync
    la t0, empty
    la t1, diagnostic_empty_end
    lui t2, 0x2000
    or t0, t0, t2
    or t1, t1, t2
2:
    sd zero, 0(t0)
    addiu t0, t0, 8
    bne t0, t1, 2b
    nop
    la t0, diagnostic_empty_guard_lo
    la t1, diagnostic_empty_guard_hi
    or t0, t0, t2
    or t1, t1, t2
    li t3, 0x454d5054 // EMPT
    li t4, 8
3:
    sw t3, 0(t0)
    sw t3, 0(t1)
    addiu t0, t0, 4
    addiu t1, t1, 4
    addiu t4, t4, -1
    bnez t4, 3b
    nop
    sync
    la t0, diagnostic_empty_guard_lo
    la t1, diagnostic_empty_guard_hi
    or t0, t0, t2
    or t1, t1, t2
    li t4, 8
4:
    lw t5, 0(t0)
    bne t5, t3, diagnostic_empty_fail
    lw t5, 0(t1)
    bne t5, t3, diagnostic_empty_fail
    addiu t0, t0, 4
    addiu t1, t1, 4
    addiu t4, t4, -1
    bnez t4, 4b
    nop
    la t0, empty
    la t1, diagnostic_empty_end
    or t0, t0, t2
    or t1, t1, t2
5:
    ld t5, 0(t0)
    bnez t5, diagnostic_empty_fail
    addiu t0, t0, 8
    bne t0, t1, 5b
    nop
    jr ra
    li t0, 8 // Preserve remote boot return convention.
diagnostic_empty_fail:
    b diagnostic_empty_fail
    nop
