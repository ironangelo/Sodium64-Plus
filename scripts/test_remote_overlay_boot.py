#!/usr/bin/env python3
"""Synthetic linked standard REMOTE overlay boot contract, not a physical PI model."""
import struct
import sys
import zlib
from pathlib import Path
from linked_cpu_regression import CPU, load_elf, sx32, RETURN

LOW, HIGH = 0x442000, 0x448000
PAYLOAD, LENGTH = 0x442040, 0x3FC0
CART_HEADER, CART_PAYLOAD = 0x100F0000, 0x100F0040
PI = 0x04600000
CANARY = bytes.fromhex('4f564c31') * 8

class Rejected(Exception):
    pass


def linked_contract(elf, rom):
    raw = Path(elf).read_bytes()
    h = struct.unpack_from('>16sHHIIIIIHHHHHH', raw)
    assert raw[:6] == b'\x7fELF\x01\x02'
    for i in range(h[10]):
        t, off, va, pa, fs, ms, flags, align = struct.unpack_from('>8I', raw, h[5]+h[9]*i)
        if t == 1 and ms:
            assert (pa&0x1fffffff)+ms <= 0x400000
            assert (va&0x1fffffff)+ms <= 0x400000
    mem, sym = load_elf(elf)
    cpu = CPU(mem)
    upper = cpu.blob(0x80442040, LENGTH)
    assert len(upper) == LENGTH
    assert sym['read_rddivl'] < 0x800b5200
    assert sym['remote_init_bridge'] < 0x800b5200
    assert sym['remote_overlay_code_end'] <= 0x80446000
    assert sym['remote_overlay_crc'] == zlib.crc32(upper)
    for name in ('remote_overlay_boot', 'remote_overlay_fail', 'remote_overlay_ready'):
        assert 0x80000400 <= sym[name] < 0x800B5200
    hook = sym['remote_upper_initialized']
    assert cpu.read(hook)==0x0000000f
    assert cpu.read(hook+4) == 0x0C000000 | ((sym['remote_overlay_boot'] & 0x0fffffff) >> 2)
    assert cpu.read(hook+8)==0
    artifact = Path(rom).read_bytes()
    assert len(artifact) <= 0x102000 and len(artifact) >= 0xF4000
    envelope = artifact[0xF0000:0xF4000]
    assert struct.unpack_from('>4I', envelope) == (0x5336344F,1,LENGTH,zlib.crc32(upper))
    assert not any(envelope[16:64]) and envelope[64:] == upper
    return mem, sym, envelope


