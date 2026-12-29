/* Keep the executable, initialized data and BSS clear of the Mode 7 arrays. */
ASSERT(__bss_end <= 0x800B5200, "Image overlaps fixed Mode 7 row records")

/* HDMA indexed bases use a shared signed HI16 relocation. Fail closed
   if future layouts split a byte/word field group across that bank. */
ASSERT(((ABSOLUTE(hdma_mode_link) + 0x8000) & 0xFFFF0000) == ((ABSOLUTE(hdma_port_link) + 0x8000) & 0xFFFF0000), "HDMA byte ports split HI16 bank")
ASSERT(((ABSOLUTE(hdma_mode_link) + 0x8000) & 0xFFFF0000) == ((ABSOLUTE(hdma_line_link) + 0x8000) & 0xFFFF0000), "HDMA line counters split HI16 bank")
ASSERT(((ABSOLUTE(hdma_indirect_link) + 0x8000) & 0xFFFF0000) == ((ABSOLUTE(hdma_indirect_link) + 2 + 0x8000) & 0xFFFF0000), "HDMA DAS fields split HI16 bank")
ASSERT(((ABSOLUTE(hdma_indirect_link) + 0x8000) & 0xFFFF0000) == ((ABSOLUTE(hdma_direct_link) + 0x8000) & 0xFFFF0000), "HDMA word pointers split HI16 bank")
ASSERT(((ABSOLUTE(hdma_indirect_link) + 0x8000) & 0xFFFF0000) == ((ABSOLUTE(hdma_direct_link) + 2 + 0x8000) & 0xFFFF0000), "HDMA direct index split HI16 bank")

ASSERT(((ABSOLUTE(hdma_mode_link) + 0 + 0x8000) & 0xFFFF0000) == ((ABSOLUTE(hdma_indirect_link) + 0 + 0x8000) & 0xFFFF0000), "HDMA shared HI16 split at hdma_indirect_link")
ASSERT(((ABSOLUTE(m7a) + 0 + 0x8000) & 0xFFFF0000) == ((ABSOLUTE(m7a) + 2 + 0x8000) & 0xFFFF0000), "HDMA shared HI16 split at m7a")
ASSERT(((ABSOLUTE(m7a) + 0 + 0x8000) & 0xFFFF0000) == ((ABSOLUTE(m7_old) + 0 + 0x8000) & 0xFFFF0000), "HDMA shared HI16 split at m7_old")
ASSERT(((ABSOLUTE(m7a) + 0 + 0x8000) & 0xFFFF0000) == ((ABSOLUTE(sect_status) + 0 + 0x8000) & 0xFFFF0000), "HDMA shared HI16 split at sect_status")
ASSERT(((ABSOLUTE(m7a) + 0 + 0x8000) & 0xFFFF0000) == ((ABSOLUTE(mpy) + 0 + 0x8000) & 0xFFFF0000), "HDMA shared HI16 split at mpy")

