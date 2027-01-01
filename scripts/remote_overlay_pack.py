#!/usr/bin/env python3
"""Pack the source-controlled REMOTE-only upper lease after exact boot admission."""
import sys,struct,zlib
from pathlib import Path
START,END=0x80442040,0x80446000
SIZE=END-START
ROM_OFFSET=0xf0000
def replace(s,a,b):
    if s.count(a)!=1: raise ValueError("unsupported SDK linker script: "+a)
    return s.replace(a,b)
def linker(src,out):
    t=Path(src).read_text(encoding="utf-8")
    t=replace(t,"        *(.text)\n","        *(EXCLUDE_FILE (*remote_control_c.o) .text)\n        KEEP(*(.remote_overlay_boot))\n".replace("\\n","\n"))
    t=replace(t,"        *(.rodata)\n","        *(EXCLUDE_FILE (*remote_control_c.o) .rodata)\n".replace("\\n","\n"))
    t=replace(t,"        *(.rodata.*)\n","        *(EXCLUDE_FILE (*remote_control_c.o) .rodata.*)\n".replace("\\n","\n"))
    t=replace(t,"    end = .;", """    end = .;
    /* Not an IPL3 PT_LOAD: app guard and bounded PI/CRC loader own this lease. */
    .remote_overlay 0x80442040 : {
        KEEP(*remote_control_c.o(.text))
        KEEP(*remote_control_c.o(.rodata .rodata.*))
        remote_overlay_code_end = .;
        . = 0x3fc0;
    } :NONE
    ASSERT(ADDR(.remote_overlay) == 0x80442040 && SIZEOF(.remote_overlay)==0x3fc0, "invalid bench overlay range")
    ASSERT(remote_overlay_code_end <= 0x80446000, "bench overlay overflow")
    ASSERT(remote_overlay_boot < 0x800b5200 && remote_overlay_ready < 0x800b5200, "bench overlay loader must be resident")
    ASSERT(remote_boot_ram_bytes < 0x800b5200 && remote_boot_tv_type < 0x800b5200, "bench boot configuration must be resident")
""")
    Path(out).write_text(t,encoding="utf-8",newline="\n")
def elf_meta(path):
    b=Path(path).read_bytes()
    assert b[:6]==b"\x7fELF\x01\x02"
    h=struct.unpack_from(">16sHHIIIIIHHHHHH",b)
    ph=[struct.unpack_from(">8I",b,h[5]+i*h[9]) for i in range(h[10])]
    for typ,off,va,pa,fs,ms,flags,align in ph:
        if typ==1 and ms:
            assert (va&0x1fffffff)+ms<=0x400000 and (pa&0x1fffffff)+ms<=0x400000
    sections=[struct.unpack_from(">10I",b,h[6]+i*h[11]) for i in range(h[12])]
    sy={}
    for s in sections:
        if s[1]!=2:continue
        st=sections[s[6]];names=b[st[4]:st[4]+st[5]]
        for off in range(s[4],s[4]+s[5],s[9]):
            no,v,_,_,_,idx=struct.unpack_from(">IIIBBH",b,off)
            if no and idx:sy[names[no:names.index(0,no)].decode()]=v
    return sy
def crc(path):
    b=Path(path).read_bytes()
    assert len(b)==SIZE
    return zlib.crc32(b)
def linked_upper(elf):
    raw=Path(elf).read_bytes(); sy=elf_meta(elf)
    h=struct.unpack_from(">16sHHIIIIIHHHHHH",raw)
    sections=[struct.unpack_from(">10I",raw,h[6]+i*h[11]) for i in range(h[12])]
    names_section=sections[h[13]]; names=raw[names_section[4]:names_section[4]+names_section[5]]
    upper=[s for s in sections if names[s[0]:names.index(0,s[0])]==b".remote_overlay"]
    assert len(upper)==1
    sec=upper[0]
    assert sec[1]==1 and sec[2]&2 and sec[3]==START and sec[5]==SIZE
    b=raw[sec[4]:sec[4]+sec[5]]; digest=zlib.crc32(b)
    assert len(b)==SIZE and sy["remote_overlay_crc"]==digest
    assert sy["remote_overlay_code_end"]<=END
    assert all(START<=sy[k]<END for k in ("remote_control_init","remote_control_frame","remote_control_idle","remote_process_request"))
    assert sy["__bss_end"]<=0x800b5200
    return b

