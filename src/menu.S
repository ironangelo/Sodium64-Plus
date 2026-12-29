/*
    Copyright 2021-2025 Hydr8gon

    This file is part of sodium64.

    sodium64 is free software: you can redistribute it and/or modify
    it under the terms of the GNU General Public License as published
    by the Free Software Foundation, either version 3 of the License,
    or (at your option) any later version.

    sodium64 is distributed in the hope that it will be useful, but
    WITHOUT ANY WARRANTY; without even the implied warranty of
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU
    General Public License for more details.

    You should have received a copy of the GNU General Public License
    along with sodium64. If not, see <https://www.gnu.org/licenses/>.
*/

#include "defines.h"
// Fixed metadata sampled by the private bridge and linked checks.
.globl layer_set, precision_set, skipped_set, audio_set
#if defined(SODIUM64_REMOTE) || defined(SODIUM64_PROFILE)
.globl underclk_set
#endif

.globl update_menu

.data

.align 4
counter_set: .byte 0 << 2
layer_set: .byte 0
precision_set: .byte 8
skipped_set: .byte 0
audio_set: .byte 4
underclk_set: .byte 0
left_str: .string "<"
right_str: .string ">"

.align 4
title_str: .string "SODIUM64 SETTINGS"
counter_str: .string "FPS COUNTER"
// Cold HDMA cases fit in the unused 80 bytes before on_str.
// Never change the menu's string addresses or the next cache line.
.balign 4
#include "hdma_matrix.inc"
.space 0x80 - (. - counter_set)

.align 4
on_str: .string "     ON "
off_str: .string "    OFF "
// The cold Mode 7 check fits in the retired settings space. Neither
// the strings nor any later owner move, including the USB build.
.balign 4
#include "m7_dirty.inc"
.space 0x198 - (. - counter_set)

.text
.set noreorder

.macro DRAW line
    // Copy a line of character pixels to the framebuffer
    ld t0, \line * 16 + 0(t2)
    ld t1, \line * 16 + 8(t2)
    sd t0, \line * 560 + 0(a1)
    sd t1, \line * 560 + 8(a1)
.endm

.align 5
draw_char: // a0: char, a1: top-left offset
    // Look up a character sprite if it's within bounds
    la t2, char_sp
    addi t0, a0, -0x20
    bgtu t0, 0x40, unk_char
    sll t0, t0, 2
    lw t2, char_lookup(t0)

unk_char:
    // Copy the sprite to the framebuffer
    DRAW 0
    DRAW 1
    DRAW 2
    DRAW 3
    DRAW 4
    DRAW 5
    DRAW 6
    DRAW 7
    jr ra
    nop

.align 5
draw_value: // a0: value, a1: top-right offset
    // Isolate the lowest base-10 digit and draw its character
    li t1, 10
    div a0, t1
    addi a1, a1, -16
    move t9, ra
    mfhi t2
    jal draw_char
    addi a0, t2, 0x30

    // Move to the next digit until they're all drawn
    mflo a0
    bnez a0, draw_value
    move ra, t9
    jr ra
    nop

.align 5
draw_string: // a0: string, a1: top-left offset
    // Initialize values for drawing a string
    move t9, ra
    move t8, a0
    addi a1, a1, -16
    la ra, string_loop

string_loop:
    // Draw each character in the string until terminated
    lbu a0, (t8)
    beqz a0, end_string
    addi t8, t8, 1
    j draw_char
    addi a1, a1, 16
end_string:
    jr t9
    nop

.align 5
update_menu: // a0: framebuffer
#ifdef SODIUM64_REMOTE
    // The previous renderer has naturally halted and this buffer is CPU
    // owned. Interrupt exclusion precedes use of k0/k1 by the O64 bridge.
    mfc0 t0, $12
    li t1, -2
    and t1, t0, t1
    mtc0 t1, $12
    nop
    nop
    la k0, remote_saved_status
    sw t0, (k0)
    jal remote_frame_bridge
    nop
#endif
    // Open the settings menu if start is pressed
    jal get_pressed
    nop
    andi t0, v0, 0x10 // Start
    bnez t0, start_menu
    move t7, a0

    // Draw the FPS counter if running and enabled
    lbu t0, counter_set
    beqz t0, menu_return
    nop
    lbu a0, fps_display
    jal draw_value
    addi a1, t7, 23 * 560 + 44 * 2
    b menu_return
    nop

start_menu:
    // Wait until there are no extra frames queued
    lbu t0, frame_count
    bnez t0, start_menu
    nop

    // Clear the current framebuffer
    lw t0, framebuffer
    add t1, t0, FRAMEBUFFER2 - FRAMEBUFFER1
clear_buffer:
    sd zero, (t0)
    bne t0, t1, clear_buffer
    addi t0, t0, 8

draw_menu:
    // Draw the title and initialize values for menu items
    lw t7, framebuffer
    la a0, title_str
    jal draw_string
    addi a1, t7, 39 * 560 + 72 * 2
    addi t7, t7, 39 * 560 + 48 * 2
    // The FPS display is the sole preference. Draw its label and value
    // directly, with no table of selectable emulation settings.
    addi t7, t7, 24 * 560
    la a0, counter_str
    jal draw_string
    move a1, t7
    lbu t0, counter_set
    la a0, off_str
    beqz t0, draw_fps_option
    nop
    la a0, on_str
draw_fps_option:
    jal draw_string
    addi a1, t7, 128 * 2
    la a0, left_str
    jal draw_string
    addi a1, t7, 128 * 2
    la a0, right_str
    jal draw_string
    addi a1, t7, 184 * 2

menu_idle:
    jal get_pressed
    nop
    andi t0, v0, 0x10 // Start
    bnez t0, menu_close
    andi t0, v0, 0x0C // Up and Down take priority over horizontal input
    bnez t0, menu_idle
    andi t0, v0, 0x02 // Left
    bnez t0, set_counter
    move t1, zero
    andi t0, v0, 0x01 // Right
    beqz t0, menu_idle
    nop
    lbu t0, counter_set
    bnez t0, menu_idle
    li t1, 4
set_counter:
    la t0, counter_set
    b draw_menu
    sb t1, (t0)

// This 200-byte slot is skipped by both menu paths. Moving the BMI
// helper here separates its I-cache lines from the Mode 7 writes.
#include "cpu_pair.inc"

menu_close:
    b menu_return
    nop