class BootCPU(CPU):
    def __init__(self, memory, symbols, envelope, *, ram=0x800000,
                 header_fault=None, pi_fault=None, payload_fault=None, guard_fault=False):
        super().__init__(memory.copy())
        self.symbols = symbols
        self.envelope = bytearray(envelope)
        if header_fault is not None:
            self.envelope[header_fault] ^= 1
        self.pi_fault = pi_fault
        self.payload_fault = payload_fault
        self.guard_fault = guard_fault
        self.dma = None
        self.pi_writes = []
        self.upper_reads = 0
        self.cart_reads = 0
        self.range_writes = 0
        self.empty_writes = 0
        self.has_empty = 'diagnostic_empty_init' in symbols
        self.memory.update(enumerate(bytes([0xCD])*0x2040,0x44dfe0))
        self.memory[0x44dfdf]=0xA6; self.memory[0x450020]=0x6A
        self.pi_reads = 0
        self.busy_left = 2
        self.allow_rcp_writes = True
        self.cp[9] = lambda step: (0xFFFFFF00 + step*(1000000 if pi_fault in ('before-stuck','after-stuck') else 1)) & 0xffffffff
        self.memory.update(enumerate(bytes([0xCC])*(HIGH-LOW), LOW))
        self.memory[LOW-1] = 0xA5
        self.memory[HIGH] = 0x5A
        self.memory.update(enumerate(ram.to_bytes(4,'big'), symbols['remote_boot_ram_bytes']&0x1fffffff))
        self.pattern(17)
        self.regs[31] = sx32(RETURN)
        self.hooks[symbols['remote_overlay_fail']] = self.reject

    def reject(self, cpu):
        raise Rejected()

    def read(self, address, size=4):
        p = address & 0x1fffffff
        if LOW <= p < HIGH:
            self.upper_reads += 1
        if CART_HEADER <= p < CART_HEADER+0x4000:
            self.cart_reads += 1
            off = p-CART_HEADER
            assert off+size <= 0x40, 'CPU cart read outside fixed header'
            return int.from_bytes(self.envelope[off:off+size], 'big')
        if p == PI+0x10:
            self.pi_reads += 1
            if self.dma is None:
                return 1 if self.pi_fault=='before-stuck' else 4 if self.pi_fault=='before-error' else 0
            if self.pi_fault=='after-stuck': return 1
            if self.busy_left:
                self.busy_left -= 1
                return 1
            return 4 if self.pi_fault=='after-error' else 0
        return super().read(address,size)

    def write(self, address, value, size=4):
        p = address & 0x1fffffff
        if PI <= p < PI+0x40:
            assert size==4 and p in (PI,PI+4,PI+12)
            self.pi_writes.append((p,value&0xffffffff))
            if p==PI+12:
                assert self.pi_writes==[(PI,PAYLOAD),(PI+4,CART_PAYLOAD),(PI+12,LENGTH-1)]
                assert self.blob(LOW,32)==CANARY and self.blob(HIGH-32,32)==CANARY
                assert self.cache_ops == [(0x15,0x80442000+i) for i in range(0,HIGH-LOW,16)]
                payload = bytearray(self.envelope[64:])
                if self.payload_fault is not None: payload[self.payload_fault] ^= 1
                self.memory.update(enumerate(payload,PAYLOAD))
                if self.guard_fault: self.memory[HIGH-1] ^= 1
                self.dma = tuple(self.pi_writes)
        elif LOW <= p < HIGH:
            assert p+size<=HIGH
            self.range_writes += 1
        elif self.has_empty and 0x44dfe0<=p<0x450020:
            assert p+size<=0x450020
            self.empty_writes += 1
        else:
            assert p == self.symbols['remote_overlay_ready']&0x1fffffff, ('unexpected CPU write',hex(p))
        super().write(address,value,size)


def main_admission(memory, symbols):
    # Exercise real linked main from entry to guard failure or the new hook.
    # No device model beyond IPL3 DMEM boot-info; it has not enabled VI yet.
    for ram in (0,0x400000,0x800001,0x800000):
        cpu=CPU(memory.copy())
        cpu.memory.update(enumerate(ram.to_bytes(4,'big'),0x4000000))
        cpu.memory[0x4000009]=1
        cpu.memory.update(enumerate(bytes([0xC7])*(HIGH-LOW),LOW))
        target=symbols['remote_upper_initialized'] if ram==0x800000 else symbols['remote_boot_ram_rejected']
        cpu.execute(symbols['main'],stop=target,max_steps=20000)
        assert cpu.read(symbols['remote_boot_ram_bytes'])==(ram if ram==0x800000 else 0)
        assert cpu.cp[12]==0
        assert cpu.blob(LOW,HIGH-LOW)==bytes([0xC7])*(HIGH-LOW)
        assert not any(LOW<=a<HIGH or a>=0x4000000 for a,_,_ in cpu.memory_writes)
        if ram==0x800000:
            assert cpu.cache_ops==[(0x15,0x80440000+i)for i in range(0,0x2000,16)]
            assert cpu.blob(0x440000,32)==cpu.blob(0x441fe0,32)==bytes.fromhex('55363447')*8
        else:
            assert not cpu.cache_ops and not any(a>=0x400000 for a,_,_ in cpu.memory_writes)
    print('Real main admission: 4 cases passed',flush=True)

