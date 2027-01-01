#include "defines.h"
.set noreorder
.pushsection keep.data.zzzzzzzzzzzz_irq_tag,"ax",@progbits
.balign 4
.globl irq_tag_mode,irq_tag_clear,irq_tag_mode_select,irq_tag_cli
.globl irq_canonical_return,irq_poll_arm,irq_poll_redispatch,cpu_adc8e,cpu_sbc8e
// Only s6 and assembler temporary may be touched by lookup refresh: the
// TIMEUP/NMITIMEN TLB bridge still owns other guest live registers.
.set push
.set noat
.macro IRQ_CANON
    andi $1,s4,0x138
    lui s6,%hi(opcodes_irqpoll)
    addu s6,s6,$1
    lw s6,%lo(opcodes_irqpoll+4)(s6)
.endm
#if !defined(SODIUM64_PROFILE) && !defined(SODIUM64_REMOTE)
.space 0x34 // Preserve all existing cold helper addresses.
.pushsection .irq_tag_hot,"ax",@progbits
.balign 4
#endif
irq_tag_cli:
    j irq_tag_mode
    addi s7,s7,1
irq_tag_mode_select:
irq_tag_mode:
    andi $1,s4,0x1c04
    xori $1,$1,4
    sltiu $1,$1,0x401
    bnez $1,1f
    lui s6,%hi(opcodes_irqpoll)
    j cpu_execute
    addiu s6,s6,%lo(opcodes_irqpoll)
1:
    andi $1,s4,0x138
    addu s6,s6,$1
    j cpu_execute
    lw s6,%lo(opcodes_irqpoll+4)(s6)
#if !defined(SODIUM64_PROFILE) && !defined(SODIUM64_REMOTE)
.popsection
#endif
irq_tag_clear:
    lui $1,%hi(timeup)
    sb zero,%lo(timeup)($1)
    andi s4,s4,0xe3ff
irq_canonical_return:
    IRQ_CANON
    jr ra
    nop
irq_poll_arm:
irq_poll_redispatch:
    subu t0,t0,s6
    IRQ_CANON
    add t0,t0,s6
    andi $1,s4,0x1000
    beqz $1,2f
    nop
    lui s6,%hi(opcodes_irqpoll)
    addiu s6,s6,%lo(opcodes_irqpoll)
2:
    j cpu_irq_dispatch
    nop
.set pop
cpu_adc8e:
    andi t0,s4,8
    bnez t0,1f
    nop
    j cpu_adc8
    nop
1:
    j cpu_adc8d
    nop
cpu_sbc8e:
    andi t0,s4,8
    bnez t0,1f
    nop
    j cpu_sbc8
    nop
1:
    j cpu_sbc8d
    nop
.popsection
