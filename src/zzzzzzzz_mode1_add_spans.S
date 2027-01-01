#include "defines.h"
.set noreorder
// Mode 1 normal priority: independently render main BG1/BG3 and add
// subscreen BG2 in just the admitted raster spans. No layer/window/math
// policy changes outside this narrow all-layer/full-add configuration.
// Called after halted RSP. Preserve t4,t5,t6,a0; every reject read-only.
.pushsection keep.data.zzzzzzzz_mode1_add_spans,"ax",@progbits
.balign 4
.globl mode1_add_spans,mode1_add_spans_commit,mode1_add_spans_reject
mode1_add_spans:
    beqz t5,1f
    nop
    bne t5,4,mode1_add_spans_reject
    nop
1:
    lbu t0,queue_id
    xori t0,t0,4
    bne t0,t5,mode1_add_spans_reject
    nop
    lw t1,sect_queues(t5)
    lbu t0,61(t1)
    bne t0,1,mode1_add_spans_reject
    nop
    lbu t0,frame_done
    bnez t0,mode1_add_spans_reject
    nop
    lbu t0,vblank_line
    bne t0,225,mode1_add_spans_reject
    nop
    lbu t0,fb_border
    bne t0,8,mode1_add_spans_reject
    nop
    lbu t0,brightness
    bne t0,16,mode1_add_spans_reject
    nop
    lbu t0,hcomp_cgram_event_overflow
    bnez t0,mode1_add_spans_reject
    nop
    lhu a1,hcomp_cgram_event_count
    addiu t0,a1,-3
    sltiu t0,t0,224
    beqz t0,mode1_add_spans_reject
    nop
    lw a2,suffix_submit_end
    subu t0,a2,t1
    sll v0,a1,6
    bne t0,v0,mode1_add_spans_reject
    nop
    lw t3,hcomp_cgram_event_queues(t5)
    sll t0,a1,2
    addu t0,t3,t0
    lw v0,hcomp_cgram_event_ptr
    bne t0,v0,mode1_add_spans_reject
    addiu a2,a2,-2*SECTION_SIZE
    lbu t0,62(t1)
    bne t0,0x40,mode1_add_spans_reject
    nop
    lhu t0,62(a2)
    bne t0,224,mode1_add_spans_reject
    nop
    lbu t0,127(a2)
    bnez t0,mode1_add_spans_reject
    nop
    // Marker-only stream and raw fixed operand zero, even if palette0 nonzero.
    li v1,0x00018000
2:
    lw t0,0(t3)
    bne t0,v1,mode1_add_spans_reject
    addiu t3,t3,4
    bne t3,v0,2b
    nop
    move t2,t1
    move t7,zero // previous closed row
    move a1,zero // count active spans (keep bounded)
3:
    lw t0,36(t2) // no BG windows, sub color zero
    bnez t0,mode1_add_spans_reject
    nop
    lw t0,52(t2)
    bne t0,2,mode1_add_spans_reject // CGWSEL02 exactly
    nop
    lhu t0,60(t2)
    bne t0,1,mode1_add_spans_reject // TMW00 and normal Mode1, 8x8
    nop
    lw t0,56(t2)
    li v0,0x25000500
    beq t0,v0,4f
    nop
    li v0,0x25020500
    bne t0,v0,mode1_add_spans_reject
    nop
    lbu t0,63(t2) // count visible active spans, not a row-zero marker
    beqz t0,4f
    nop
    addiu a1,a1,1
    sltiu v0,a1,5 // no more than 4 independent additive bands
    beqz v0,mode1_add_spans_reject
    nop
4:
    beq t2,t1,8f
    lbu t0,63(t2)
    lbu v0,62(t2)
    bnez v0,mode1_add_spans_reject
    nop
    b 9f
    nop
8:
    beqz t0,5f // permitted initial zero-height OAM marker
    nop
9:
    sltu v0,t7,t0
    beqz v0,mode1_add_spans_reject
    nop
    sltiu v0,t0,225
    beqz v0,mode1_add_spans_reject
    nop
    move t7,t0
5:
    bne t2,a2,3b
    addiu t2,t2,SECTION_SIZE
    beqz a1,mode1_add_spans_reject
    nop
mode1_add_spans_commit:
    // Retain ordinary Mode1 ordering for the unaffected sections and
    // the initial row-zero OAM marker. Only active sections get chart8.
    move t2,t1
6:
    lbu t0,63(t2)
    beqz t0,7f
    nop
    lbu t0,57(t2)
    beqz t0,7f
    nop
    li t0,7
    sb t0,57(t2)
    sb zero,58(t2)
    li t0,8
    sb t0,61(t2)
7:
    bne t2,a2,6b
    addiu t2,t2,SECTION_SIZE
    lui t3,0xa400
    la t7,rsp_clip_text_start
    sw t7,0xF40(t3)
    // Main BG3 low/high then BG1 low/high (normal priority, no OBJ);
    // switch to/clear auxiliary target, render BG2 both priorities,
    // reuse range-limited saturated sum (prefix 0646). Disabled OBJ
    // tags pad the chart, allowing existing +140 sum IRQ restoration.
    li t0,0x06460848
    sw t0,LAYER_CHART+128(t3)
    li t0,0xC0D8F080
    sw t0,LAYER_CHART+132(t3)
    li t0,0x09498182
    sw t0,LAYER_CHART+136(t3)
    li t0,0xFF000000
    sw t0,LAYER_CHART+140(t3)
    j update_menu
    nop
mode1_add_spans_reject:
    j objadd_install
    nop
.popsection