def linked_payload(elf,out):
    b=linked_upper(elf)
    Path(out).write_bytes(struct.pack(">4I",0x5336344f,1,SIZE,zlib.crc32(b))+bytes(48)+b)

def payload(elf,first,final,out):
    a,b=Path(first).read_bytes(),Path(final).read_bytes()
    assert len(a)==len(b)==SIZE and a==b,"CRC relink changed upper payload"
    assert b==linked_upper(elf),"upper ELF section differs from CRC-relinked payload"
    linked_payload(elf,out)
def load_segment(raw):
    h=struct.unpack_from(">16sHHIIIIIHHHHHH",raw)
    loads=[struct.unpack_from(">8I",raw,h[5]+i*h[9]) for i in range(h[10]) if struct.unpack_from(">I",raw,h[5]+i*h[9])[0]==1]
    assert len(loads)==1
    return loads[0]
def lz4_block(src,limit):
    # SDK compression mode 1 emits a raw LZ4 block. Compare exact resident bytes.
    out=bytearray(); i=0
    def length(n):
        nonlocal i
        if n==15:
            while True:
                x=src[i]; i+=1; n+=x
                if x!=255:break
        return n
    while i<len(src):
        token=src[i]; i+=1; n=length(token>>4)
        assert i+n<=len(src) and len(out)+n<=limit
        out+=src[i:i+n]; i+=n
        if i==len(src):break
        assert i+2<=len(src)
        off=int.from_bytes(src[i:i+2],"little"); i+=2; n=length(token&15)+4
        assert 0<off<=len(out) and len(out)+n<=limit
        for _ in range(n):out.append(out[-off])
    assert len(out)==limit
    return bytes(out)
def verify_rom(rom,elf,overlay,uncompressed):
    r=Path(rom).read_bytes();e=Path(elf).read_bytes();o=Path(overlay).read_bytes()
    assert 0xf4000<=len(r)<=0x102000 and r[:4]==bytes.fromhex("80371240")
    assert len(o)==0x4000 and r[ROM_OFFSET:ROM_OFFSET+len(o)]==o
    assert struct.unpack_from(">4I",o)==(0x5336344f,1,SIZE,zlib.crc32(o[64:]))
    assert not any(o[16:64])
    assert o[64:]==linked_upper(uncompressed),"ROM overlay differs from linked upper section"
    assert r.find(e)>=0 and r.find(e)<ROM_OFFSET and r.find(e)+len(e)<=ROM_OFFSET
    elf_meta(elf); elf_meta(uncompressed)
    u=Path(uncompressed).read_bytes(); a,b=load_segment(u),load_segment(e)
    assert a[3]==b[3] and a[5]==b[5] and b[6]==(a[6]|0x1000)
    assert a[2]==a[3] and b[2]>=b[3] and b[2]+b[4]<=a[3]+a[5]
    assert lz4_block(e[b[1]:b[1]+b[4]],a[4])==u[a[1]:a[1]+a[4]]
if __name__=="__main__":
    cmd=sys.argv[1]
    if cmd=="linker":linker(*sys.argv[2:])
    elif cmd=="crc":print(hex(crc(sys.argv[2])))
    elif cmd=="payload":payload(*sys.argv[2:])
    elif cmd=="linked-payload":linked_payload(*sys.argv[2:])
    elif cmd=="verify-rom":verify_rom(*sys.argv[2:])
    else:raise ValueError(cmd)
