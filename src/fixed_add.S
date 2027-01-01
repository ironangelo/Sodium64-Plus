// SPDX-License-Identifier: GPL-3.0-or-later
// Cold extension after all existing objects. Caller already proved brightness
// 16, nonzero SUB_COLOR, no overflow, and exact event/descriptor count.
#include "defines.h"
.set noreorder
.pushsection keep.data.fixed_add,"ax",@progbits
.balign 4
.globl fixed_add_dispatch, fixed_add_commit, fixed_add_end
fixed_add_dispatch:
    lbu t0,56(t1)
    andi t0,t0,0xe0
    beq t0,0x20,1f
    andi t0,a1,255
    j fixed_legacy_scroll
    nop
1:
    lw t0,56(t1)
    andi t2,t0,0xf8ff // TM only BG1..3, TSW=0
    bnez t2,9f
    lbu t2,58(t1)
    beqz t2,9f
    srl t0,t0,24
    and t0,t0,t2
    bne t0,t2,9f // all participating main BGs eligible
    lbu t0,57(t1)
    bnez t0,9f // TS=0
    lbu t0,55(t1)
    bnez t0,9f // no color windows, clip, direct color or subscreen
    lhu t0,40(t1)
    bnez t0,9f // black backdrop + fixed already handled by RSP
    lhu t0,60(t1)
    beq t0,1,2f // TMW off, Mode 1 either priority
    nop
    bne t0,8,9f
    nop
2:
    lhu t0,62(t1)
    bne t0,0x40e0,9f // OAM only, one span [0,224)
    addiu t2,t1,64
    bne t2,a0,9f
    addiu t2,a0,64
    lui t7,%hi(suffix_submit_end)
    lw t0,%lo(suffix_submit_end)(t7)
    bne t0,t2,9f
    lbu t0,%lo(vblank_line)(t7)
    bne t0,225,9f
    lbu t0,%lo(frame_done)(t7)
    bnez t0,9f
    lbu t0,%lo(fb_border)(t7)
    bne t0,8,9f
    andi t0,t6,1
    bnez t0,9f
    lbu t0,%lo(queue_id)(t7)
    xori t0,t0,4
    bne t0,t5,9f
    addu t2,t7,t5
    lw t0,%lo(pal_epoch_owner)(t7)
    bne t0,t2,9f
    lw t0,%lo(pal_epoch_flags)(t2)
    addiu t0,t0,-3
    sltiu t0,t0,2
    beqz t0,9f
    addu t3,t7,t5
    lw t3,%lo(hcomp_cgram_event_queues)(t3)
    lw t0,%lo(hcomp_cgram_event_ptr)(t7)
    addiu t2,t3,8
    bne t0,t2,9f
    ori t2,t6,1
    sll t2,t2,16
    ori t2,t2,0x8000
    lw t0,0(t3)
    bne t0,t2,9f
    lw t0,4(t3)
    bne t0,t2,9f
    srl a0,t6,11
fixed_add_commit:
    srl a1,t6,6
    andi a1,a1,31
    srl v0,t6,1
    andi v0,v0,31
    lui t7,%hi(cgram)
    addiu t7,t7,%lo(cgram)
    li t6,510
3:
    addu t1,t7,t6
    lhu t1,0(t1)
    andi t0,t1,31
    srl t2,t1,5
    andi t2,t2,31
    srl t3,t1,10
    sltiu t1,t6,256
    beqz t1,7f
    andi t3,t3,31
    addu t0,t0,a0
    addu t2,t2,a1
    addu t3,t3,v0
    sltiu t1,t0,32
    bnez t1,4f
    sltiu t1,t2,32
    li t0,31
4:
    bnez t1,5f
    sltiu t1,t3,32
    li t2,31
5:
    bnez t1,7f
    nop
    li t3,31
7:
    sll t0,t0,11
    sll t2,t2,6
    sll t3,t3,1
    or t2,t2,t0
    or t2,t2,t3
    ori t2,t2,1
    sll t3,t2,16
    or t2,t2,t3
    sw t2,0(v1)
    sw t2,4(v1)
    addiu t6,t6,-2
    bnez t6,3b
    addiu v1,v1,-8
    j palette_ready
    nop
9:
    j fixed_done
    nop
fixed_add_end:
.popsection
