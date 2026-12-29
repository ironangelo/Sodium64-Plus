#!/usr/bin/env python3
"""Linked fixed section policy: actual MIPS, no ROM/device or timing claim."""
import argparse
from linked_cpu_regression import CPU,load_elf
from test_cpu_relative_branches import check_negative_poll
MASK=0x1fffffff
LEGACY=('layer_set','precision_set','skipped_set','audio_set','underclk_set')
def get(elf):m,s=load_elf(elf);return CPU(m),s
def frame(c,s,marker,cool,status,done):
 c.pattern()
 for k,v,n in [('precision_set',marker,1),('cooldown',cool,1),('sect_status',status,2),('frame_done',done,1),('cur_line',57,2)]:
  c.write(s[k],v,n)
 calls=[]
 c.hooks[s['make_section']]=lambda x:calls.append(x.regs[4]&0xffffffff)
 c.memory_writes.clear();c.execute(s['m7_latched'],stop=s['trigger_hdma'],max_steps=60)
 del c.hooks[s['make_section']]
 state=status-int(bool(status&255));emit=state==0x100 and not done
 assert calls==([57]if emit else [])
 assert c.read(s['sect_status'],2)==(cool>>2 if emit else state)
 assert c.read(s['cooldown'],1)==((cool+1)&255 if emit else cool)
 assert c.read(s['precision_set'],1)==marker
 return (c.regs.copy(),c.cp.copy(),c.hi,c.lo,list(c.memory_writes),calls)
def reset(c,s,marker,cool):
 c.pattern()
 for k,v,n in [('precision_set',marker,1),('cooldown',cool,1),('sect_status',0x1fe,2),('cur_line',262,2),('hvbjoy',0x80,1),('rdnmi',0x80,1),('stat_flags',0x83,1)]:
  c.write(s[k],v,n)
 c.memory_writes.clear();c.execute(s['vblank_end'],stop=s['reload_hdma'],max_steps=60)
 assert c.read(s['cooldown'],1)==16 and c.read(s['sect_status'],2)==0 and c.read(s['cur_line'],2)==0
 assert c.read(s['precision_set'],1)==marker
 return (c.regs.copy(),c.cp.copy(),c.hi,c.lo,list(c.memory_writes))
