/* Stock PROFILE/HW_PROFILE/REMOTE helper only. Retail uses irq_tag_layout.ld.
 * Keep the existing inline diagnostic IRQ/Mode7 paths and aligned BSS owners.
 * The selected slot is initialized before the first SRAM page, not an upper lease.
 */
SECTIONS {
    .covered_fulladd_hot 0x8008b200 : { KEEP(*(.covered_fulladd_hot)) }
}
INSERT AFTER .lit4;
ASSERT(ADDR(.covered_fulladd_hot)==0x8008b200 && SIZEOF(.covered_fulladd_hot)==0x348 && ADDR(.covered_fulladd_hot)+SIZEOF(.covered_fulladd_hot)==0x8008b548, "Diagnostic covered full-add exact loaded slot")
ASSERT(__data_end==0x8008b548 && __rom_end==0x8008b548 && __bss_start==0x8008b548, "Diagnostic covered full-add initialized/BSS boundary")
ASSERT(sram==0x8008c000 && wram==0x80094000 && empty==0x8044e000 && __bss_end<=0x800b5200, "Diagnostic covered full-add must not move guest owners or exceed low guard")
ASSERT((ABSOLUTE(vram)&15)==0, "Covered full-add VRAM tile alignment")
ASSERT(((ABSOLUTE(queue_id)+0x8000)&0xffff0000)==((ABSOLUTE(frame_done)+0x8000)&0xffff0000), "Covered full-add HI16 owner frame_done")
ASSERT(((ABSOLUTE(queue_id)+0x8000)&0xffff0000)==((ABSOLUTE(vblank_line)+0x8000)&0xffff0000), "Covered full-add HI16 owner vblank_line")
ASSERT(((ABSOLUTE(queue_id)+0x8000)&0xffff0000)==((ABSOLUTE(fb_border)+0x8000)&0xffff0000), "Covered full-add HI16 owner fb_border")
ASSERT(((ABSOLUTE(queue_id)+0x8000)&0xffff0000)==((ABSOLUTE(brightness)+0x8000)&0xffff0000), "Covered full-add HI16 owner brightness")
ASSERT(((ABSOLUTE(queue_id)+0x8000)&0xffff0000)==((ABSOLUTE(hcomp_cgram_event_overflow)+0x8000)&0xffff0000), "Covered full-add HI16 owner hcomp_cgram_event_overflow")
ASSERT(((ABSOLUTE(queue_id)+0x8000)&0xffff0000)==((ABSOLUTE(hcomp_cgram_event_count)+0x8000)&0xffff0000), "Covered full-add HI16 owner hcomp_cgram_event_count")
ASSERT(((ABSOLUTE(queue_id)+0x8000)&0xffff0000)==((ABSOLUTE(suffix_submit_end)+0x8000)&0xffff0000), "Covered full-add HI16 owner suffix_submit_end")
ASSERT(((ABSOLUTE(queue_id)+0x8000)&0xffff0000)==((ABSOLUTE(hcomp_cgram_event_queues)+0x8000)&0xffff0000), "Covered full-add HI16 owner hcomp_cgram_event_queues")
ASSERT(((ABSOLUTE(queue_id)+0x8000)&0xffff0000)==((ABSOLUTE(hcomp_cgram_event_ptr)+0x8000)&0xffff0000), "Covered full-add HI16 owner hcomp_cgram_event_ptr")
