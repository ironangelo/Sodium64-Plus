# Diagnostic guest cached-alias parity (private candidate)

The ordinary retail binary does not change. PROFILE, HW_PROFILE, and REMOTE already admit only exact 8 MiB IPL3 boot information. Previous diagnostic layout placed SRAM/WRAM at odd physical 4 KiB pages, causing C=3 guest WRAM TLB mappings to disagree with KSEG0 virtual D-cache set bit 12. Align diagnostic SRAM and WRAM to 8 KiB and reserve only the read-only empty guest TLB pair in an admitted upper lease. No quality/FPS policy or guest CPU/PPU/audio timing is modified.

Physical owners (half-open; exclusive by exact build flags):
* Base ordinary low firmware: strict end <= 0x000b5200; fixed Mode7, renderer, audio and ROM/JIT areas remain existing base-RAM leases.
* R61 resident DSP/snapshot 0x400000..0x4340a0 and 0x438000..0x440000.
* REMOTE transport, save bridge, scratch, RDP and cadence status 0x440000..0x442000; overlay+guards 0x442000..0x448000.
* PROFILE/HW ring/header+guards 0x448000..0x44d000, mutually exclusive with REMOTE.
* New diagnostic empty guard 0x44dfe0..0x44e000, read-only placeholder 0x44e000..0x450000, guard 0x450000..0x450020. The linker assigns symbols but no upper PT_LOAD or BSS is allocated. The cold resident boot tail call retires all 516 cache lines with hit writeback-invalidate, clears exactly 8192 bytes via KSEG1, writes both guards, syncs and verifies every 64-bit zero and guard word; failure never returns to start guest execution. Guards are boot readback evidence, not a continuous guard monitor. The overlay-ready word still denotes the separately verified overlay only, not guest admission.

Low diagnostic SRAM = 0x8008c000, WRAM = 0x80094000, end PROFILE/HW 0x800b4000, REMOTE 0x800b4130. Every original ordinary code symbol and RSP start address is retained; only appended cold helper, SRAM/WRAM/empty addresses, linker end/GP and stock REMOTE's trailing HDMA/boot BSS references change. This avoids moving existing PPU helpers into the upper overlay. Guest empty pair maps valid/global/C=3/D=0 and modification exception discards writes. Warm/dirty lease initialization is checked synthetically; physical cache behavior, boot, matched A/A FPS/fidelity and any use in future private route-specific instruments are NOT established by these tests.

Build unchanged standard targets (on Windows add the established SHELL=C:/msys64/usr/bin/sh.exe, N64_INST=C:/n64-toolchain, PATH and CC environment): make; make PROFILE=1 BUILD_DIR=build_profile PROJ_NAME=sodium64-profile; make HW_PROFILE=1 HW_PROFILE_WARMUP=25 BUILD_DIR=build_hw PROJ_NAME=sodium64-hw; make REMOTE=1.

Use scripts/test_profile_owners.py, scripts/test_remote_bridge.py, scripts/test_remote_overlay_boot.py and scripts/test_diagnostic_empty_lease.py (takes exact pre-change diagnostic ELF for comparative mapper proof; run --help for invocation). Do not use ordinary cart/save or normal SD for physical testing. The source-qualified diagnostics require separate root-authorized native A/A using private disposable seed/source identity. No retail compatibility or cadence claim follows from diagnostic-only alignment.
