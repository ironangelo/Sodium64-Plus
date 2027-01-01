#include "defines.h"
.set noreorder
// Private work in progress. Exact split of low priority additive objects
// from opaque, higher priority objects, only with a high-only BG3.
.pushsection keep.data.zzzzzzzzzzzz_objadd,"ax",@progbits
.balign 4
.globl objadd_install,objadd_commit,objadd_reject
objadd_install:
    li t0,-5
    and t0,t0,t5
    bnez t0,objadd_reject
    nop
    lw t1,sect_queues(t5)
    lbu t0,56(t1)
    bne t0,0x30,covered_fulladd_guard
    nop
    lbu t0,queue_id
    xori t0,t0,4
    bne t0,t5,objadd_reject
    nop
    lbu t0,frame_done
    bnez t0,objadd_reject
    nop
    lbu t0,vblank_line
    bne t0,225,objadd_reject
    nop
    lbu t0,fb_border
    bne t0,8,objadd_reject
    nop
    lbu t0,brightness
    bne t0,16,objadd_reject
    nop
    lbu t0,hcomp_cgram_event_overflow
    bnez t0,objadd_reject
    nop
    lhu a1,hcomp_cgram_event_count
    bne a1,2,objadd_reject
    nop
    lw a2,suffix_submit_end
    subu t0,a2,t1
    sll v0,a1,6
    bne t0,v0,objadd_reject
    addiu a2,a2,-128
    lw t3,hcomp_cgram_event_queues(t5)
    sll t0,a1,2
    addu t0,t3,t0
    lw v0,hcomp_cgram_event_ptr
    bne t0,v0,objadd_reject
    nop
    // Two typed markers only, raw fixed operand equals submitted
    // full-brightness clear. The open descriptor is never displayed.
    lhu a3,38(t1)
    ori v1,a3,1
    sll v1,v1,16
    ori v1,v1,0x8000
1:
    lw t0,0(t3)
    bne t0,v1,objadd_reject
    addiu t3,t3,4
    bne t3,v0,1b
    nop
    lbu t0,62(t1)
    bne t0,0x40,objadd_reject
    lbu t0,63(a2)
    bne t0,224,objadd_reject
    lbu t0,127(a2)
    bnez t0,objadd_reject
    move t2,t1
    lbu a3,44(t1)
    move t7,zero
2:
    lhu t0,36(t2)
    bnez t0,objadd_reject
    lhu t0,40(t2)
    bnez t0,objadd_reject
    lw t0,52(t2)
    ori t0,t0,1
    bne t0,3,objadd_reject
    lw t0,56(t2)
    li v0,0x30021502
    bne t0,v0,objadd_reject
    lhu t0,60(t2)
    bne t0,0x1508,objadd_reject
    lbu t0,50(t2)
    andi t0,t0,0xe0
    bnez t0,objadd_reject
    lbu t0,44(t2)
    bne t0,a3,objadd_reject
    lhu t0,4(t2)
    bnez t0,objadd_reject
    lhu t0,12(t2)
    sltiu t0,t0,31
    beqz t0,objadd_reject
    lbu t0,63(t2)
    beq t2,t1,3f
    sltu v0,t7,t0
    beqz v0,objadd_reject
    lbu v0,62(t2)
    bnez v0,objadd_reject
    nop
3:
    move t7,t0
    bne t2,a2,2b
    addiu t2,t2,64
    // OAM is stored as y,x,attribute,character. Only 8x8 and 16x16.
    // Priority one must blend. Priority zero is allowed only below
    // the last priority-one box, so that reversing them cannot matter.
    lw t3,oam_queues(t5)
    addiu a1,t3,512
    li v0,-1
    li v1,256
4:
    lw t0,0(t3)
    addiu t3,t3,4
    srl t7,t0,24
    addiu t2,t7,-224
    sltiu t2,t2,17
    bnez t2,7f
    andi t0,t0,0x3800
    beq t0,0x1800,5f
    andi t2,t0,0x800
    bnez t2,objadd_reject
    nop
    bnez t0,7f
    sltu t2,t7,v1
    beqz t2,7f
    sltiu t2,t7,241
    beqz t2,objadd_reject
    nop
    b 7f
    move v1,t7
