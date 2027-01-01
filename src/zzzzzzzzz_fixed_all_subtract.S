
#include "defines.h"
.set noreorder
// Cold all-layer full-fixed subtraction guard. Keep the existing Mode7,
// CPU/APU hot data and text placement; no changes to guest-visible state.
// Entry contract matches fixed_subtract after brightness/nonzero fixed,
// marker count and overflow checks. a0=extra-open boundary, t1=first,
// t6=converted SUB_COLOR, t5=owner, v1=legacy palette last.
.pushsection keep.data.zzzzzzzzz_fixed_all_subtract,"ax",@progbits
.balign 4
.globl fixed_all_check,fixed_all_dispatch
fixed_all_dispatch:
    // With black backdrop, CGADSUB bit5 has no influence on fixed subtraction.
    ori t0, t0, 0x20
    beq t0, 0xbf, fixed_all_check
    nop
    j fixed_add_dispatch
    andi t0, a1, 255
fixed_all_check:
    lbu t0, vblank_line
    bne t0, 225, fixed_all_reject
    nop
    lbu t0, frame_done
    bnez t0, fixed_all_reject
    move t2, t1
    lw t3, hcomp_cgram_event_queues(t5)
    ori t7, t6, 1
    sll t7, t7, 16
    ori t7, t7, 0x8000
fixed_all_section:
    // Matching raw marker proves full brightness and invariant fixed operand.
    lw t0, 0(t3)
    bne t0, t7, fixed_all_reject
    addiu t3, t3, 4
    lhu t0, 38(t2)
    bne t0, t6, fixed_all_reject
    lhu t0, 40(t2)
    bnez t0, fixed_all_reject
    lbu t0, 55(t2)
    bnez t0, fixed_all_reject
    lbu t0, 56(t2)
    ori t0, t0, 0x20
    bne t0, 0xbf, fixed_all_reject
    nop
    // CGWSEL=00 uses fixed operand; TS does not participate in the SNES
    // equation. The legacy draw list still draws TS-only layers, so
    // only accept TS subset of TM. Shared layers render once on main.
    lbu t0, 57(t2)
    lbu a1, 58(t2)
    and a1, a1, t0
    bne t0, a1, fixed_all_reject
    lbu t0, 59(t2)
    bnez t0, fixed_all_reject
    lhu t0, 60(t2)
    beq t0, 1, fixed_all_mode
    nop
    bne t0, 8, fixed_all_reject
    nop
fixed_all_mode:
    lbu t0, 62(t2)
    andi t0, t0, 0x80
    bnez t0, fixed_all_reject
    addiu t2, t2, SECTION_SIZE
    bne t2, a0, fixed_all_section
    nop
    lw t0, 0(t3) // Extra open section marker must agree.
    bne t0, t7, fixed_all_reject
    nop
    // All BG palette entries get fixed subtraction; OBJ0..3 bypass.
    j fixed_backdrop_begin
    move a1, zero
fixed_all_reject:
    j fixed_done
    nop
.popsection
