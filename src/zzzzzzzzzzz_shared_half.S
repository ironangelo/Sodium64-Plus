#include "defines.h"
.set noreorder
// Private prototype. All guard rejects are read-only; no game IDs.
.pushsection keep.data.zzzzzzzzzzz_shared_half,"ax",@progbits
.balign 4
.globl sharedhalf_install,sharedhalf_commit,sharedhalf_reject
sharedhalf_install:
    beqz t5,1f
    nop
    bne t5,4,sharedhalf_reject
    nop
1:
    lbu t0,queue_id
    xori t0,t0,4
    bne t0,t5,sharedhalf_reject
    nop
    lw t1,sect_queues(t5)
    // Uniform half-add, fixed black, no color window or direct color.
    // Main/sub masks may differ or share arbitrary BG1/BG2/OBJ.
    lbu t0,55(t1)
    bne t0,2,sharedhalf_reject
    nop
    lbu t0,56(t1)
    andi t2,t0,0xe0
    bne t2,0x40,sharedhalf_reject
    nop
    lbu t2,58(t1)
    andi t7,t2,0xe8 // main only BG1/BG2/BG3/OBJ
    bnez t7,sharedhalf_reject
    andi t7,t2,0x13 // all drawable blend-main layers must be eligible
    beqz t7,sharedhalf_reject
    and v0,t0,t7
    bne v0,t7,sharedhalf_reject
    nop
    andi t2,t2,4
    beqz t2,sharedhalf_no_bg3_math
    andi t0,t0,4
    bnez t0,sharedhalf_reject // BG3 can only be exempt, drawn after sum
    nop
sharedhalf_no_bg3_math:
    lbu t0,57(t1)
    andi t2,t0,0xec // sub only BG1/BG2/OBJ; BG3/4 cache is auxiliary
    bnez t2,sharedhalf_reject
    nop
    beqz t0,sharedhalf_reject
    nop
    lbu t0,59(t1)
    bnez t0,sharedhalf_reject
    lbu t0,60(t1)
    bnez t0,sharedhalf_reject
    lbu t0,61(t1)
    beq t0,8,sharedhalf_mode_ok
    nop
    bne t0,1,sharedhalf_reject
    nop
sharedhalf_mode_ok:
    lhu t0,62(t1)
    bne t0,0x40e0,sharedhalf_reject
    nop
    lhu t0,38(t1)
    bnez t0,sharedhalf_reject
    lhu t0,40(t1)
    bnez t0,sharedhalf_reject
    nop
    // WSEL/WLOG are inert with no TMW/TSW and exact CGWSEL02.
    lbu t0,frame_done
    bnez t0,sharedhalf_reject
    nop
    lbu t0,vblank_line
    bne t0,225,sharedhalf_reject
    nop
    lbu t0,fb_border
    bne t0,8,sharedhalf_reject
    nop
    lbu t0,brightness
    bne t0,16,sharedhalf_reject
    nop
    lbu t0,hcomp_cgram_event_overflow
    bnez t0,sharedhalf_reject
    nop
    lhu t0,hcomp_cgram_event_count
    bne t0,2,sharedhalf_reject
    nop
    lw t0,suffix_submit_end
    addiu t2,t1,128
    bne t0,t2,sharedhalf_reject
    nop
    lbu t0,127(t1)
    bnez t0,sharedhalf_reject
    nop
    lw t3,hcomp_cgram_event_queues(t5)
    addiu t0,t3,8
    lw v0,hcomp_cgram_event_ptr
    bne t0,v0,sharedhalf_reject
    nop
    li v1,0x00018000
    lw t0,0(t3)
    bne t0,v1,sharedhalf_reject
    nop
    lw t0,4(t3)
    bne t0,v1,sharedhalf_reject
    nop
    // Every visible OBJ uses one priority and bounded ordinary renderer
    // size/name wrapping. If main OBJ participates, require eligible palettes.
    lbu t0,57(t1)
    lbu t2,58(t1)
    or t0,t0,t2
    andi t0,t0,0x10
    beqz t0,sharedhalf_coverage
    move a2,zero
    lhu t0,18(t1)
    andi t0,t0,0x8000
    bnez t0,sharedhalf_reject
    nop
    lbu t0,50(t1)
    andi t0,t0,0xe0
    bnez t0,sharedhalf_reject
    nop
    lw t3,oam_queues(t5)
    move t7,zero
    move a1,zero // total horizontal tile count
    move a3,zero // visible sprite count
    li a2,-1 // shared visible sprite priority