5:
    sltu t2,t7,v0
    bgez v0,6f
    nop
    move t2,zero
6:
    bnez t2,7f
    nop
    move v0,t7
7:
    bne t3,a1,4b
    nop
    bltz v0,objadd_reject
    addiu t0,v0,16
    sltu t0,v1,t0
    bnez t0,objadd_reject
    nop
    // BG3 within its first 32x32 page. Require high priority for every
    // cell so its low pass cannot replace any summand.
    andi a3,a3,0x7c
    sll a3,a3,9
    la t3,vram
    addu t3,t3,a3
    addiu a1,t3,2048
    dli v1,0x2000200020002000
8:
    ld t0,0(t3)
    ld t2,8(t3)
    and t0,t0,t2
    and t0,t0,v1
    bne t0,v1,objadd_reject
    addiu t3,t3,16
    bne t3,a1,8b
    nop
objadd_commit:
    // One span. Render main against black; absent BG2 texels must
    // contribute the original fixed color, not another copy of main.
    lhu a3,38(t1)
    sh zero,38(t1)
    andi t0,a3,0xf800
    sll t0,t0,16
    andi t2,a3,0x07c0
    sll t2,t2,13
    or t0,t0,t2
    andi t2,a3,0x003e
    sll t2,t2,10
    or t0,t0,t2
    ori t0,t0,255
    lui t3,0xa400
    sw t0,0xF04(t3)
    li t0,0x17
    sb t0,57(t1)
    sb zero,58(t1)
    sb zero,59(t1)
    sb zero,60(t1)

    lui t3,0xa400
    la t7,rsp_clip_text_start
    sw t7,0xF40(t3)
    // OBJ1, aux clear, BG2 low/high, saturated sum, then all opaque
    // layers. BG3 low primes its high pass and has no visible pixels.
    li t0,0x81c0d8f0
    sw t0,LAYER_CHART+128(t3)
    li t0,0x0949ff06
    sw t0,LAYER_CHART+132(t3)
    li t0,0x80088248
    sw t0,LAYER_CHART+136(t3)
    lui t0,0x8346
    sw t0,LAYER_CHART+140(t3)
    j update_menu
    nop
objadd_reject:
    j sharedhalf_install
    nop
.popsection




