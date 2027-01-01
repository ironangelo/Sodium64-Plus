/* Isolated retail placement hypothesis: same low 4MiB slot as compact witness. */
SECTIONS {
    .irq_tag_hot 0x800b4820 : { KEEP(*(.irq_tag_hot)) }
    .covered_fulladd_hot 0x800b4860 : { KEEP(*(.covered_fulladd_hot)) }
    .m7_capture_hot 0x800b4bc0 : { KEEP(*(.m7_capture_hot)) }
}
INSERT AFTER .lit4;
ASSERT(ADDR(.irq_tag_hot) == 0x800b4820 && SIZEOF(.irq_tag_hot) == 0x34, "IRQ tag hot exact slot")
ASSERT(__data_end >= 0x800b4e24 && __bss_start >= __data_end && __bss_end <= 0x800b5200, "IRQ tag hot must be loaded and not overlap row records")

ASSERT(ADDR(.m7_capture_hot) == 0x800b4bc0 && SIZEOF(.m7_capture_hot) == 0x264, "Mode7 capture exact slot")

ASSERT(ADDR(.covered_fulladd_hot)==0x800b4860 && SIZEOF(.covered_fulladd_hot)>0 && ADDR(.covered_fulladd_hot)+SIZEOF(.covered_fulladd_hot)<=0x800b4bc0, "Covered full-add helper must fit existing loaded gap")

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
