#!/usr/bin/env python3
"""Linked 65C816 pending IRQ and E-mode regression test.

Synthetic memory only. The existing MIPS interpreter executes the actual
linked ELF; no ROM, hardware, private file paths or external baseline needed.
Run this on builds containing the pending IRQ implementation.
"""
import argparse
import itertools
import json
from linked_cpu_regression import CPU, load_elf, sx32, RETURN, MASK32, MASK64


if __name__ == "__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("elf")
    m,s=load_elf(parser.parse_args().elf)
    assert s['opcodes_ed']==s['opcodes_irqpoll'], "IRQ gate must own former ED table"
    modes=[('e',0x100),('16',0),('a8',0x20),('r8',0x10),('8',0x30)]
    cases={}
    def add(k):cases[k]=cases.get(k,0)+1
    def canonical(flags,sy=s):
     if flags&0x100: return sx32(sy['opcodes_e'])
     name={0:'16',0x10:'r8',0x20:'a8',0x30:'8'}[flags&0x30]
     return sx32(sy['opcodes_'+name+('d' if flags&8 else '')])
    def ptr(flags,sy=s):
     return sx32(sy['opcodes_irqpoll']) if (flags&0x1800 or flags&0x404==0x400) else canonical(flags,sy)
    def invariant(c):assert c.regs[22]==ptr(c.regs[20]),(hex(c.regs[20]),hex(c.regs[22]),hex(ptr(c.regs[20])))
    def fresh(mem=m,sy=s,flags=0x34,pc=0x808000):
     c=CPU(mem.copy());c.regs[20]=flags;c.regs[21]=1000;c.regs[19]=(-1000)&MASK64;c.regs[22]=ptr(flags);c.regs[23]=pc;c.regs[31]=sx32(RETURN)
     c.write(sy['stack_ptr'],0x1ff,2);c.write(sy['nmitimen'],0x20,1);c.write(sy['timeup'],0x80 if flags&0x400 else 0,1)
     for v in (0xffe4,0xffe6,0xffea,0xffee,0xfff4,0xfffa,0xfffe):c.write(v,0x78,1);c.write(v+1,0x56,1)
     return c
    c=CPU(m.copy())
    for op in range(256):
     assert c.read(s['opcodes_irqpoll']+8*op)==s['irq_cpu_gate']
    for f in range(0x10000):
     # Actual linked table decoder data independent logical flag interpretation.
     assert c.read(s['opcodes_irqpoll']+(f&0x138)+4)==canonical(f)&MASK32
     add('pure_decode_lookup')

    def original_irq_cases():
        out=[]
        def start(flags=4):
         c=CPU(m.copy());c.regs[20]=flags;c.regs[22]=sx32(s['opcodes_8']);c.regs[21]=1000;c.regs[23]=0x808000;c.regs[31]=sx32(RETURN);c.write(s['nmitimen'],0x20,1);c.write(s['timeup'],0,1);hit=[];c.hooks[s['trigger_nmi']]=lambda x:(hit.append(x.regs[5]),x.regs.__setitem__(20,x.regs[20]|4));return c,hit
        for flags in (0,4,0x204,0x200):
         c,h=start(flags);c.execute(s['vcount_irq'],s['run_line']);assert c.read(s['timeup'],1)==0x80 and not c.regs[20]&0x200 and c.regs[20]&0x400 and bool(h)==(not flags&4);out.append(['vcount',flags,c.regs[20],h])
        for name,code,expected in [('CLI-STA',bytes([0x58,0x85,0x10,0xea]),0x808003),('CLI-SEI',bytes([0x58,0x78,0xea]),0x808002)]:
         c=CPU(m.copy());c.regs[20]=0x434;c.regs[21]=1000;c.regs[19]=-1000&MASK64;c.regs[22]=sx32(s['opcodes_8']);c.regs[23]=0x808000;c.write(s['timeup'],0x80,1);c.write(s['nmitimen'],0x20,1);c.write(s['accumulator']+1,0xA5,1)
         for i,v in enumerate(code):c.write(0x808000+i,v,1)
         hit=[];c.hooks[s['trigger_nmi']]=lambda x:(hit.append((x.regs[5],x.regs[23],x.read(0x10,1),x.regs[20])),x.regs.__setitem__(20,x.regs[20]|4));c.execute(s['cpu_execute'],s['update_mode']);assert hit[0][0]==4 and hit[0][1]==expected
         if name=='CLI-STA':assert hit[0][2]==0xA5
         if name=='CLI-SEI':assert hit[0][3]&4
         out.append([name,hit])
        c,h=start();c.execute(s['vcount_irq'],s['run_line']);c.execute(s['cpu_cli'],s['cpu_execute']);assert c.regs[20]==0xc00;c.regs[8]=sx32(s['opcodes_irqpoll']+0xea*8);c.execute(s['irq_cpu_gate'],s['cpu_irq_dispatch']);assert c.regs[20]==0x1400 and not h;c.regs[31]=sx32(RETURN);c.execute(s['read_timeup']);assert c.regs[2]==0x80 and c.regs[20]==0 and not h;out.append(['CLI-TIMEUP-ack',c.regs[2],c.regs[20],h])
        for opcode in ('cpu_rep','cpu_plp','cpu_rti','cpu_rtie'):
         c=CPU(m.copy());c.regs[20]=0x424|(0x100 if opcode=='cpu_rtie' else 0);c.regs[21]=1000;c.regs[23]=0x808000;c.regs[31]=sx32(RETURN);c.write(s['timeup'],0x80,1);c.write(s['nmitimen'],0x20,1);c.write(s['stack_ptr'],0x1fc,2);c.write(0x1fd,0x20,1);c.write(0x1fe,0x8000,2);c.write(0x200,0x80,1);c.write(0x808001,4,1);h=[];c.hooks[s['trigger_nmi']]=lambda x:(h.append(x.regs[5]),x.regs.__setitem__(20,x.regs[20]|4));c.execute(s[opcode],s['cpu_execute']);assert c.regs[20]&0x400 and not c.regs[20]&0x1804;c.regs[19]=(-1000)&MASK64;c.write(c.regs[23],0xea,1);c.execute(s['cpu_execute'],s['update_mode']);assert h==[4];out.append([opcode,h])
        c,h=start();c.execute(s['vcount_irq'],s['run_line']);c.regs[5]=0;c.regs[31]=sx32(RETURN);c.execute(s['write_nmitimen']);assert c.read(s['timeup'],1)==0 and c.regs[20]==4 and not h;out.append(['NMITIMEN off',c.read(s['timeup'],1),c.regs[20],h]);c,h=start();c.execute(s['vcount_irq'],s['run_line']);c.execute(s['cpu_wai'],s['cpu_execute']);assert c.regs[21]==1000 and c.regs[20]==0x404 and not h;out.append(['WAI already asserted',c.regs[21],c.regs[20],h])
        for op,vec in [('cpu_brk',0xffe6),('cpu_cop',0xffe4),('cpu_brke',0xfffe),('cpu_cope',0xfff4)]:
         c=CPU(m.copy());c.regs[20]=0x1430|(0x100 if op.endswith('e') else 0);c.regs[21]=1000;c.regs[23]=0x808000;c.write(s['stack_ptr'],0x1ff,2);c.write(vec,0,1);c.write(vec+1,0x80,1);c.execute(s[op],s['cpu_execute']);assert c.regs[20]&0x400 and c.regs[20]&4 and not c.regs[20]&0x1800;c.regs[19]=(-1000)&MASK64;c.write(c.regs[23],0xea,1);c.execute(s['cpu_execute'],s['cpu_nop']);out.append([op,c.regs[20]])
        assert len(out)==17
        cases["original_irq"]=len(out)

    original_irq_cases()
    # 80 mode/pend combinations, real opcode dispatch, actual TIMEUP and NMITIMEN.
    for name,fl in modes:
     for d,p,i in itertools.product((0,8),(0,0x400,0xc00,0x1400),(0,4)):
      flags=fl|d|p|i
      c=fresh(flags=flags);c.regs[22]=0x7bad1234;c.execute(s['update_mode'],s['cpu_execute']);invariant(c);add('mode_retag')
      c=fresh(flags=flags);c.write(0x808000,0xea,1)
      if p==0xc00:
       c.execute(s['cpu_execute'],s['cpu_nop']);assert c.regs[8]==sx32((canonical(flags)&MASK32)+0xea*8);assert c.regs[28]==0;assert c.regs[20]&0x1800==0x1000;invariant(c);add('dispatch_ptr')
      elif p==0 or (p==0x400 and i):
       c.execute(s['cpu_execute'],s['cpu_nop']);assert c.regs[8]==sx32((canonical(flags)&MASK32)+0xea*8);invariant(c);assert c.regs[21]==992;add('dispatch_ptr')
      else:
       hit=[];c.hooks[s['trigger_nmi']]=lambda x:(hit.append((x.regs[5],x.regs[21],x.regs[23])),x.regs.__setitem__(20,(x.regs[20]|4)&~8),x.regs.__setitem__(22,canonical((x.regs[20]|4)&~8)))
       c.execute(s['cpu_execute'],s['update_mode']);assert hit==[(4,1000,0x808000)];invariant(c);add('dispatch_take')
      c=fresh(flags=flags);c.pattern();c.regs[20]=flags;c.regs[22]=ptr(flags);c.regs[31]=sx32(RETURN);before=c.regs[:]
      c.execute(s['read_timeup']);assert c.regs[2]==(0x80 if p else 0);assert not c.regs[20]&0x1c00;invariant(c);assert c.read(s['timeup'],1)==0
      assert all(c.regs[k]==before[k] for k in range(32) if k not in (1,2,20,22)),[(k,hex(c.regs[k]),hex(before[k])) for k in range(32) if c.regs[k]!=before[k]]
      add('timeup_ack')
      for en in (0,0x10,0x20,0x30):
       c=fresh(flags=flags);c.regs[5]=en;c.execute(s['write_nmitimen']);assert c.read(s['timeup'],1)==(0x80 if p and en else 0);assert c.regs[20]&0x1c00==(p if en else 0);invariant(c);add('nmitimen')
       c=fresh(flags=flags);c.write(s['nmitimen'],en,1);c.hooks[s['trigger_nmi']]=lambda x:(x.regs.__setitem__(20,(x.regs[20]|4)&~8),x.regs.__setitem__(22,canonical((x.regs[20]|4)&~8)))
       c.execute(s['vcount_irq'],s['run_line']);invariant(c);assert bool(c.regs[20]&0x400)==bool(p or en);add('timer_event')
    # Actual opcode fetch ack bridge (emulating the TLB return only).
    for flags in (0xc30,0x1434,0x430):
     c=fresh(flags=flags,pc=0x4211);c.write(0x4211,0x80,1);off=next(i for i in range(0,32,4)if c.read(s['cpu_execute']+i)==0x22b5fff8)
     def clear(c):
      ra=c.regs[31];c.regs[31]=sx32(RETURN);c.execute(s['read_timeup']);c.regs[31]=ra
     c.before_instruction[s['cpu_execute']+off]=clear;c.execute(s['cpu_execute'],s['cpu_bra']);assert c.regs[8]==sx32(s['opcodes_8']+0x80*8) and not c.regs[20]&0x1c00;invariant(c);add('fetch_ack')
    # E RTI with pending IRQ restores D and I, not E destructive update_mode;
    # actual fetched NOP vectors, no synthetic direct gate.
    for restored in (0x20,0x28,0x24,0x2c):
     c=fresh(flags=0x534);c.write(s['stack_ptr'],0x1fc,2);c.write(0x1fd,restored,1);c.write(0x1fe,0x8000,2)
     c.execute(s['cpu_rtie'],s['cpu_execute']);invariant(c);assert c.regs[20]&0x0c==restored&0x0c
     c.write(c.regs[23],0xea,1)
     if restored&4:c.execute(s['cpu_execute'],s['cpu_nop'])
     else:c.execute(s['cpu_execute'],s['update_mode'])
     add('e_rti_actual')

    # Real immediate ADC/SBC in E mode, both decimal and binary. Independent
    # numeric expectations (including carry, zero and sign bits) and A high-byte
    # preservation. Explicitly check the real D-aware emitted wrapper targets.
    for opcode,a,operand,carry,binary,bcarry,decimal,dcarry in (
        (0x69,0x09,1,0,0x0a,0,0x10,0),
        (0x69,0x99,1,0,0x9a,0,0x00,1),
        (0xe9,0x10,1,1,0x0f,1,0x09,1),
        (0xe9,0x00,1,1,0xff,0,0x99,0),
    ):
        for d in (0,8):
            flags=0x130|d|carry
            c=fresh(flags=flags)
            c.write(s['accumulator'],0x5a00|a,2)
            c.write(0x808000,opcode,1)
            c.write(0x808001,operand,1)
            table=canonical(flags)
            assert c.read(table+8*opcode+4)==s['cpu_adc8e' if opcode==0x69 else 'cpu_sbc8e']
            c.execute(s['cpu_execute'],s['cpu_im8'])
            c.execute(s['cpu_im8'],s['cpu_execute'])
            expected,expected_c=(decimal,dcarry) if d else (binary,bcarry)
            assert c.read(s['accumulator'],2)==0x5a00|expected
            expected_nz=(0x80 if expected&0x80 else 0)|(2 if expected==0 else 0)
            assert c.regs[20]&0x183==(0x100|expected_nz|expected_c)
            assert c.regs[20]&8==d
            assert c.regs[23]==0x808002 and c.regs[21]==984
            invariant(c)
            add('e_decimal_actual')

    # Remove the actual emitted TIMEUP store from a disposable in-memory copy.
    # The masked-event witness must reject this exact mutation; do not suppress
    # unrelated interpreter assertions as an apparently successful negative.
    cpu=CPU(m.copy())
    start=s['irq_vcount_event']
    end=s['irq_vcount_continue']
    stores=[at for at in range(start,end,4)
            if cpu.read(at)>>26==0x28 and ((cpu.read(at)>>16)&31)==8]
    assert len(stores)==1,stores
    def masked_event(mem):
        c=fresh(mem,flags=0x234)
        c.execute(s['vcount_irq'],s['run_line'])
        assert c.read(s['timeup'],1)==0x80, 'masked TIMEUP must latch'
        assert c.regs[20]&0x400 and not c.regs[20]&0x200
    masked_event(m)
    fault=m.copy()
    for i in range(4):
        fault[(stores[0]+i)&MASK32 & 0x1fffffff]=0
    try:
        masked_event(fault)
    except AssertionError as error:
        assert error.args==('masked TIMEUP must latch',),error
    else:
        raise AssertionError('missing TIMEUP store escaped')
    add('negative_timeup_store')
    print('CPU_PENDING_IRQ PASS: '+json.dumps(cases,sort_keys=True))
