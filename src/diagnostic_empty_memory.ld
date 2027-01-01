/* Diagnostic-only, no PT_LOAD or BSS allocation in the upper lease. */
diagnostic_empty_guard_lo = 0x8044dfe0;
empty = 0x8044e000;
diagnostic_empty_end = 0x80450000;
diagnostic_empty_guard_hi = diagnostic_empty_end;
diagnostic_empty_lease_end = 0x80450020;
ASSERT((sram & 0x1fff)==0 && (wram & 0x1fff)==0 && (empty & 0x1fff)==0, "Diagnostic guest cached alias parity")
ASSERT(wram == sram+0x8000 && wram+0x20000 <= __bss_end, "Diagnostic low guest RAM ownership")
ASSERT(__bss_end <= 0x800b5200, "Diagnostic low image guard")
ASSERT(diagnostic_empty_guard_lo >= 0x8044d000 && diagnostic_empty_lease_end <= 0x80800000, "Diagnostic upper empty lease ownership")
ASSERT(diagnostic_empty_init < 0x800b5200, "Diagnostic empty initializer must be resident")