// Uniform covered full-add. Generic exact subset of Mode1 high-priority:
// eligible main BG1, sub BG2, transparent BG3, visible OBJ priority3 exempt.
// No fixed operand, half/subtract, window, partial brightness or midframe
// palette alterations. No title, ROM, palette-value or specific tile IDs.
// Called on original objadd CGADSUB mismatch: t0=CGADSUB; t1=next
// descriptor; t5 is already a valid queue selector. Preserve a0,t4,t5,t6.
// No writes before every predicate passes. Rejected configurations return
// to the exact previous shared-half/fallback chain.
.pushsection .covered_fulladd_hot,"ax",@progbits
.balign 4
.globl covered_fulladd_guard,covered_fulladd_commit,sharedhalf_install
covered_fulladd_guard:
    bne t0,3,sharedhalf_install
    nop
    lw t0,56(t1)
    li t2,0x03021500
    bne t0,t2,sharedhalf_install
    lhu t0,60(t1)
    bne t0,8,sharedhalf_install
    lhu t0,62(t1)
    bne t0,0x40e0,sharedhalf_install
    lw t0,36(t1)
    bnez t0,sharedhalf_install
    lw t0,52(t1)
    bne t0,2,sharedhalf_install
    lbu t0,50(t1)
    andi t0,t0,0xe0
    bnez t0,sharedhalf_install
    lhu t0,18(t1)
    andi t0,t0,0x8000
    bnez t0,sharedhalf_install
    lui t3,%hi(queue_id)
    // Exact next producer ownership after previous SP halted; this is
    // the same lease/marker extent guarded by other special compositors.
    lbu t0,%lo(queue_id)(t3)
    xori t0,t0,4
    bne t0,t5,sharedhalf_install
    lbu t0,%lo(frame_done)(t3)
    bnez t0,sharedhalf_install
    lbu t0,%lo(vblank_line)(t3)
    bne t0,225,sharedhalf_install
    lbu t0,%lo(fb_border)(t3)
    bne t0,8,sharedhalf_install
    lbu t0,%lo(brightness)(t3)
    bne t0,16,sharedhalf_install
    lbu t0,%lo(hcomp_cgram_event_overflow)(t3)
    bnez t0,sharedhalf_install
    lhu t0,%lo(hcomp_cgram_event_count)(t3)
    bne t0,2,sharedhalf_install
    lw t0,%lo(suffix_submit_end)(t3)
    addiu t2,t1,128
    bne t0,t2,sharedhalf_install
    lbu t0,127(t1)
    bnez t0,sharedhalf_install
    addu t2,t3,t5
    lw v1,%lo(hcomp_cgram_event_queues)(t2)
    lw t0,%lo(hcomp_cgram_event_ptr)(t3)
    addiu t2,v1,8
    bne t0,t2,sharedhalf_install
    lui v0,1
    ori v0,v0,0x8000
    lw t0,0(v1)
    bne t0,v0,sharedhalf_install
    lw t0,4(v1)
    bne t0,v0,sharedhalf_install
    lui t2,%hi(oam_queues)

    // All visible objects are ordinary priority3, drawn after addition.
    // For 8/16px objects y224..240 is invisible under both wrap rules;
    // other non-priority3 boxes are rejected conservatively, even off-X.
    addu t2,t2,t5
    lw t2,%lo(oam_queues)(t2)
    addiu t3,t2,512
covered_fulladd_obj:
    lw t0,0(t2)
    andi t7,t0,0x3000
    beq t7,0x3000,covered_fulladd_obj_next
    srl t0,t0,24
    addiu t0,t0,-224
    sltiu t0,t0,17
    beqz t0,sharedhalf_install
    nop
covered_fulladd_obj_next:
    addiu t2,t2,4
    bne t2,t3,covered_fulladd_obj
    nop

    // BG3 one 32x32 page; all its referenced 2bpp chars must be blank.
    // Ignore map palette, priority and flips: zero pixels are invariant.
    lbu t0,44(t1)
    andi t2,t0,3
    bnez t2,sharedhalf_install
    andi t0,t0,0x7c
    sll t0,t0,9
    la t8,vram
    addu t2,t8,t0
    addiu t3,t2,2048
    lhu t0,16(t1)
    srl t0,t0,8
    andi t0,t0,7
    sll a3,t0,13
    li t9,-1
covered_fulladd_bg3:
    lhu t0,0(t2)
    andi t0,t0,0x3ff
    beq t0,t9,covered_fulladd_bg3_next
    sll t7,t0,4
    move t9,t0
    addu t7,t7,a3
    andi t7,t7,0xffff
    addu t7,t7,t8
    ld t0,0(t7)
    ld t7,8(t7)
    or t0,t0,t7
    bnez t0,sharedhalf_install
    nop
