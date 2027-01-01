/* SPDX-License-Identifier: GPL-3.0-or-later
 * REMOTE diagnostic code-load gate. Built only by the standard REMOTE recipe.
 * Upper payload is cart-resident; never an IPL3 PT_LOAD segment.
 */
#include <regdef.h>

.section .remote_overlay_boot,"ax",@progbits
.set noreorder
.balign 32
.globl remote_overlay_boot
.globl remote_overlay_fail
.globl remote_overlay_ready
remote_overlay_boot:
    // Same exact admission as main, independently fail before upper access.
    lw t0, remote_boot_ram_bytes
    li t1, 0x800000
    bne t0, t1, remote_overlay_fail
    nop
    sync

    // Bounded PI idle check before even reading the fixed cart header.
    lui t0, 0xa460
    mfc0 t1, $9
    li t2, 4687500
1:
    lw t3, 0x10(t0)
    andi t4, t3, 3
    beqz t4, 2f
    andi t4, t3, 4
    mfc0 t3, $9
    subu t3, t3, t1
    sltu t3, t3, t2
    bnez t3, 1b
    nop
    b remote_overlay_fail
    nop
2:
    bnez t4, remote_overlay_fail
    nop
    li t0, 0xb00f0000
    lw t1, 0(t0)
    li t2, 0x5336344f
    bne t1, t2, remote_overlay_fail
    lw t1, 4(t0)
    li t2, 1
    bne t1, t2, remote_overlay_fail
    lw t1, 8(t0)
    li t2, 0x3fc0
    bne t1, t2, remote_overlay_fail
    lw t1, 12(t0)
    lui t2, %hi(remote_overlay_crc)
    addiu t2, t2, %lo(remote_overlay_crc)
    bne t1, t2, remote_overlay_fail
    addiu t0, t0, 16
    li t1, 0xb00f0040
3:
    lw t2, 0(t0)
    bnez t2, remote_overlay_fail
    addiu t0, t0, 4
    bne t0, t1, 3b
    nop

    // Retire old cache ownership; clear only this exact admitted lease.
    li t0, 0x80442000
    li t1, 0x80448000
4:
    cache 0x15, 0(t0)
    sync
    lui t2, 0x2000
    or t2, t2, t0
    sd zero, 0(t2)
    sd zero, 8(t2)
    addiu t0, t0, 16
    bne t0, t1, 4b
    nop
    sync
    li t0, 0xa0442000
    li t1, 0xa0447fe0
    li t2, 0x4f564c31
    li t3, 8
5:
    sw t2, 0(t0)
    sw t2, 0(t1)
    addiu t0, t0, 4
    addiu t1, t1, 4
    addiu t3, t3, -1
    bnez t3, 5b
    nop
    sync

    // Cart->RDRAM, fixed even length and aligned endpoints, no header-derived addresses.
    lui t0, 0xa460
    li t1, 0x00442040
    sw t1, 0(t0)
    li t1, 0x100f0040
    sw t1, 4(t0)
    li t1, 0x3fbf
    sw t1, 12(t0)
    mfc0 t1, $9
    li t2, 4687500
6:
    lw t3, 0x10(t0)
    andi t4, t3, 3
    beqz t4, 7f
    andi t4, t3, 4
    mfc0 t3, $9
    subu t3, t3, t1
    sltu t3, t3, t2
    bnez t3, 6b
    nop
    b remote_overlay_fail
    nop
7:
    bnez t4, remote_overlay_fail
    nop
    sync

    // CRC32/ISO-HDLC over the copied, uncached bytes. Compare against link-time
    // constant, not merely the cart-supplied receipt.
    li t0, 0xa0442040
    li t1, 0xa0446000
    li t2, -1
    li t3, 0xedb88320
8:
    lbu t4, 0(t0)
    xor t2, t2, t4
    li t4, 8
9:
    andi t5, t2, 1
    subu t5, zero, t5
    and t5, t5, t3
    srl t2, t2, 1
    xor t2, t2, t5
    addiu t4, t4, -1
    bnez t4, 9b
    nop
    addiu t0, t0, 1
    bne t0, t1, 8b
    nop
    nor t2, t2, zero
    lui t3, %hi(remote_overlay_crc)
    addiu t3, t3, %lo(remote_overlay_crc)
    bne t2, t3, remote_overlay_fail
    nop

    li t0, 0xa0442000
    li t1, 0xa0447fe0
    li t2, 0x4f564c31
    li t3, 8
10:
    lw t4, 0(t0)
    bne t4, t2, remote_overlay_fail
    lw t4, 0(t1)
    bne t4, t2, remote_overlay_fail
    addiu t0, t0, 4
    addiu t1, t1, 4
    addiu t3, t3, -1
    bnez t3, 10b
    nop

    // No dirty D-cache lines can survive the pre-DMA retirement. Invalidate
    // any stale cached instruction lines before the first upper execution.
    li t0, 0x80442040
    li t1, 0x80446000
11:
    cache 0x10, 0(t0)
    addiu t0, t0, 32
    bne t0, t1, 11b
    nop
    sync
    li t0, 0x4f564c31
    sw t0, remote_overlay_ready
    sync
    j diagnostic_empty_init // Tail call after admitted overlay validation.
    nop

remote_overlay_fail:
    // IV/VI/guest execution still disabled; never enter an uncertified overlay.
    b remote_overlay_fail
    nop
.balign 4
remote_overlay_ready:
    .word 0