def main(elf, rom):
    memory, symbols, envelope = linked_contract(elf,rom)
    main_admission(memory,symbols)
    tests = [
        ('success',{},True),
        ('4MiB',{'ram':0x400000},False),('unknown',{'ram':0},False),
        ('nonexact',{'ram':0x800001},False),
        *[(f'header-{offset}',{'header_fault':offset},False) for offset in (0,4,8,12,16,60)],
        ('before-stuck',{'pi_fault':'before-stuck'},False),
        ('before-error',{'pi_fault':'before-error'},False),
        ('after-stuck',{'pi_fault':'after-stuck'},False),
        ('after-error',{'pi_fault':'after-error'},False),
        ('payload-crc',{'payload_fault':LENGTH-1},False),
        ('guard-after-dma',{'guard_fault':True},False),
    ]
    for name, options, should_run in tests:
        cpu = BootCPU(memory,symbols,envelope,**options)
        live = cpu.regs[:],cpu.hi,cpu.lo
        try:
            cpu.execute(symbols['remote_overlay_boot'],max_steps=2000000)
            actual = True
        except Rejected:
            actual = False
        assert actual==should_run,name
        assert cpu.memory[LOW-1]==0xA5 and cpu.memory[HIGH]==0x5A
        ready = cpu.read(symbols['remote_overlay_ready'])
        if actual:
            assert ready==0x4F564C31 and cpu.regs[8]==8
            assert cpu.blob(PAYLOAD,LENGTH)==envelope[64:]
            assert cpu.blob(LOW,32)==cpu.blob(HIGH-32,32)==CANARY
            assert cpu.blob(LOW+32,32)==bytes(32)
            assert cpu.blob(PAYLOAD+LENGTH,HIGH-32-(PAYLOAD+LENGTH))==bytes(HIGH-32-(PAYLOAD+LENGTH))
            assert cpu.cache_ops==[(0x15,0x80442000+i)for i in range(0,HIGH-LOW,16)]+[(0x10,0x80442040+i)for i in range(0,LENGTH,32)]+([(0x15,0x8044dfe0+i) for i in range(0,0x2040,16)] if cpu.has_empty else [])
            if cpu.has_empty:
                assert cpu.empty_writes==1040
                assert cpu.blob(0x44e000,0x2000)==bytes(0x2000)
                assert all(cpu.blob(q,32)==bytes.fromhex('454d5054')*8 for q in (0x44dfe0,0x450000))
                assert cpu.memory[0x44dfdf]==0xA6 and cpu.memory[0x450020]==0x6A
            assert all(cpu.regs[i]==live[0][i] for i in (2,3,4,5,6,7,*range(14,32)))
            assert (cpu.hi,cpu.lo)==live[1:]
        else:
            assert ready==0 and not any(op==0x10 for op,_ in cpu.cache_ops)
            assert not cpu.empty_writes and cpu.blob(0x44dfe0,0x2040)==bytes([0xCD])*0x2040
            if name in ('4MiB','unknown','nonexact'):
                assert not cpu.cart_reads and not cpu.pi_reads and not cpu.upper_reads
                assert not cpu.cache_ops and not cpu.range_writes and not cpu.pi_writes
            if name.startswith('header-') or name.startswith('before-'):
                assert not cpu.cache_ops and not cpu.range_writes and not cpu.pi_writes
        print(name,'PASS',flush=True)
    # Execute the actual main hook (sync/JAL/delay slot/return), not only the
    # direct routine. A CRC failure must never return to the next startup step.
    hook=symbols['remote_upper_initialized']
    for fault in (None,LENGTH-1):
        cpu=BootCPU(memory,symbols,envelope,payload_fault=fault)
        try:
            cpu.execute(hook,stop=hook+12,max_steps=2000000)
            actual=True
        except Rejected:actual=False
        assert actual==(fault is None)
        if actual:assert cpu.read(symbols['remote_overlay_ready'])==0x4f564c31 and cpu.regs[8]==8
        else:assert cpu.read(symbols['remote_overlay_ready'])==0
    print(f'Standard REMOTE overlay linked boot: {len(tests)+2} cases passed (synthetic PI model)')

if __name__=='__main__':
    main(sys.argv[1],sys.argv[2])