sharedhalf_obj:
    addu t2,t3,t7
    srl t8,t7,4
    addu t8,t3,t8
    lbu t8,512(t8)
    srl t9,t7,1
    andi t9,t9,6
    srlv t8,t8,t9
    andi v0,t8,2
    sll v0,v0,2
    addiu v0,v0,8
    lbu t0,0(t2)
    sltiu v1,t0,240
    bnez v1,sharedhalf_y
    nop
    addiu t0,t0,-256
sharedhalf_y:
    slti v1,t0,224
    beqz v1,sharedhalf_obj_next
    addu t0,t0,v0
    blez t0,sharedhalf_obj_next
    nop
    lbu t0,1(t2)
    andi t8,t8,1
    sll t8,t8,8
    subu t0,t0,t8
    addu t0,t0,v0
    blez t0,sharedhalf_obj_next
    nop
    // A 16x16 sprite crossing a character/name-bank edge needs
    // wrap semantics not provided by the ordinary renderer.
    beq v0,8,sharedhalf_obj_priority
    lbu t0,3(t2)
    andi v1,t0,15
    beq v1,15,sharedhalf_reject
    nop
    andi v1,t0,0xf0
    beq v1,0xf0,sharedhalf_reject
    nop
sharedhalf_obj_priority:
    lbu t0,2(t2)
    lbu v1,58(t1)
    andi v1,v1,0x10
    beqz v1,sharedhalf_obj_priority_ok
    andi v1,t0,8
    beqz v1,sharedhalf_reject // low OBJ palette is not math eligible
    nop
sharedhalf_obj_priority_ok:
    andi t0,t0,0x30
    bltz a2,sharedhalf_obj_first
    nop
    bne t0,a2,sharedhalf_reject
    nop
    b sharedhalf_obj_count
    nop
sharedhalf_obj_first:
    move a2,t0
sharedhalf_obj_count:
    addiu a3,a3,1
    sltiu t0,a3,33
    beqz t0,sharedhalf_reject
    srl v0,v0,3
    addu a1,a1,v0
    sltiu t0,a1,35
    beqz t0,sharedhalf_reject
    nop
sharedhalf_obj_next:
    addiu t7,t7,4
    bne t7,512,sharedhalf_obj
    nop
    bnez a3,sharedhalf_coverage
    nop
    move a2,zero // empty visible OBJ cache: harmless priority0 token
sharedhalf_coverage:
    // Exempt BG3 can be drawn after composition only when disjoint from
    // visible blend-main. With main OBJ enabled, conservatively require
    // BG3 fully transparent; otherwise union occupied BG1/BG2 columns.
    dsll32 a1,a2,0 // priority upper word, occupied columns lower word
    lbu t0,58(t1)
    andi t2,t0,4
    beqz t2,bounds_done
    nop
    la t3,vram
    andi t0,t0,0x10
    beqz t0,bounds_start_main
    move t8,zero
    dli t0,0xffffffff
    or a1,a1,t0
    b bounds_layer
    li t8,2
bounds_start_main:
bounds_select_layer:
    lbu t0,58(t1)
    li t2,1
    sllv t2,t2,t8
    and t0,t0,t2
    bnez t0,bounds_layer
    nop
    b bounds_next_layer
    nop
