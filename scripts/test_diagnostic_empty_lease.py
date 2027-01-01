#!/usr/bin/env python3
"""Exact linked guest mapping and cold/warm diagnostic lease checks; no hardware."""
from pathlib import Path
import sys,struct,json,hashlib,argparse
from linked_cpu_regression import CPU,load_elf,RETURN,sx32
h=lambda x:hashlib.sha256(x.read_bytes()).hexdigest()
ELO,LO,HI,EHI=0x44dfe0,0x44e000,0x450000,0x450020
CANARY=bytes.fromhex('454d5054')*8
class LeaseCPU(CPU):
 def __init__(self,mem,s,seed,corrupt=None):
  super().__init__(mem.copy());self.s=s;self.corrupt=corrupt;self.pattern(23)
  self.memory.update(enumerate(bytes([seed])*(EHI-ELO),ELO))
  self.memory[ELO-1]=0xB7;self.memory[EHI]=0x7B
 def write(self,a,v,size=4):
  p=a&0x1fffffff
  if self.corrupt is not None and p==self.corrupt:v^=1
  super().write(a,v,size)
def header(mem,mode,typ,sram):
 # Valid checksum complement and distinct vectors at only selected synthetic header.
 off=0x10104000+(0x7fc0 if mode=='lo' else 0xffc0)
 data=bytearray(64);data[0x15]=0x20 if mode=='lo' else 0x21;data[0x16]=typ;data[0x17]=10 if mode=='lo' else 11;data[0x18]=sram
 data[0x1c:0x20]=bytes.fromhex('1234edcb');data[0x20:0x24]=bytes.fromhex('01020304');data[0x3c:0x40]=bytes.fromhex('80008000');mem.update(enumerate(data,off))
