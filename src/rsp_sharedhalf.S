#include <rsp.inc>
#include "defines.h"
// Private prototype: distinct overlay, not deployed. Only the single-frame
// half-add topology admitted by the companion read-only CPU guard.
.data
.word 0,0
.text
    // F44 pass state exclusively owned by this admitted renderer.
    lw t0,0xF44
    lui t1,1
    and t2,t0,t1
    bnez t2,sharedhalf_composite
    nop
    or t0,t0,t1
    sw t0,0xF44
    andi s7,t0,0x13 // exact subscreen enable mask, shared layers included
    // The existing immutable C0/D8/F0 command batches are contiguous.
    // Their pipe-sync and target/clear commands preserve original order.
    li a0,0xEE8
    li a1,0xF30
sharedhalf_aux_wait:
    mfc0 t0,COP0_DP_STATUS
    andi t0,t0,0x40
    bnez t0,sharedhalf_aux_wait
    nop
    mtc0 a0,COP0_DP_START
    mtc0 a1,COP0_DP_END
    sw zero,PRIO_CHECKS
    sw zero,PRIO_CHECKS+4
    li s3,128 // rewind the same priority chart with exact sub mask
    li t3,3  // BG4 disabled in both passes, dummy restores overlay safely.
    jr t9
    li v0,0x07
sharedhalf_composite:
    // Restore actual target; clear command private until this point.
    lw t0,RDP_FRAME+4
    sw t0,0xF54
    li a0,0xF48
    li a1,0xF60
    li t0,255
    sw t0,0xF04
sync_target:
    mfc0 t0,COP0_DP_STATUS
    andi t0,t0,0x740
    bnez t0,sync_target
    nop
    mtc0 a0,COP0_DP_START
    mtc0 a1,COP0_DP_END
    li t7,32767
    lw t1,FRAMEBUFFER(sp)
    addiu t1,t1,8*560+24
    lw t2,CACHE_PTRS
    lui t0,2
    addu t2,t2,t0
    addiu t2,t2,8*560+24
    li t3,224
    sw zero,CACHE_BASES+4
    lhu t0,MAIN_COLOR
    mtc2 t0,$v16,0
    li t0,0xF7BC
    mtc2 t0,$v17,0
    li t0,0x8000
    mtc2 t0,$v18,0
    li t0,1
    mtc2 t0,$v19,0
    vor $v20,$v31,$v19,8
drain:
    mfc0 t0,COP0_DP_STATUS
    andi t0,t0,0x770
    beqz t0,ready
    addiu t7,t7,-1
    bnez t7,drain
    nop
    sw t0,0xF60
    b done
    nop
ready:
    li t4,511
line_loop:
    mtc0 zero,COP0_DMA_SPADDR
    mtc0 t1,COP0_DMA_RAMADDR
    mtc0 t4,COP0_DMA_READ
    li t5,512
    mtc0 t5,COP0_DMA_SPADDR
    mtc0 t2,COP0_DMA_RAMADDR
    mtc0 t4,COP0_DMA_READ
wait_read:
    mfc0 t0,COP0_DMA_BUSY
    bnez t0,wait_read
    move t6,zero
pixel_loop:
    lqv $v00,0,0,t6
    lqv $v01,0,0x200,t6
    // Floor average each RGB555 channel; no cross-channel carry.
    vxor $v02,$v00,$v01,0
    vand $v02,$v02,$v17,8
    vmudl $v02,$v02,$v18,8
    vand $v03,$v00,$v01,0
    vaddc $v02,$v02,$v03,0
    vor $v02,$v02,$v19,8
    vor $v04,$v00,$v19,8
    vor $v05,$v01,$v19,8
    // No sub pixel -> unchanged main. No main pixel -> actual black backdrop.
    veq $v06,$v05,$v16,8
    vmrg $v02,$v04,$v02,0
    veq $v06,$v04,$v16,8
    vmrg $v02,$v20,$v02,0
    sqv $v02,0,0,t6
    addiu t6,t6,16
    bne t6,t5,pixel_loop
    nop
    mtc0 zero,COP0_DMA_SPADDR
    mtc0 t1,COP0_DMA_RAMADDR
    mtc0 t4,COP0_DMA_WRITE
    addiu t1,t1,560
    addiu t2,t2,560
    addiu t3,t3,-1
wait_write:
    mfc0 t0,COP0_DMA_BUSY
    bnez t0,wait_write
    nop
    bnez t3,line_loop
    nop
done:
    // Restore ordinary BG renderer. Only admitted exempt BG3 may draw
    // after composition, and any overlapping coverage was rejected.
    lw t0,0xF44
    srl t0,t0,6
    andi s7,t0,4
    li t3,2
    li t0,0
    sh t0,PRIO_CHECKS+4
    jr t9
    li v0,0x06
.org 0x3E0
    nop
    nop