bounds_layer:
    sll t0,t8,1
    addu t2,t1,t0
    lhu t0,0(t2)
    andi t0,t0,7
    subu t9,zero,t0 // screen x of visible tile left
.macro visible_column_mask
    sra t0,t9,3
    bgez t0,1f
    nop
    move t0,zero
1:
    li t2,1
    sllv t0,t2,t0
    addiu t7,t9,7
    sra t7,t7,3
    slti t2,t7,32
    bnez t2,2f
    li t2,1
    li t7,31
2:
    sllv t7,t2,t7
    or t7,t7,t0
    dsll32 t7,t7,0
    dsrl32 t7,t7,0
.endm
bounds_col:
    // Skip redundant BG1 columns or BG3 columns already proven disjoint.
    visible_column_mask
    li t0,2
    bne t8,t0,bounds_main_prefilter
    and t0,t7,a1
    beqz t0,bounds_next
    nop
    b bounds_col_init
    nop
bounds_main_prefilter:
    beq t0,t7,bounds_next
    nop
bounds_col_init:
    // Invariant per column: horizontal map offset, map geometry, character
    // base. Compute once, then each row only wraps Y and reads one tile.
    sll t0,t8,1
    addu t0,t1,t0
    lhu t2,0(t0)
    addu t2,t2,t9
    sra t2,t2,3
    lhu t0,8(t0)
    addiu t0,t0,1 // RSP row sampling adds one to VOFS.
    andi t0,t0,7
    subu a3,zero,t0
    addu v0,t1,t8
    lbu v0,42(v0)
    andi v1,v0,1
    sll t0,v1,5
    ori t0,t0,31
    and t2,t2,t0
    srl a2,t2,5
    sll a2,a2,11
    andi t2,t2,31
    sll t2,t2,1
    addu a2,a2,t2
    andi t0,v0,0x7c
    sll t0,t0,9
    addu a2,a2,t0 // horizontal map byte offset
    andi t7,v0,2
    sll t7,t7,4
    ori t7,t7,31
    sll t7,t7,16 // Y tile mask
    sll v1,v1,24
    or t7,t7,v1 // screen row multiplier
    lhu t0,16(t1)
    sll t2,t8,2
    srlv t0,t0,t2
    andi t0,t0,7
    sll t0,t0,13
    or t7,t7,t0 // low word: character base
bounds_check:
    sll t0,t8,1
    addu t0,t1,t0
    lhu t0,8(t0)
    addiu t0,t0,1
    addu t0,t0,a3
    sra t0,t0,3
    srl t2,t7,16
    andi t2,t2,63
    and t0,t0,t2
    srl t2,t0,5
    srl v0,t7,24
    sllv t2,t2,v0
    sll t2,t2,11
    andi t0,t0,31
    sll t0,t0,6
    addu t0,t0,t2
    addu t0,t0,a2
    andi t0,t0,0xffff
    addu t0,t0,t3
    lhu v0,0(t0)
    // Mode1 priority-high BG3-high is above all ordinary main layers.
    // Exempt high tiles may be drawn after composition regardless of
    // overlap; low tiles (and normal-priority Mode1) still require proof.
    bne t8,2,bounds_tile_index
    andi t0,v0,0x2000
    beqz t0,bounds_tile_index
    lbu t0,61(t1)
    beq t0,8,bounds_next_row
    nop
bounds_tile_index:
    andi v0,v0,1023
    andi t0,t7,0xffff
    bne t8,2,bounds_bg1
    nop
    b bounds_char
    sll v0,v0,4
bounds_bg1:
    sll v0,v0,5
bounds_char:
    addu v0,v0,t0
    andi v0,v0,0xffff
    addu v0,v0,t3
    ld t0,0(v0)
    ld t2,8(v0)
    or t0,t0,t2
    beq t8,2,bounds_opaque
    nop
    ld t2,16(v0)
    ld v1,24(v0)
    or t0,t0,t2
    or t0,t0,v1
