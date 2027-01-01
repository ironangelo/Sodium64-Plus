#include "defines.h"
.set noreorder
// Generic ENVX feedback at the sample boundaries represented by this DSP core.
// The real DSP publishes voice registers at staggered sub-sample clocks. This
// preserves a guest-written ENVX byte during the current modeled sample and
// exposes the actual current envelope on later samples. A timer epoch avoids
// any extra work on the ordinary sample path; its wrap clears stale masks.
.pushsection keep.data.zzzzzzzzzz_feedback_envx,"ax",@progbits
.balign 4
.globl feedback_special_read,feedback_envx_write
feedback_special_read:
    .set push
    .set noat
    andi $1, t0, 0xf
    xori $1, $1, 8
    bnez $1, feedback_regular
    nop
    lui v0, %hi(dsp_timer)
    lhu v0, %lo(dsp_timer)(v0)
    lui $1, %hi(feedback_envx_epoch)
    lhu $1, %lo(feedback_envx_epoch)($1)
    bne v0, $1, feedback_live
    nop
    srl v0, t0, 4
    li $1, 1
    sllv $1, $1, v0
    lui v0, %hi(feedback_envx_dirty)
    lbu v0, %lo(feedback_envx_dirty)(v0)
    and v0, v0, $1
    bnez v0, feedback_stored
    nop
feedback_live:
    srl v0, t0, 4
    li $1, 1
    sllv $1, $1, v0
    lui v0, %hi(enabled)
    lbu v0, %lo(enabled)(v0)
    and v0, v0, $1
    beqz v0, feedback_silent
    andi t0, t0, 0x70
    lui v0, %hi(envelopes)
    addu v0, v0, t0
    lhu v0, %lo(envelopes)(v0)
    jr ra
    srl v0, v0, 4
feedback_regular:
    jr ra
    lbu v0, %lo(dsp_regs)(v0)
    .set pop
feedback_silent:
    jr ra
    move v0, zero
feedback_stored:
    lbu v0, dsp_regs(t0)
    jr ra
    nop
feedback_envx_write:
    srl t0, t0, 4
    li t1, 1
    sllv t1, t1, t0
    lhu t0, dsp_timer
    .set push
    .set noat
    lui $1, %hi(feedback_envx_epoch)
    lhu $1, %lo(feedback_envx_epoch)($1)
    beq t0, $1, feedback_same_epoch
    nop
    .set pop
    sh t0, feedback_envx_epoch
    sb t1, feedback_envx_dirty
    jr ra
    nop
feedback_same_epoch:
    lbu t0, feedback_envx_dirty
    or t0, t0, t1
    sb t0, feedback_envx_dirty
    jr ra
    nop
.popsection
