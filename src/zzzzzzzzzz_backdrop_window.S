#include "defines.h"
.set noreorder
// Exact, guarded legacy fallback correction. No guest registers, CGRAM or
// raw events are changed. Descriptor edits occur only after all specialized
// color-math/clip admissions have rejected and the previous SP retired.
.pushsection keep.data.zzzzzzzzzz_backdrop_window,"ax",@progbits
.balign 4
.globl backdrop_window_fallback,backdrop_window_finish
backdrop_window_fallback:
    bnez v1, backdrop_window_finish // clip_submit accepted: leave untouched
    nop
    lbu t0,queue_id
    xori t0,t0,4
    bne t0,t5,backdrop_window_finish
    nop
    lw t1,sect_queues(t5)
    lw t2,suffix_submit_end
    subu t0,t2,t1
    addiu t7,t0,-128
    sltiu t7,t7,0x5000-127 // >=128 bytes; complete queue capacity
    beqz t7,backdrop_window_finish
    andi t0,t0,63
    bnez t0,backdrop_window_finish
    addiu t2,t2,-SECTION_SIZE // extra open descriptor is not rendered
    lbu t0,-1(t2)
    bne t0,224,backdrop_window_finish
    move t3,t1
    // Reject deferral/forced blank, mixed modes and overscan, preserving
    // row ownership. Only Mode1, including BG3-high variant.
    lbu t0,vblank_line
    bne t0,225,backdrop_window_finish
    nop
backdrop_window_scan:
    lbu t0,61(t3)
    beq t0,1,backdrop_window_scan_mode
    nop
    bne t0,8,backdrop_window_finish
    nop
backdrop_window_scan_mode:
    lbu t0,62(t3)
    andi t0,t0,0xbf // only OAM snapshot bit40 is allowed
    bnez t0,backdrop_window_finish
    addiu t3,t3,SECTION_SIZE
    bne t3,t2,backdrop_window_scan
    nop
backdrop_window_loop:
    // Existing fallback uses SUB_COLOR itself as precomposed backdrop.
    // Correct only fixed-color subtraction whose true result is proven black.
    // Upper window clip absent; CGWSEL bit1=0, bit0 direct color off.
    lbu t0,55(t1)
    andi t3,t0,0xc3
    bnez t3,background_clip_try
    andi t3,t0,0x30
    beq t3,0x30,background_clip_try // all math disabled
    nop
    lbu t3,56(t1)
    andi t3,t3,0xe0
    bne t3,0xa0,background_clip_try // subtract, backdrop, no half
    nop
    lhu t3,40(t1)
    beqz t3,background_zero_commit // actual output cannot exceed black
    nop
    lbu t0,brightness
    bne t0,16,background_clip_try
    nop
    // Raw fixed marker and per-section brightness are not guaranteed by
    // final brightness: only admit the maximal converted white operand;
    // this necessarily represents full brightness and fixed RGB31.
    lhu t0,38(t1)
    bne t0,0xfffe,background_clip_try
    nop
background_zero_commit:
    // Alpha/unused low bit is ignored by RDP fill RGB extraction, but
    // prevents the legacy nonzero-operand branch from skipping black math.
    li t0,1
    sh t0,38(t1)
    b backdrop_window_next
    nop
background_clip_try:
    // No active color math; only explicit clip-to-black of one W1.
    // With fixed operand and TS subset TM, only main layers can render.
    lbu t0,55(t1)
    andi t3,t0,0xcf
    beq t3,0x80,background_clip_selected
    nop
    bne t3,0x40,backdrop_window_next
    li v0,1 // complement clip selection for mode40
    b background_clip_select
    nop
background_clip_selected:
    move v0,zero
background_clip_select:
    lbu t0,56(t1)
    andi t0,t0,0x3f
    bnez t0,backdrop_window_next
    nop
    lbu t0,52(t1)
    srl t3,t0,4
    andi a1,t3,0xe
    bne a1,2,backdrop_window_next // enabled W1 only, normal or inverted
    xor t3,t3,v0
    lbu a1,58(t1) // TM
    lbu a2,57(t1) // TS
    and t0,a1,a2
    bne t0,a2,backdrop_window_next
    nop
    andi t0,a1,0xe0
    bnez t0,backdrop_window_next
    nop
    // Existing main masks may be absent or identical W1. Reject any
    // conflicting enabled mask rather than overwrite the intersection.
    lbu a2,60(t1) // TMW
    and a2,a2,a1
    lhu v0,36(t1) // BG selectors
    li a3,4
background_clip_bg_loop:
    andi t0,a2,1
    beqz t0,background_clip_bg_next
    andi t0,v0,15
    andi v1,t0,0xa
    beqz v1,background_clip_bg_next // no window enabled
    nop
    bne t0,t3,backdrop_window_next
    nop
background_clip_bg_next:
    srl v0,v0,4
    srl a2,a2,1
    addiu a3,a3,-1
    bnez a3,background_clip_bg_loop
    nop
    andi t0,a2,1
    beqz t0,background_clip_commit
    lbu t0,52(t1)
    andi t0,t0,15
    andi v0,t0,0xa
    beqz v0,background_clip_commit
    nop
    bne t0,t3,backdrop_window_next
    nop
background_clip_commit:
    // Move the proven clip region into existing per-layer window masks.
    // No active math: suppress all main pixels in that region, then use
    // the existing backdrop math window path to fill it exact opaque black.
    sll t0,t3,4
    or t0,t0,t3
    sb t0,52(t1)
    sll t3,t0,8
    or t3,t3,t0
    sh t3,36(t1)
    sb zero,53(t1)
    sb zero,54(t1)
    sb a1,59(t1)
    sb a1,60(t1)
    li t0,0x10
    sb t0,55(t1)
    li t0,0x20
    sb t0,56(t1)
    li t0,1
    sh t0,38(t1)
backdrop_window_next:
    addiu t1,t1,SECTION_SIZE
    bne t1,t2,backdrop_window_loop
    nop
backdrop_window_finish:
    j update_menu
    nop
.popsection