bounds_opaque:
    beqz t0,bounds_next_row
    nop
    visible_column_mask
    beqz t8,bounds_main
    and t0,t7,a1
    bnez t0,sharedhalf_reject
    nop
    b bounds_next
    nop
bounds_main:
    or a1,a1,t7
    b bounds_next
    nop
bounds_next_row:
    addiu a3,a3,8
    slti t0,a3,224
    bnez t0,bounds_check
    nop
bounds_next:
    addiu t9,t9,8
    slti t0,t9,256
    bnez t0,bounds_col
    nop
bounds_next_layer:
    addiu t8,t8,1
    sltiu t0,t8,3
    bnez t0,bounds_select_layer
    nop
bounds_done:
    dsrl32 a3,a1,0 // retain actual OAM priority for chart
    // Reserve a sentinel absent from every converted color (true opacity).
    // A bounded search; reject rather than change any existing palette.
    lw t3,pal_queues(t5)
    addiu a1,t3,2048
    li a2,0xF83F
    li v1,257
sentinel_pick:
    move t2,t3
sentinel_scan:
    lhu t0,0(t2)
    beq t0,a2,sentinel_busy
    addiu t2,t2,8
    bne t2,a1,sentinel_scan
    nop
    b sharedhalf_commit
    nop
sentinel_busy:
    addiu v1,v1,-1
    bnez v1,sentinel_pick
    addiu a2,a2,-2
    b sharedhalf_reject
    nop
sharedhalf_commit:
    // Sentinel as the main backdrop; aux uses the same RGB555 color.
    sh a2,40(t1)
    // F44 is exclusively the shared-half pass word while this renderer
    // is admitted. The mutually exclusive clip owner uses CLIP_BYTES.
    // bit16 phase, bit8 deferred BG3, low byte actual subscreen mask.
    lbu t0,57(t1)
    lbu t2,58(t1)
    andi t7,t2,4
    sll t7,t7,6
    or t7,t7,t0
    lui t3,0xa400
    sw t7,0xF44(t3)
    andi t2,t2,0x13
    sb t2,57(t1) // RSP first-pass mask; original TM ignored in legacy union
    sb zero,58(t1)
    li t0,8 // BG3 is deferred/disjoint; both Mode1 priority orders equivalent
    sb t0,61(t1)
    andi t0,a2,0xF800
    sll t0,t0,16
    andi t2,a2,0x07C0
    sll t2,t2,13
    or t0,t0,t2
    andi t2,a2,0x003E
    sll t2,t2,10
    or t0,t0,t2
    ori t0,t0,255
    sw t0,0xF04(t3)
    la t0,rsp_sharedhalf_text_start
    sw t0,0xF40(t3)
    // One reusable union priority chart. Each pass uses its own exact
    // layer mask; first FF switches to aux and rewinds, second FF blends.
    srl a3,a3,4
    sltiu t0,a3,2
    bnez t0,sharedhalf_chart_early_obj
    nop
    beq a3,2,sharedhalf_chart_middle_obj
    nop
    li t0,0x09084948
    li t2,0x83ff4600
    b sharedhalf_chart_write
    nop
sharedhalf_chart_early_obj:
    ori a3,a3,0x80
    sll t0,a3,24
    li t2,0x00090849
    or t0,t0,t2
    li t2,0x48ff4600
    b sharedhalf_chart_write
    nop
sharedhalf_chart_middle_obj:
    li t0,0x09088249
    li t2,0x48ff4600
sharedhalf_chart_write:
    sw t0,LAYER_CHART+128(t3)
    sw t2,LAYER_CHART+132(t3)
    // Do not mimic the ordinary chart 0x83 at +136; fallback restores it.
    move t0,zero
    sw t0,LAYER_CHART+136(t3)
    li t0,0xFF000000
    sw t0,LAYER_CHART+140(t3)
    j update_menu
    nop
sharedhalf_reject:
    j clip_frame
    nop
.popsection