/* Palette epoch shares the signed high bank without moving guest fields. */
ASSERT(((ABSOLUTE(queue_id) + 0x8000) & 0xFFFF0000) == ((ABSOLUTE(pal_epoch_flags) + 0x8000) & 0xFFFF0000), "palette epoch HI16 owner split: pal_epoch_flags")
ASSERT(((ABSOLUTE(queue_id) + 0x8000) & 0xFFFF0000) == ((ABSOLUTE(hcomp_cgram_base_queues) + 0x8000) & 0xFFFF0000), "palette epoch HI16 owner split: hcomp_cgram_base_queues")
ASSERT(((ABSOLUTE(queue_id) + 0x8000) & 0xFFFF0000) == ((ABSOLUTE(hcomp_cgram_event_queues) + 0x8000) & 0xFFFF0000), "palette epoch HI16 owner split: hcomp_cgram_event_queues")
ASSERT(((ABSOLUTE(queue_id) + 0x8000) & 0xFFFF0000) == ((ABSOLUTE(hcomp_cgram_sideband_queues) + 0x8000) & 0xFFFF0000), "palette epoch HI16 owner split: hcomp_cgram_sideband_queues")
ASSERT(((ABSOLUTE(queue_id) + 0x8000) & 0xFFFF0000) == ((ABSOLUTE(hcomp_raw_pal_queues) + 0x8000) & 0xFFFF0000), "palette epoch HI16 owner split: hcomp_raw_pal_queues")
ASSERT(((ABSOLUTE(queue_id) + 0x8000) & 0xFFFF0000) == ((ABSOLUTE(hcomp_cgram_event_ptr) + 0x8000) & 0xFFFF0000), "palette epoch HI16 owner split: hcomp_cgram_event_ptr")
ASSERT(((ABSOLUTE(queue_id) + 0x8000) & 0xFFFF0000) == ((ABSOLUTE(hcomp_cgram_sideband_ptr) + 0x8000) & 0xFFFF0000), "palette epoch HI16 owner split: hcomp_cgram_sideband_ptr")
ASSERT(((ABSOLUTE(queue_id) + 0x8000) & 0xFFFF0000) == ((ABSOLUTE(hcomp_cgram_event_count) + 0x8000) & 0xFFFF0000), "palette epoch HI16 owner split: hcomp_cgram_event_count")
ASSERT(((ABSOLUTE(queue_id) + 0x8000) & 0xFFFF0000) == ((ABSOLUTE(hcomp_cgram_event_overflow) + 0x8000) & 0xFFFF0000), "palette epoch HI16 owner split: hcomp_cgram_event_overflow")
ASSERT(((ABSOLUTE(queue_id) + 0x8000) & 0xFFFF0000) == ((ABSOLUTE(pal_queues) + 0x8000) & 0xFFFF0000), "palette epoch HI16 owner split: pal_queues")
ASSERT(((ABSOLUTE(queue_id) + 0x8000) & 0xFFFF0000) == ((ABSOLUTE(cgram) + 0x8000) & 0xFFFF0000), "palette epoch HI16 owner split: cgram")
ASSERT(((ABSOLUTE(queue_id) + 0x8000) & 0xFFFF0000) == ((ABSOLUTE(hvbjoy) + 0x8000) & 0xFFFF0000), "palette epoch HI16 owner split: hvbjoy")
ASSERT(((ABSOLUTE(queue_id) + 0x8000) & 0xFFFF0000) == ((ABSOLUTE(frame_done) + 0x8000) & 0xFFFF0000), "palette epoch HI16 owner split: frame_done")
ASSERT(((ABSOLUTE(queue_id) + 0x8000) & 0xFFFF0000) == ((ABSOLUTE(pal_epoch_owner) + 0x8000) & 0xFFFF0000), "palette lease HI16 owner split: pal_epoch_owner")
ASSERT(((ABSOLUTE(queue_id) + 0x8000) & 0xFFFF0000) == ((ABSOLUTE(section_ptr) + 0x8000) & 0xFFFF0000), "palette lease HI16 owner split: section_ptr")
ASSERT(((ABSOLUTE(queue_id) + 0x8000) & 0xFFFF0000) == ((ABSOLUTE(oam_ptr) + 0x8000) & 0xFFFF0000), "palette lease HI16 owner split: oam_ptr")
ASSERT(((ABSOLUTE(queue_id) + 0x8000) & 0xFFFF0000) == ((ABSOLUTE(vram_table) + 0x8000) & 0xFFFF0000), "palette lease HI16 owner split: vram_table")
ASSERT(ABSOLUTE(pal_epoch_owner) == ABSOLUTE(pal_epoch_flags) + 8 && ABSOLUTE(pal_epoch_owner) + 4 <= ABSOLUTE(vram_trans), "palette lease must fit existing padding")

/* Exact handoff extent is initialized in existing PPU padding, not guest fields. */
ASSERT(((ABSOLUTE(section_ptr) + 0x8000) & 0xFFFF0000) == ((ABSOLUTE(suffix_submit_end) + 0x8000) & 0xFFFF0000), "suffix extent HI16 split")
ASSERT(((ABSOLUTE(frame_done) + 0x8000) & 0xFFFF0000) == ((ABSOLUTE(suffix_submit_end) + 0x8000) & 0xFFFF0000), "suffix extent prepare HI16 split")
ASSERT(ABSOLUTE(suffix_submit_end) == ABSOLUTE(hcomp_cgram_event_count) + 4 && ABSOLUTE(suffix_submit_end) + 4 <= ABSOLUTE(suffix_retired_policy_boundary), "suffix extent must fit existing padding")

/* The exception decoder and DSP-1 port handlers reuse a signed HI16
   only across these contiguous fields. Reject a bank split at link time. */
ASSERT(((ABSOLUTE(io_disable) + 0x8000) & 0xFFFF0000) == ((ABSOLUTE(dsp1_write_table_link) + 0x8000) & 0xFFFF0000), "DSP-1 port pointers split HI16 bank")
ASSERT(((ABSOLUTE(dsp1_count_link) + 0x8000) & 0xFFFF0000) == ((ABSOLUTE(dsp1_output_link) + 0x8000) & 0xFFFF0000), "DSP-1 command fields split HI16 bank")