def mapped(mem,s,mode,typ,sram):
 c=CPU(mem.copy());c.pattern();header(c.memory,mode,typ,sram);c.execute(s['memory_init'],max_steps=500000)
 return [c.read(s['memory_map']+a//0x800)for a in range(0,0x1000000,0x2000)]
def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--variant',nargs=4,action='append',metavar=('NAME','NEW_ELF','PRIOR_ELF','ROM'),required=True)
    parser.add_argument('--normal-elf',type=Path,required=True)
    parser.add_argument('--prior-normal-elf',type=Path,required=True)
    parser.add_argument('--normal-rom',type=Path,required=True)
    parser.add_argument('--prior-normal-rom',type=Path,required=True)
    parser.add_argument('--json-output',type=Path,required=True)
    args=parser.parse_args()
    rows=[]
    for v,new,prior,rom in args.variant:
     path=Path(new);mem,s=load_elf(path);base,t=load_elf(prior)
     assert s['sram']==0x8008c000 and s['wram']==0x80094000 and s['empty']==0x8044e000
     assert s['__bss_end']<=0x800b5200 and not any(ELO<=a<EHI for a in mem)
     assert s['diagnostic_empty_init']==s['fixed_add_end']
     for bank in ('rsp_main','rsp_mode7','rsp_clip','rsp_zrows','rsp_sharedhalf'):
      for area in ('text','data'):
       k=bank+'_'+area+'_start'
       if k in s:
        z=bank+'_'+area+'_end';assert s[k]==t[k] and s[z]==t[z]
        assert bytes(mem.get(a,0)for a in range(s[k]&0x1fffffff,s[z]&0x1fffffff))==bytes(base.get(a,0)for a in range(t[k]&0x1fffffff,t[z]&0x1fffffff))
     # Own every changed address. New code only appended; only known low BSS and linker sentinels shift.
     symbols={k:[hex(t[k]),hex(s[k])]for k in sorted(s.keys()&t.keys()) if s[k]!=t[k]}
     code_shifts={k:x for k,x in symbols.items() if 0x80000400<=t[k]<t['__bss_start'] and not k.startswith('__')}
     assert not code_shifts,(v,code_shifts)
     # Actual fail-closed readback catches empty and both guard write faults.
     for seed in (0,0xcc,0xff):
      c=LeaseCPU(mem,s,seed); saved=c.regs.copy(),c.hi,c.lo;c.execute(s['diagnostic_empty_init'])
      assert c.blob(LO,HI-LO)==bytes(HI-LO) and c.blob(ELO,32)==c.blob(HI,32)==CANARY
      assert c.memory[ELO-1]==0xB7 and c.memory[EHI]==0x7B
      assert c.cache_ops==[(0x15,0x80000000+i)for i in range(ELO,EHI,16)]
      assert len(c.memory_writes)==1040 and all(ELO<=a<a+n<=EHI for a,n,x in c.memory_writes)
      assert c.regs[8]==8 and all(c.regs[i]==saved[0][i] for i in (2,3,4,5,6,7,*range(14,32))) and (c.hi,c.lo)==saved[1:]
     for bad in (ELO,LO,HI):
      c=LeaseCPU(mem,s,0xDE,bad);c.execute(s['diagnostic_empty_init'],stop=s['diagnostic_empty_fail'])
     # Every 8KiB map entry in multiple mapper/chip/SRAM states. Only PFNs of WRAM/empty may change.
     cases=[]
     for mode in ('lo','hi'):
      for typ in (0,2,3,5,6):
       for sr in (0,1,5):
        a=mapped(base,t,mode,typ,sr);b=mapped(mem,s,mode,typ,sr)
        wold=t['wram']&0x1fffffff;wnew=s['wram']&0x1fffffff;eold=t['empty']&0x1fffffff;enew=s['empty']&0x1fffffff
        counts={'wram':0,'empty':0,'unchanged':0,'nonzero_invalid_or_special':0,'wram_halves':0,'empty_halves':0}
        for i,(x,y) in enumerate(zip(a,b)):
         va=i*0x2000;pf=(x>>6)<<12;nf=(y>>6)<<12
         if x&0x3f==0x1f and wold<=pf<wold+0x20000:
          assert y&0x3f==0x1f and nf==pf-wold+wnew;counts['wram']+=1
          for half in (0,1):assert ((nf+half*0x1000)^(va+half*0x1000))&0x1000==0;counts['wram_halves']+=1
         elif x&0x3f==0x1b and pf==eold:
          assert y&0x3f==0x1b and nf==enew;counts['empty']+=1
          for half in (0,1):assert ((nf+half*0x1000)^(va+half*0x1000))&0x1000==0;counts['empty_halves']+=1
         else:
          assert x==y,(v,mode,typ,sr,hex(va),hex(x),hex(y));counts['unchanged']+=1
          if not x&2 and x!=0:counts['nonzero_invalid_or_special']+=1
         # No mutable guest alias to empty physical pair, including DSP/SRAM alternate handler tags.
         if y&2 and LO<=nf<HI:assert y&4==0
        assert counts['wram']==144 and counts['wram_halves']==288
        cases.append({'mode':mode,'type':typ,'sram_exponent':sr,**counts})
     c=CPU(mem.copy());c.pattern();c.cp[14]=RETURN-4;c.execute(s['tlbm_exception']);assert c.cp[14]==RETURN and not c.memory_writes
     rows.append({'variant':v,'rom':h(Path(rom)),'elf':h(path),'low_guard_margin':0x800b5200-s['__bss_end'],'common_changed_symbols':symbols,'all_preexisting_code_addresses_unchanged':True,'cold_warm_seeds':3,'bad_guard_empty_fail_path_cases':3,'mapper_cases':cases,'map_entries':len(cases)*2048})
    out={'scope':'Linked CPU model, no hardware/PI timing; synthetic mapper headers; exact old and new ELF comparison','retail_rom_and_elf_exact':h(args.normal_elf)==h(args.prior_normal_elf) and h(args.normal_rom)==h(args.prior_normal_rom),'rows':rows,'all_rsp_banks_identical':True,'empty_read_only':True,'hardware':False}
    args.json_output.write_text(json.dumps(out,indent=2)+'\n')
    assert out['retail_rom_and_elf_exact'];print('PASS',len(rows)*30,'mapper cases,',len(rows)*30*2048,'entries,',len(rows)*6,'cold/warm/failure lease cases')

if __name__=="__main__":
    main()
