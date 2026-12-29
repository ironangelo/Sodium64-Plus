#!/usr/bin/env python3
"""Actual linked no-skip / fixed layer default, stale marker invariance; no device."""
import argparse,json
from linked_cpu_regression import CPU,load_elf,sx32
from test_palette_epoch_lifecycle import arm,begin,values,words
MASK=0x1fffffff

def delivered(c,s,name,offset,stale):
 # A historical control zeroed one obsolete byte. Prove that exact write
 # before comparing the rest of the ordered trace. New code never writes it.
 address=s['frame_count']-offset
 writes=c.memory_writes.copy()
 hits=[x for x in writes if x[0]<=address&MASK<x[0]+x[1]]
 if name in s:
  assert s[name]==address and hits==[(address&MASK,1,0)] and c.read(address,1)==0
  writes.remove(hits[0])
 else:
  assert not hits and c.read(address,1)==stale
 return writes

def vi(c,s,marker,stale,fc,fb):
 c.pattern();c.allow_rcp_writes=True
 for k,v,n in [('skipped_set',marker,1),('frame_count',fc,1),('framebuffer',fb,4)]:c.write(s[k],v,n)
 c.write(s['frame_count']-2,stale,1)
 if 'remote_presentations' in s:c.write(s['remote_presentations'],0x12345678)
 c.memory_writes.clear();before=c.steps
 assert c.execute(s['check_frame'],stop=s['input_update'],max_steps=80)=='return'
 assert c.read(s['frame_count'],1)==max(0,fc-1)
 vi=[x for x in c.memory_writes if x[0]==0x04400004]
 assert len(vi)==int(bool(fc))
 if fc:assert vi[0][2]==c.read(s['framebuffer'])
 else:assert c.read(s['framebuffer'])==fb
 if 'remote_presentations' in s:assert c.read(s['remote_presentations'])==0x12345678+int(bool(fc))
 return delivered(c,s,'skip_native',2,stale),c.steps-before

def mask(c,s,marker,layer,fc,fps,slot,line,blank):
 c.pattern();c.allow_rcp_writes=True
 for k,v,n in [('skipped_set',marker,1),('layer_set',layer,1),('frame_count',fc,1),('fps_emulate',fps,1),('cur_line',line,2),('vblank_line',225,1),('frame_done',blank,1),('fb_border',8,1)]:c.write(s[k],v,n)
 c.regs[8]=0x80;c.regs[9]=sx32(0xa4300000);c.regs[13]=slot;c.regs[14]=slot^4
 c.memory_writes.clear();before=c.steps
 assert c.execute(s['frame_mask'],stop=s['vram_copy_list'],max_steps=200)=='return'
 assert c.read(s['frame_count'],1)==fc+1 and c.read(s['fps_emulate'],1)==((fps+1)&255)
 writes=c.memory_writes.copy();dmem=[x for x in writes if 0x04000000<=x[0]<0x04001000]
 assert len(dmem)==7 and dmem[0][2]==0 and dmem[2][2]==((max(line,225) if blank else line)-1)
 assert dmem[3][2]==c.read(s['sect_queues']+slot) and dmem[4][2]==c.read(s['oam_queues']+slot)
 return writes,c.steps-before

def submit(c,s,marker,stale,slot):
 c.allow_rcp_writes=True;c.pattern();values(c,s,words);begin(c,s,slot);arm(c,s,slot)
 c.write(s['skipped_set'],marker,1);c.write(s['frame_count']-1,stale,1)
 c.memory_writes.clear();before=c.steps
 assert c.execute(s['rsp_frame'],stop=s['palette_ready'],max_steps=40000)=='return'
 assert c.read(s['queue_id'],1)==(slot^4) and c.read(s['suffix_submit_end'])==c.read(s['sect_queues']+slot)+128
 return delivered(c,s,'skip_emulate',1,stale),c.steps-before

def main():
 p=argparse.ArgumentParser();p.add_argument('base');p.add_argument('candidate',nargs='?');a=p.parse_args();A,sa=load_elf(a.base);B,sb=load_elf(a.candidate or a.base)
 assert all(name not in sb for name in ('skip_native','skip_emulate','ignore_frame','skip_reset'))
 fb=int.from_bytes(bytes(A[(sa['framebuffer']&MASK)+i] for i in range(4)),'big');frames=[fb+i*0x20d00 for i in range(3)]
 ca=CPU(A.copy());cb=CPU(B.copy());counts={};gain={}
 for i in range(256):
  f=frames[i%3];fc=i%3;aa=vi(ca,sa,0,0,fc,f);bb=vi(cb,sb,i,255-i,fc,f);assert aa[0]==bb[0],('vi',i,aa,bb);counts['vi']=i+1;gain['vi']=aa[1]-bb[1]
 for i in range(256):
  args=(i%3,(i*31)&255,(i&1)*4,218+(i%4)*7,(i>>1)&1)
  aa=mask(ca,sa,0,0,*args);bb=mask(cb,sb,i,255-i,*args);assert aa[0]==bb[0],('mask',i,aa,bb);counts['mask']=i+1;gain['mask']=aa[1]-bb[1]
 for slot in (0,4):
  for marker,stale in ((0,0),(4,1),(8,255),(12,2),(255,128)):
   x,y=CPU(A.copy()),CPU(B.copy());aa=submit(x,sa,0,0,slot);bb=submit(y,sb,marker,stale,slot);assert aa[0]==bb[0],('submit',slot,marker,len(aa[0]),len(bb[0]));counts['submit']=counts.get('submit',0)+1;gain['submit']=aa[1]-bb[1]
 print(json.dumps(dict(passed=True,cases=counts,example_linked_words_saved=gain,legacy_markers_observed=False,scope='Linked MIPS only, no native timing'),indent=2))
if __name__=='__main__':main()