covered_fulladd_bg3_next:
    addiu t2,t2,2
    bne t2,t3,covered_fulladd_bg3
    nop

    // 8x8 tiles, horizontally unscrolled, tile-aligned vertical offsets,
    // no vertical extra map page. First 32 columns of either width are
    // visible. RSP adds +1 vertically: 29 rows, including clipped edges.
    // Every nonblank sub tile must have a wholly opaque corresponding
    // BG1 tile. This proves sub black wherever BG1 has no covered pixel,
    // independently of palette colors, flips or per-tile priority.
    lw t0,0(t1)
    bnez t0,sharedhalf_install
    lw t0,8(t1)
    srl t7,t0,16
    or t2,t7,t0
    andi t2,t2,7
    bnez t2,sharedhalf_install
    andi t7,t7,0xf8
    sll t7,t7,3
    andi t9,t0,0xf8
    sll t9,t9,3
    lbu t0,42(t1)
    andi t2,t0,2
    bnez t2,sharedhalf_install
    andi t0,t0,0x7c
    sll t0,t0,9
    addu v1,t8,t0
    lbu t0,43(t1)
    andi t2,t0,2
    bnez t2,sharedhalf_install
    andi t0,t0,0x7c
    sll t0,t0,9
    addu v0,t8,t0
    lhu t0,16(t1)
    andi a1,t0,7
    sll a1,a1,13
    srl t0,t0,4
    andi a2,t0,7
    sll a2,a2,13
    li a3,29
covered_fulladd_row:
    addu t2,v1,t7
    addu t3,v0,t9
covered_fulladd_cell:
    lhu t0,0(t3)
    andi t0,t0,0x3ff
    sll t0,t0,5
    addu t0,t0,a2
    andi t0,t0,0xffff
    addu t0,t8,t0
    ld t1,0(t0)
    bnez t1,covered_fulladd_bg1
    ld t1,8(t0)
    bnez t1,covered_fulladd_bg1
    ld t1,16(t0)
    bnez t1,covered_fulladd_bg1
    ld t1,24(t0)
    beqz t1,covered_fulladd_cell_next
    nop
covered_fulladd_bg1:
    lhu t0,0(t2)
    andi t0,t0,0x3ff
    sll t0,t0,5
    addu t0,t0,a1
    andi t0,t0,0xffff
    addu t0,t8,t0
    .set push
    .set noat
covered_fulladd_opaque_row:
    lhu t1,0(t0)
    lhu $1,16(t0)
    or t1,t1,$1
    srl $1,t1,8
    or t1,t1,$1
    andi t1,t1,0xff
    xori t1,t1,0xff
    bnez t1,sharedhalf_install
    addiu t0,t0,2
    andi t1,t0,15
    bnez t1,covered_fulladd_opaque_row
    nop
    .set pop
covered_fulladd_cell_next:
    addiu t2,t2,2
    addiu t3,t3,2
    andi t0,t2,63
    andi t1,t8,63
    bne t0,t1,covered_fulladd_cell
    nop
    addiu t7,t7,64
    andi t7,t7,0x7c0
    addiu t9,t9,64
    andi t9,t9,0x7c0
    addiu a3,a3,-1
    bnez a3,covered_fulladd_row
    lui t1,%hi(sect_queues)
covered_fulladd_commit:
    // BG3 blank, BG1 opaque wherever BG2 nonblank, OBJ3 exempt. Use
    // normal backdrop unchanged; setting math-backdrop in this private
    // descriptor is equivalent because aux is black at uncovered pixels.
    // It bypasses the sentinel-to-black behavior in existing sum_start.
    addu t1,t1,t5
    lw t1,%lo(sect_queues)(t1)
    li t0,0x23
    sb t0,56(t1)
    li t0,0x17
    sb t0,57(t1)
    sb zero,58(t1)
    lui t3,0xa400
    la t0,rsp_clip_text_start
    sw t0,0xF40(t3)
    li t0,255
    sw t0,0xF04(t3)
    // BG3 low/high (both proved blank), BG1 low/high, auxiliary setup,
    // BG2 low/high, disabled BG4 padding; FF sum with existing bounded
    // continuation (dummy BG4), then exempt OBJ3 and terminator.
    li t0,0x06460848
    sw t0,LAYER_CHART+128(t3)
    li t0,0xC0D8F007
    sw t0,LAYER_CHART+132(t3)
    li t0,0x09490747
    sw t0,LAYER_CHART+136(t3)
    li t0,0xFF830000
    sw t0,LAYER_CHART+140(t3)
    j update_menu
    nop
.popsection
