#!/usr/bin/env python3
"""Compare fixed full-rate SPC and always-on DSP with the previous default.

Only the old baseline is allowed to consume the old markers; the candidate
must produce identical architectural effects for every legacy byte value.
"""
import argparse
from collections import ChainMap
from linked_cpu_regression import CPU, load_elf

def run(image, kind, ordinal, marker):
    mem,s=image;c=CPU(ChainMap({},mem));c.allow_rcp_writes=(kind=='dsp')
    def put(name,value,width=4,offset=0):c.write(s[name]+offset,value,width)
    c.pattern(ordinal);c.regs[19],c.regs[7]=100000,100200
    put('apu_clock',marker if kind!='dsp' else 21,1)
    put('audio_set',marker if kind=='dsp' else 4,1)
    c.regs[4]=(0x2345,0x00ef,0x00f4,0xffff)[ordinal%4]
    c.regs[5]=ordinal
    if kind=='halt':
        c.regs[16]=0x2345
    if kind=='dsp':
        put('enabled',ordinal,1)
        put('dsp_timer',0 if ordinal&1 else 100,2)
        put('noise_step',0xffff,2)
        put('dsp_pointer',(0xffc,0x1ffc,0x200,0x204)[ordinal%4],2)
        put('dsp_regs',ordinal^0x5a,1,0x3d)
        put('noise_sample',-9123,2)
        for v in range(8):
            off=16*v
            put('counters',((ordinal+v)&3)<<12,2,off)
            put('dsp_pitches',51+v,2,off)
            put('next_steps',0xffff,2,off)
            put('cached_vols',913+v*33,2,off)
            put('cached_vols',-482+v*31,2,off+2)
            for i,value in enumerate((0,-7000+v*17,4050+v*213,121+v*300)):
                put('cur_samples',value,2,off+2*i)
    c.memory_writes.clear();c.cp_writes.clear()
    if kind=='halt':c.execute(s['apu_halted'],stop=s['cpu_execute'])
    elif kind=='dsp':c.execute(s['dsp_sample'],stop=s['apu_execute'])
    else:c.execute(s['apu_'+kind+'8'])
    if kind=='dsp':
        assert c.regs[7]==100200-672
        assert any((addr&0x1fffffff)==((s['dsp_buffer']+(0xffc,0x1ffc,0x200,0x204)[ordinal%4])&0x1fffffff) and width==4 for addr,width,_ in c.memory_writes)
        if ordinal%4<2:assert [a for a,_,_ in c.memory_writes if a in (0x04500000,0x04500004)]==[0x04500000,0x04500004]
    else:assert c.regs[19]==100000-(42 if kind=='halt' else 21)
    return c.regs,c.hi,c.lo,c.cp,c.cp_writes,c.memory_writes,c.steps

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('candidate')
    p.add_argument('--baseline')
    a=p.parse_args();B=load_elf(a.candidate);A=load_elf(a.baseline) if a.baseline else B
    for k in ('read','write','halt','dsp'):
        saved=[]
        for marker in range(256):
            x=run(A,k,marker,4 if k=='dsp' else 21)
            y=run(B,k,marker,marker)
            # Return address at apu_halted's internal call is identical, as
            # are all other live registers and semantic writes.
            assert x[:-1]==y[:-1],(k,marker,[(i,u,v)for i,(u,v)in enumerate(zip(x[0],y[0]))if u!=v],x[5],y[5])
            saved.append(x[-1]-y[-1])
        print(k,len(saved),'host instruction differences',min(saved),max(saved))
    print('FIXED_AUDIO_CLOCK PASS 1024 cases; full GPR/HI/LO/CP0 and writes incl PCM+AI exact')
if __name__=='__main__':main()
