#!/usr/bin/env python3
"""Linked policy and range tests for Mode1 BG1/BG3 plus raster BG2."""
import sys,json
from linked_cpu_regression import CPU,load_elf
from test_suffix_add import range_contract

if __name__ == "__main__":
    mem,sym=load_elf(sys.argv[1])
    live={4:0x13579bdf,12:0x11223344,14:0x55667788}
    class GuardCPU(CPU):
     def read(self,address,size=4):
      p=address&0x1fffffff
      if getattr(self,'monitor',False):
       for lo,hi in self.tracked:
        if lo<=p<hi:
         assert any(a<=p and p+size<=b for a,b in self.allowed),(hex(p),size,self.allowed)
      return super().read(address,size)
    def fixture(side,spans,dummy=True):
     c=GuardCPU(dict(mem));c.allow_rcp_writes=True
     count=len(spans)+1+int(dummy)
     for k,v,n in [('frame_done',0,1),('vblank_line',225,1),('fb_border',8,1),('brightness',16,1),('hcomp_cgram_event_overflow',0,1),('queue_id',side^4,1),('hcomp_cgram_event_count',count,2)]:
      c.write(sym[k],v,n)
     q=c.read(sym['sect_queues']+side);e=c.read(sym['hcomp_cgram_event_queues']+side)
     c.write(sym['hcomp_cgram_event_ptr'],e+count*4)
     c.write(sym['suffix_submit_end'],q+count*64)
     for i in range(count):
      a=q+64*i
      for j in range(64):c.write(a+j,0,1)
      if i==count-1:continue
      end,active=(0,False) if i==0 and dummy else spans[i-int(dummy)]
      c.write(a+40,0x0100,2)
      c.write(a+52,2)
      c.write(a+56,0x25020500 if active else 0x25000500)
      c.write(a+60,1,2)
      c.write(a+62,0x40 if i==0 else 0,1)
      c.write(a+63,end,1)
     for i in range(count):c.write(e+4*i,0x00018000)
     c.write(q+64*count,0xdeadbeef);c.write(e+4*count,0xfeedface)
     other=c.read(sym['sect_queues']+(side^4));oe=c.read(sym['hcomp_cgram_event_queues']+(side^4))
     c.write(other+56,0x25020500);c.write(other+62,224,2);c.write(oe,0x00018000)
     c.tracked=[(x&0x1fffffff,(x&0x1fffffff)+n)for x,n in ((q,0x5000),(other,0x5000),(e,0x18000),(oe,0x18000))]
     c.allowed=[(q&0x1fffffff,(q&0x1fffffff)+count*64),(e&0x1fffffff,(e&0x1fffffff)+count*4)]
     for k,v in live.items():c.regs[k]=v
     c.regs[13]=side;c.memory_writes.clear();return c,q,e,count
    def guard(c,side,accept):
     c.monitor=True;c.memory_writes.clear();start=c.steps
     assert c.execute(sym['mode1_add_spans'],stop=sym['mode1_add_spans_commit' if accept else 'mode1_add_spans_reject'],max_steps=25000)=='return'
     assert not c.memory_writes and not c.cache_ops and not c.cp_writes
     assert all(c.regs[k]==v for k,v in live.items()) and c.regs[13]==side
     return c.steps-start
    accepts=rejects=0;cost=[]
    for side in (0,4):
     for spans,dummy in (([(64,True),(224,False)],True), ([(80,False),(152,True),(224,False)],False), ([(80,False),(144,True),(224,False)],True), ([(152,False),(224,True)],True), ([(1,True),(223,False),(224,True)],True), ([(64,True),(224,False)],False), ([(20,False),(40,True),(80,False),(100,True),(150,False),(170,True),(190,False),(224,True)],True), ([(224,True)],True)):
      c,q,e,count=fixture(side,spans,dummy);steps=guard(c,side,True)
      before=c.blob(q,count*64);c.monitor=False;c.memory_writes.clear();start=c.steps
      assert c.execute(sym['mode1_add_spans_commit'],stop=sym['update_menu'],max_steps=25000)=='return'
      expected=bytearray(before)
      writes=[]
      for i,(_,active) in enumerate(spans,int(dummy)):
       if not active:continue
       for off,v in ((57,7),(58,0),(61,8)):
        expected[64*i+off]=v;writes.append(((q&0x1fffffff)+64*i+off,1,v))
      assert c.blob(q,count*64)==expected
      assert c.memory_writes[:len(writes)]==writes
      assert c.memory_writes[len(writes):]==[(0x04000f40,4,sym['rsp_clip_text_start']),(0x04000de8,4,0x06460848),(0x04000dec,4,0xc0d8f080),(0x04000df0,4,0x09498182),(0x04000df4,4,0xff000000)]
      assert c.read(q+64*count)==0xdeadbeef and c.read(e+4*count)==0xfeedface
      assert all(c.regs[k]==v for k,v in live.items()) and c.regs[13]==side
      accepts+=1;cost.append([side,spans,steps,c.steps-start])
     spans=[(64,True),(224,False)];c,q,e,count=fixture(side,spans)
     mutations=[(sym[k],v,n)for k,v,n in [('frame_done',1,1),('vblank_line',224,1),('fb_border',9,1),('brightness',15,1),('hcomp_cgram_event_overflow',1,1),('queue_id',side,1),('hcomp_cgram_event_count',0,2),('suffix_submit_end',q+1,4),('hcomp_cgram_event_ptr',e+1,4)]]
     for i in range(count-1):
      a=q+i*64
      for off in (36,37,38,39,52,53,54,55,56,58,59,60,61):
       mutations.append((a+off,c.read(a+off,1)^1,1))
     for i in range(count):mutations.append((e+i*4,0x00038000,4))
     mutations.extend([(q+62,0,1),(q+63,64,1),(q+64+62,0x80,1),(q+64+63,0,1),(q+128+63,223,1),(q+count*64-1,1,1),(q+64+57,0,1),(q+64+57,3,1)])
     for a,v,n in mutations:
      c,q,e,count=fixture(side,spans);c.write(a,v,n);guard(c,side,False);rejects+=1
     for spans in ([(224,False)],[(10,True),(20,False),(30,True),(40,False),(50,True),(60,False),(70,True),(80,False),(224,True)],[(64,True),(64,False),(224,False)]):
      c,q,e,count=fixture(side,spans);guard(c,side,False);rejects+=1
    m,s=load_elf(sys.argv[2]);entry,uses_range,markers=range_contract(m,s)
    ranges=0
    for marker in (m for m in markers if uses_range(m)):
     for lo,hi in ((0,64),(80,144),(152,224),(0,1),(223,224),(1,223),(0,224)):
      c=CPU(dict(m));c.regs[9]=0xf2300+8*560+24;c.regs[10]=0x180000+8*560+24;c.regs[11]=224;c.regs[26]=lo;c.regs[27]=hi
      c.write(0xde8,marker,2);c.memory_writes.clear()
      assert c.execute(entry,stop=s['sum_range_ready'],max_steps=30)=='return'
      assert c.regs[9]==0xf2300+8*560+24+lo*560 and c.regs[10]==0x180000+8*560+24+lo*560
      assert c.regs[11]==hi-lo and not c.memory_writes
      ranges+=1
    print(json.dumps(dict(accepts=accepts,read_only_rejects=rejects,range_exact=ranges,cost_instructions=cost)))
