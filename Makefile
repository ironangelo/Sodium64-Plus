# Based on n64.mk from libdragon
.DEFAULT_GOAL := all

PROJ_NAME := sodium64
BUILD_DIR := build
SRC_DIRS := src
PROFILE ?= 0
HW_PROFILE ?= 0
HW_PROFILE_WARMUP ?= 2
REMOTE ?= 0
PYTHON ?= python
ifeq ($(REMOTE),1)
.DELETE_ON_ERROR:
ifneq ($(PROFILE)$(HW_PROFILE),00)
$(error REMOTE is a separate retired-frame bench, not a PROFILE/HW_PROFILE build)
endif
ifeq ($(origin PROJ_NAME),file)
PROJ_NAME := sodium64-usb-bench
endif
ifeq ($(origin BUILD_DIR),file)
BUILD_DIR := build_usb_bench
endif
endif

# Real-N64 M0 profiling is a specialization of the statistical PROFILE build.
ifeq ($(HW_PROFILE),1)
PROFILE := 1
endif

SFILES := $(foreach dir,$(SRC_DIRS),$(wildcard $(dir)/*.S))
HFILES := $(foreach dir,$(SRC_DIRS),$(wildcard $(dir)/*.h))
OFILES := $(patsubst %.S,$(BUILD_DIR)/%.o,$(SFILES))
# Fit both the clip overlay and VRAM producer before page-aligned SRAM.
CLIP_OBJ := $(BUILD_DIR)/src/rsp_clip.o
MEM_OBJ := $(BUILD_DIR)/src/memory.o
BEFORE_RAM := $(CLIP_OBJ) $(BUILD_DIR)/src/vram_copy.o
OFILES := $(subst $(MEM_OBJ),$(BEFORE_RAM) $(MEM_OBJ),$(filter-out $(BEFORE_RAM),$(OFILES)))
# Keep the word read path out of the direct-mapped I-cache lines used
# by the load instructions that call it. Place it after the DMA helpers.
DSP1_PAIR_OBJ := $(BUILD_DIR)/src/zzz_dsp1_read_pair.o
# Append this guarded fallback after all previously linked hot helpers.
MODE1_ADD_OBJ := $(BUILD_DIR)/src/zzzzzzzz_mode1_add_spans.o
FIXED_ALL_OBJ := $(BUILD_DIR)/src/zzzzzzzzz_fixed_all_subtract.o
ENVX_FEEDBACK_OBJ := $(BUILD_DIR)/src/zzzzzzzzzz_feedback_envx.o
BACKDROP_WINDOW_OBJ := $(BUILD_DIR)/src/zzzzzzzzzz_backdrop_window.o
IRQ_PENDING_OBJ := $(BUILD_DIR)/src/zzzzzzzzzz_irq_pending.o
SHARED_HALF_OBJ := $(BUILD_DIR)/src/rsp_sharedhalf.o $(BUILD_DIR)/src/zzzzzzzzzzz_shared_half.o
IRQ_TAG_OBJ := $(BUILD_DIR)/src/zzzzzzzzzzzz_irq_tag.o
OFILES := $(filter-out $(DSP1_PAIR_OBJ) $(MODE1_ADD_OBJ) $(FIXED_ALL_OBJ) $(ENVX_FEEDBACK_OBJ) $(BACKDROP_WINDOW_OBJ) $(IRQ_PENDING_OBJ) $(SHARED_HALF_OBJ) $(IRQ_TAG_OBJ),$(OFILES)) $(DSP1_PAIR_OBJ) $(MODE1_ADD_OBJ) $(FIXED_ALL_OBJ) $(ENVX_FEEDBACK_OBJ) $(BACKDROP_WINDOW_OBJ) $(IRQ_PENDING_OBJ) $(SHARED_HALF_OBJ) $(IRQ_TAG_OBJ)
OFILES := $(filter-out $(BUILD_DIR)/src/fixed_add.o,$(OFILES)) $(BUILD_DIR)/src/fixed_add.o
REMOTE_OVERLAY_OBJ := $(BUILD_DIR)/src/remote_overlay_boot.o
OFILES := $(filter-out $(REMOTE_OVERLAY_OBJ),$(OFILES))
ifeq ($(REMOTE),1)
OFILES += $(BUILD_DIR)/src/remote_control_c.o $(REMOTE_OVERLAY_OBJ)
endif
OFILES := $(filter-out $(BUILD_DIR)/src/diagnostic_empty.o,$(OFILES))
ifneq ($(PROFILE)$(REMOTE),00)
OFILES += $(BUILD_DIR)/src/diagnostic_empty.o
endif

N64_ROM_TITLE = "$(PROJ_NAME)"
N64_ROM_SAVETYPE = sram256k

# Override this to use a toolchain installed separately from libdragon
N64_GCCPREFIX ?= $(N64_INST)
N64_ROOTDIR = $(N64_INST)
N64_BINDIR = $(N64_ROOTDIR)/bin
N64_INCLUDEDIR = $(N64_ROOTDIR)/mips64-elf/include
N64_LIBDIR = $(N64_ROOTDIR)/mips64-elf/lib
N64_GCCPREFIX_TRIPLET = $(N64_GCCPREFIX)/bin/mips64-elf-

COMMA := ,

N64_CC = $(N64_GCCPREFIX_TRIPLET)gcc
N64_CXX = $(N64_GCCPREFIX_TRIPLET)g++
N64_AS = $(N64_GCCPREFIX_TRIPLET)as
N64_AR = $(N64_GCCPREFIX_TRIPLET)ar
N64_LD = $(N64_GCCPREFIX_TRIPLET)ld
N64_OBJCOPY = $(N64_GCCPREFIX_TRIPLET)objcopy
N64_OBJDUMP = $(N64_GCCPREFIX_TRIPLET)objdump
N64_SIZE = $(N64_GCCPREFIX_TRIPLET)size
N64_NM = $(N64_GCCPREFIX_TRIPLET)nm
N64_STRIP = $(N64_GCCPREFIX_TRIPLET)strip

N64_CHKSUM = $(N64_BINDIR)/chksum64
N64_ED64ROMCONFIG = $(N64_BINDIR)/ed64romconfig
N64_MKDFS = $(N64_BINDIR)/mkdfs
N64_TOOL = $(N64_BINDIR)/n64tool
N64_SYM = $(N64_BINDIR)/n64sym
N64_ELFCOMPRESS = $(N64_BINDIR)/n64elfcompress
N64_AUDIOCONV = $(N64_BINDIR)/audioconv64
N64_MKSPRITE = $(N64_BINDIR)/mksprite

N64_ASFLAGS = -mtune=vr4300 -march=vr4300 -Wa,--fatal-warnings
N64_RSPASFLAGS = -march=mips1 -mabi=32 -Wa,--fatal-warnings
N64_LINK_SCRIPT = n64.ld
ifeq ($(REMOTE),1)
N64_LINK_SCRIPT = $(BUILD_DIR)/remote-overlay.ld
endif
ifeq ($(PROFILE)$(REMOTE),00)
N64_LDFLAGS = -L$(N64_LIBDIR) -Tsrc/cpu_layout.ld -Tsrc/irq_tag_layout.ld -T$(N64_LINK_SCRIPT) -Tsrc/mode7_memory.ld --gc-sections
else
N64_LDFLAGS = -L$(N64_LIBDIR) -Tsrc/cpu_layout.ld -Tsrc/covered_fulladd_diagnostic_layout.ld -T$(N64_LINK_SCRIPT) -Tsrc/mode7_memory.ld --gc-sections
endif
ifeq ($(REMOTE),1)
N64_ASFLAGS += -DSODIUM64_REMOTE=1
N64_LDFLAGS += -Tsrc/usb_bench_memory.ld
endif
N64_TOOLFLAGS = --title $(N64_ROM_TITLE)
N64_ED64ROMCONFIGFLAGS = --savetype $(N64_ROM_SAVETYPE) --regionfree

ifeq ($(PROFILE),1)
N64_ASFLAGS += -DSODIUM64_PROFILE=1
N64_LDFLAGS += -Tsrc/profile_memory.ld
endif
ifneq ($(PROFILE)$(REMOTE),00)
N64_LDFLAGS += -Tsrc/diagnostic_empty_memory.ld
endif
ifeq ($(HW_PROFILE),1)
N64_ASFLAGS += -DSODIUM64_HW_PROFILE=1 -DHW_PROFILE_WARMUP_SECONDS=$(HW_PROFILE_WARMUP)
endif

COMMA := ,

# Change the dependency chain of .z64 ROMs to use the N64 toolchain
%.z64: CC=$(N64_CC)
%.z64: CXX=$(N64_CXX)
%.z64: AS=$(N64_AS)
%.z64: LD=$(N64_LD)
%.z64: ASFLAGS+=$(N64_ASFLAGS)
%.z64: RSPASFLAGS+=$(N64_RSPASFLAGS)
%.z64: LDFLAGS+=$(N64_LDFLAGS)
ifeq ($(REMOTE),1)
REMOTE_OVERLAY_FILE := $(BUILD_DIR)/remote-overlay.bin
endif
%.z64: $(BUILD_DIR)/%.elf $(REMOTE_OVERLAY_FILE)
	@echo "    [Z64] $@"
	$(N64_SYM) $< $<.sym
	cp $< $<.stripped
ifeq ($(REMOTE),1)
	$(N64_OBJCOPY) --remove-section=.remote_overlay $<.stripped
endif
	$(N64_STRIP) -s $<.stripped
	$(N64_ELFCOMPRESS) -o $(dir $<) -c 1 $<.stripped
	@rm -f $@
ifeq ($(REMOTE),1)
	$(N64_TOOL) $(N64_TOOLFLAGS) --toc --output $@ --align 256 $<.stripped --align 8 $<.sym --offset 978944 $(BUILD_DIR)/remote-overlay.bin
else
	DFS_FILE="$(filter %.dfs, $^)"; \
	if [ -z "$$DFS_FILE" ]; then \
		$(N64_TOOL) $(N64_TOOLFLAGS) --toc --output $@ --align 256 $<.stripped --align 8 $<.sym; \
	else \
		$(N64_TOOL) $(N64_TOOLFLAGS) --toc --output $@ --align 256 $<.stripped --align 8 $<.sym --align 16 "$$DFS_FILE"; \
	fi
endif
	if [ ! -z "$(strip $(N64_ED64ROMCONFIGFLAGS))" ]; then \
		$(N64_ED64ROMCONFIG) $(N64_ED64ROMCONFIGFLAGS) $@; \
	fi
ifeq ($(REMOTE),1)
	$(PYTHON) scripts/remote_overlay_pack.py verify-rom $@ $<.stripped $(BUILD_DIR)/remote-overlay.bin $<
endif

# Assembly rule. We use .S for both RSP and MIPS assembly code, and we differentiate
# using the prefix of the filename: if it starts with "rsp", it is RSP ucode, otherwise
# it's a standard MIPS assembly file.
# The optional bench omits the unused Mode 7 DMEM image to keep guest RAM
# below the fixed row records. Both renderers share the main DMEM upload.
$(BUILD_DIR)/src/rsp_clip.o $(BUILD_DIR)/src/rsp_mode7.o: Makefile
# Append the affine overlay after the original DSP and PPU data.
$(BUILD_DIR)/src/rsp_zrows.o: Makefile
$(BUILD_DIR)/src/apu.o: src/cpu_layout.ld
ifeq ($(PROFILE)$(REMOTE),00)
$(BUILD_DIR)/$(PROJ_NAME).elf: src/irq_tag_layout.ld
endif
ifneq ($(PROFILE)$(REMOTE),00)
$(BUILD_DIR)/$(PROJ_NAME).elf: src/diagnostic_empty_memory.ld src/covered_fulladd_diagnostic_layout.ld
endif
$(BUILD_DIR)/src/apu_alu.o: src/cpu_lda16_dsp.inc
# Profile-only reuse of the proven zero-filled guest RAM BSS assembly layout.
# Scope the existing switch to memory.o; REMOTE remains off globally.
ifeq ($(PROFILE),1)
$(BUILD_DIR)/src/memory.o: ASFLAGS += -DSODIUM64_REMOTE=1
endif
$(BUILD_DIR)/src/menu.o: src/m7_dirty.inc src/hdma_matrix.inc
$(BUILD_DIR)/src/ppu.o: src/scale_rows.inc src/mode7_memory.ld
$(BUILD_DIR)/%.o: %.S
	@mkdir -p $(dir $@)
	set -e; \
	FILENAME="$(notdir $(basename $@))"; \
	if case "$$FILENAME" in "rsp"*) true;; *) false;; esac; then \
		SYMPREFIX="$(subst .,_,$(subst /,_,$(basename $@)))"; \
		TEXTSECTION="$(basename $@).text"; \
		DATASECTION="$(basename $@).data"; \
		BINARY="$(basename $@).elf"; \
		echo "    [RSP] $<"; \
		$(N64_CC) $(RSPASFLAGS) -L$(N64_LIBDIR) -nostartfiles -Wl,-Trsp.ld -Wl,--gc-sections  -Wl,-Map=$(BUILD_DIR)/$(notdir $(basename $@)).map -o $@ $<; \
		mv "$@" $$BINARY; \
		$(N64_OBJCOPY) -O binary -j .text $$BINARY $$TEXTSECTION.bin; \
		$(N64_OBJCOPY) -O binary -j .data $$BINARY $$DATASECTION.bin; \
		$(N64_OBJCOPY) -I binary -O elf32-bigmips -B mips4300 \
				--redefine-sym _binary_$${SYMPREFIX}_text_bin_start=$${FILENAME}_text_start \
				--redefine-sym _binary_$${SYMPREFIX}_text_bin_end=$${FILENAME}_text_end \
				--redefine-sym _binary_$${SYMPREFIX}_text_bin_size=$${FILENAME}_text_size \
				--set-section-alignment .data=8 \
				--rename-section .text=.data $$TEXTSECTION.bin $$TEXTSECTION.o; \
		$(N64_OBJCOPY) -I binary -O elf32-bigmips -B mips4300 \
				--redefine-sym _binary_$${SYMPREFIX}_data_bin_start=$${FILENAME}_data_start \
				--redefine-sym _binary_$${SYMPREFIX}_data_bin_end=$${FILENAME}_data_end \
				--redefine-sym _binary_$${SYMPREFIX}_data_bin_size=$${FILENAME}_data_size \
				--set-section-alignment .data=8 \
				--rename-section .text=.data $$DATASECTION.bin $$DATASECTION.o; \
		$(N64_SIZE) -G $$BINARY; \
		if [ "$$FILENAME" = rsp_mode7 ]; then \
			$(N64_LD) -relocatable $$TEXTSECTION.o -o $@; \
		else \
			$(N64_LD) -relocatable $$TEXTSECTION.o $$DATASECTION.o -o $@; \
		fi; \
		if [ "$$FILENAME" = "rsp_zrows" ]; then $(N64_OBJCOPY) --rename-section .data=keep.data.zrows $@; fi; if [ "$$FILENAME" = "rsp_sharedhalf" ]; then $(N64_OBJCOPY) --rename-section .data=keep.data.zzzzzzzzzzz_shared_half_rsp $@; fi; \
		rm $$TEXTSECTION.bin $$DATASECTION.bin $$TEXTSECTION.o $$DATASECTION.o; \
	else \
		echo "    [AS] $<"; \
		$(CC) -c $(ASFLAGS) -o $@ $<; \
	fi

$(BUILD_DIR)/src/remote_control_c.o: src/remote_control.c src/remote_control.h Makefile
	@mkdir -p $(dir $@)
	$(N64_CC) -c -Os -std=c11 -march=vr4300 -mtune=vr4300 -mabi=o64 -mno-abicalls -fno-pic -G0 -ffreestanding -fno-builtin -fno-stack-protector -Wall -Wextra -Werror -o $@ $<

ifeq ($(REMOTE),1)
$(BUILD_DIR)/remote-overlay.ld: $(N64_LIBDIR)/n64.ld scripts/remote_overlay_pack.py
	@mkdir -p $(dir $@)
	$(PYTHON) scripts/remote_overlay_pack.py linker $< $@
$(BUILD_DIR)/$(PROJ_NAME).elf: $(BUILD_DIR)/remote-overlay.ld
# Declared dependency: recover a missing envelope from the exact linked ELF.
$(BUILD_DIR)/remote-overlay.bin: $(BUILD_DIR)/$(PROJ_NAME).elf scripts/remote_overlay_pack.py
	$(PYTHON) scripts/remote_overlay_pack.py linked-payload $< $@
endif

%.elf: $(N64_LIBDIR)/n64.ld
	@mkdir -p $(dir $@)
	@echo "    [LD] $@"
ifeq ($(REMOTE),1)
	$(CXX) -o $@ $(filter-out $(N64_LIBDIR)/n64.ld $(BUILD_DIR)/remote-overlay.ld src/diagnostic_empty_memory.ld src/covered_fulladd_diagnostic_layout.ld,$^) -lc $(patsubst %,-Wl$(COMMA)%,$(LDFLAGS)) -Wl,-Map=$(BUILD_DIR)/$(notdir $(basename $@)).map -Wl,--defsym=remote_overlay_crc=0
	$(N64_OBJCOPY) --dump-section .remote_overlay=$(BUILD_DIR)/remote-overlay-first.bin $@
	crc=$$($(PYTHON) scripts/remote_overlay_pack.py crc $(BUILD_DIR)/remote-overlay-first.bin) && $(CXX) -o $@ $(filter-out $(N64_LIBDIR)/n64.ld $(BUILD_DIR)/remote-overlay.ld src/diagnostic_empty_memory.ld src/covered_fulladd_diagnostic_layout.ld,$^) -lc $(patsubst %,-Wl$(COMMA)%,$(LDFLAGS)) -Wl,-Map=$(BUILD_DIR)/$(notdir $(basename $@)).map -Wl,--defsym=remote_overlay_crc=$$crc
	$(N64_OBJCOPY) --dump-section .remote_overlay=$(BUILD_DIR)/remote-overlay-final.bin $@
	$(PYTHON) scripts/remote_overlay_pack.py payload $@ $(BUILD_DIR)/remote-overlay-first.bin $(BUILD_DIR)/remote-overlay-final.bin $(BUILD_DIR)/remote-overlay-verified.bin
else
	$(CXX) -o $@ $(filter-out $(N64_LIBDIR)/n64.ld src/irq_tag_layout.ld src/diagnostic_empty_memory.ld src/covered_fulladd_diagnostic_layout.ld,$^) -lc $(patsubst %,-Wl$(COMMA)%,$(LDFLAGS)) -Wl,-Map=$(BUILD_DIR)/$(notdir $(basename $@)).map
endif
	$(N64_SIZE) -G $@

.SILENT:

all: $(PROJ_NAME).z64

$(BUILD_DIR)/$(PROJ_NAME).elf: $(OFILES)

$(OFILES): $(HFILES)

clean:
	rm -rf $(BUILD_DIR) $(PROJ_NAME).z64

.PHONY: all clean
