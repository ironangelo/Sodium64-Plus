#include "defines.h"
.set noreorder
// Cold generic IRQ latch and pending poll. Keep frozen retail owners unchanged.
.pushsection keep.data.zzzzzzzzzz_irq_pending,"ax",@progbits
.balign 4
.globl irq_cpu_gate,irq_idle_poll_gate,irq_vcount_event,irq_write_nmitimen
.align 2
irq_cpu_gate:
    // Both real scheduler deadlines have been checked; t0 is dispatch pointer.
    // 0x400 IRQ level; 0x800 CLI must execute one opcode; 0x1000 opcode dispatched.
    andi t1, s4, 0x1000
    bnez t1, irq_cpu_take
    andi t1, s4, 0x800
    bnez t1, irq_cpu_arm
    andi t1, s4, 4
    beqz t1, irq_cpu_take
    nop
    j irq_poll_redispatch
    nop
irq_cpu_take:
    andi s4, s4, 0xE7FF // Consume CLI-defer state, retain IRQ level until acknowledgement
    addi s5, s5, RAM_CYCLE // Undo the unused next opcode fetch debit.
    jal trigger_nmi
    li a1, 4
    j update_mode
    nop
irq_cpu_arm:
    andi s4, s4, 0xF7FF
    j irq_poll_arm
    ori s4, s4, 0x1000
.align 2
irq_idle_poll_gate:
    andi t0, s4, 0x400
    beqz t0, 1f
    nop
    j cpu_execute
    nop
1:
    ori s4, s4, 0x200
    j cpu_execute
    li s5, 0
.align 2
irq_vcount_event:
    lbu t0, nmitimen
    andi t0, t0, 0x30
    bnez t0, 1f
    nop
    j run_line
    nop
1:
    // IRQ level latches independent of P.I, and wakes WAI even if vector masked.
    li t0, 0x80
    sb t0, timeup
    ori s4, s4, 0x400
    andi t1, s4, 4
.globl irq_vcount_continue
irq_vcount_continue:
    beqz t1, 2f
    andi s4, s4, 0xFDFF
    j run_line
    nop
2:
    andi s4, s4, 0xE7FF
    jal trigger_nmi
    li a1, 4
    j run_line
    nop
irq_write_nmitimen:
    sb a1, nmitimen
    andi t0, a1, 0x30
    bnez t0, 1f
    nop
    j irq_tag_clear
    nop
    nop
1:
    jr ra
    nop
.popsection