def table(c,s):
 assert not any(k in s for k in ('menu_items','menu_sets','menu_opts','toggle_opts','menu_loop','layer_str','skipped_str','audio_str','underclk_str'))
 assert c.blob(s['counter_str'],12)==b'FPS COUNTER\0'
 # The retired settings area contains only two bounded code regions
 # around the terminated FPS strings. Check every remaining gap.
 base=s['counter_set']
 first=s['off_str']+len(b'    OFF \0')
 assert first==base+0x92 and c.blob(first,2)==bytes(2)
 h=s['hdma_matrix_select']
 d=s['m7_dirty_page']
 assert h==base+0x30 and h+80==s['on_str']==base+0x80
 assert c.blob(s['counter_str']+12,2)==bytes(2)
 assert c.blob(s['on_str'],18)==b'     ON \0    OFF \0'
 assert d==base+0x94 and s['m7_dirty_select']==d+208
 assert c.blob(d+256,4)==bytes(4) and d+260==base+0x198
 for pc,label in ((s['hdma_ready']+24,'hdma_matrix_select'),(h+64,'hdma_matrix'),
                  (h+72,'hdma_generic_ready'),(d+200,'m7_row'),
                  (d+240,'m7_next'),(d+248,'m7_checked')):
  assert c.read(pc)==0x08000000|((s[label]>>2)&0x3ffffff)
 for pc in (h+68,h+76,d+244,d+252):assert c.read(pc)==0
 start=s['cpu_try_negative_poll']
 end=s['negative_poll_exit']+8
 assert start==s['set_counter']+16 and end==start+200==s['menu_close']
 assert end+8==s['draw_menu']+408
 def branch(pc,target):
  assert c.read(pc)==0x10000000|(((target-pc-4)//4)&0xffff)
 branch(start-8,s['draw_menu'])
 assert c.read(start-4)==0xa1090000  # sb t1, (t0) in the branch delay slot.
 branch(end,s['menu_return'])
 assert c.read(end+4)==0
 assert c.read(end-8)==0x08000000|((s['cpu_execute']>>2)&0x03ffffff)
 assert c.read(end-4)==0
 check_negative_poll(c.memory,s)
 assert not any(k in s for k in ('precision_str','precision_opts','lower_str','low_str','medium_str','high_str','higher_str','max_str','section_vals'))
def menu(m,s):
 for row in range(5):
  c=CPU(m.copy());joy=s['joybus_cmd']&MASK
  injected=[(row*73+i*57)&255 for i in range(len(LEGACY))]
  for k,v in zip(LEGACY,injected):c.write(s[k],v,1)
  c.memory[joy+2]=0;c.memory[s['frame_count']&MASK]=0
  # A settings trip cannot change SPC timing or invalidate published JIT targets.
  clock=[21,42,0,255,5][row]
  c.write(s['apu_clock'],clock,1)
  for k in ('jit_lookup','jit_lookup_live_groups'):c.write(s[k],0x12345678)
  if 'remote_frame_bridge'in s:c.hooks[s['remote_frame_bridge']]=lambda x:None
  start=s['counter_set']+0x92
  saved=c.blob(start,0x198-0x92)
  code=s['set_counter']
  saved_code=c.blob(code,s['menu_close']+8-code)
  def update(buttons):
   seq=iter(buttons);pc=s['get_pressed']
   def sample(x):
    v=next(seq,None);assert v is not None,'unexpected menu input'
    x.memory[joy+4]=v;x.before_instruction[pc]=sample
   c.pattern();c.regs[4]=c.read(s['framebuffer']);c.before_instruction[pc]=sample
   c.execute(s['update_menu'],stop=s['menu_return'])
   assert c.blob(start,len(saved))==saved
   assert c.blob(code,len(saved_code))==saved_code
   del c.before_instruction[pc];assert next(seq,None)is None
  update([0]);assert c.read(s['counter_set'],1)==0
  # Every attempted up/down stays on the single FPS row; toggle and bound test.
  buttons=[0x10]+[0,8]*row+[0,4]*row+[0,1,0,1,0,0x10];update(buttons)
  assert c.read(s['counter_set'],1)==4
  # Toggle off without touching any emulation or JIT settings.
  update([0]);update([0x10,0,2,0,2,0,0x10]);assert c.read(s['counter_set'],1)==0
  assert [c.read(s[k],1)for k in LEGACY]==injected and c.read(s['apu_clock'],1)==clock
  for k in ('jit_lookup','jit_lookup_live_groups'):assert c.read(s[k])==0x12345678
def main():
 p=argparse.ArgumentParser();p.add_argument('elf');p.add_argument('--baseline');p.add_argument('--menu',action='store_true');a=p.parse_args()
 c,s=get(a.elf);table(c,s);base=bs=None
 if a.baseline:base,bs=get(a.baseline)
 cases=0
 for i in range(256):
  marker=(73*i)&255
  v=frame(c,s,marker,i,0x100,0)
  if base:assert v==frame(base,bs,8,i,0x100,0),(i,'emit')
  v=reset(c,s,marker,i)
  if base:assert v==reset(base,bs,8,i),(i,'reset')
  cases+=2
 for dirty in (0,1):
  for low in range(256):
   for done in (0,1):
    status=(dirty<<8)|low;marker=(low+57)&255
    v=frame(c,s,marker,low^0x9f,status,done)
    if base:assert v==frame(base,bs,8,low^0x9f,status,done),(status,done)
    cases+=1
 if a.menu:
  m,s=load_elf(a.elf);menu(m,s)
 print(f'FIXED_SECTION_POLICY PASS policy_cases={cases} legacy_values=256 menu_rows={1 if a.menu else 0} exact_baseline={bool(base)}; no native timing claim')
if __name__=='__main__':main()
