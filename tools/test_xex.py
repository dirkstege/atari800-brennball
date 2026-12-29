#!/usr/bin/env python3
"""CPU-level smoke tests with mocked Atari OS. Not a real ANTIC/GTIA emulator."""
from pathlib import Path
import random, struct, sys
sys.path.insert(0,str(Path(__file__).resolve().parents[1]))
from build_xex import build
from tools.asm6502 import OPS

DECODE={code:(m,mode) for (m,mode),code in OPS.items()}
class CPU:
    def __init__(self,xex,record=None,readonly=False,host_device=True,disk_device=False):
        self.mem=bytearray(65536);self.a=self.x=self.y=0;self.sp=255;self.c=self.z=self.n=0;self.count=0
        self.record=record;self.readonly=readonly;self.host_device=host_device;self.disk_device=disk_device;self.openmode=0;self.collision=0;self.rng=random.Random(800)
        off=2;assert xex[:2]==b'\xff\xff'
        self.segments=[]
        while off<len(xex):
            lo,hi=struct.unpack_from('<HH',xex,off);off+=4;size=hi-lo+1
            assert size>0 and off+size<=len(xex)
            self.mem[lo:hi+1]=xex[off:off+size];off+=size;self.segments.append((lo,hi))
        assert off==len(xex)
        self.pc=self.word(0x2e0)
        self.mem[0x278]=self.mem[0x279]=15
        self.mem[0x284]=self.mem[0x285]=1
        self.mem[0x2fc]=255
        for i in range(512): self.mem[0xe000+i]=i%256
    def read(self,addr):
        addr&=65535
        if addr==0xd20a: return self.rng.randrange(256)
        if addr==0xd00e: return self.collision
        if addr==0xd00f: return 0
        return self.mem[addr]
    def write(self,addr,v):
        addr&=65535; self.mem[addr]=v&255
    def word(self,addr): return self.read(addr)|(self.read(addr+1)<<8)
    def set_word(self,addr,value): self.write(addr,value);self.write(addr+1,value>>8)
    def flags(self,v):
        v &=255; self.n=int(v>=128); self.z=int(v==0);return v
    def push(self,v): self.write(0x100+self.sp,v);self.sp=(self.sp-1)&255
    def pull(self): self.sp=(self.sp+1)&255;return self.read(0x100+self.sp)
    def ret(self): self.pc=(self.pull()+(self.pull()<<8)+1)&65535
    def fetch(self): v=self.read(self.pc);self.pc=(self.pc+1)&65535;return v
    def cio(self):
        assert self.x==0x30
        cmd=self.mem[0x372];addr=self.word(0x374);size=self.word(0x378);status=1
        if cmd==12: self.openmode=0
        elif cmd==3:
            name=bytes(self.mem[addr:addr+15]);assert name in (b'H1:BRENNBAL.HI\x9b',b'D1:BRENNBAL.HI\x9b'),name
            mode=self.mem[0x37a]
            if (name[0]==ord('H') and not self.host_device) or (name[0]==ord('D') and not self.disk_device): status=130
            elif mode==4 and self.record is None: status=170
            elif mode==8 and self.readonly: status=135
            else: self.openmode=mode
        elif cmd==7:
            assert self.openmode==4 and size==2
            self.mem[addr:addr+2]=self.record
        elif cmd==11:
            assert self.openmode==8 and size==2
            self.record=bytes(self.mem[addr:addr+2])
        else: raise AssertionError(f'Unexpected CIO command {cmd}')
        self.y=self.flags(status);self.ret()
    def step(self):
        self.count+=1
        # Clock tick stands in for OS VBI so frame waits and sound can complete.
        if self.count%1000==0: self.mem[0x14]=(self.mem[0x14]+1)&255
        if self.pc==0xe456: self.cio();return
        oldpc=self.pc; opcode=self.fetch();m,mode=DECODE[opcode]
        if mode=='imp': addr=None
        elif mode=='imm': addr=self.pc;self.pc+=1
        elif mode=='rel':
            off=self.fetch();addr=(self.pc+(off if off<128 else off-256))&65535
        elif mode in ('zp','zpx','zpy'):
            addr=(self.fetch()+({'zp':0,'zpx':self.x,'zpy':self.y}[mode]))&255
        elif mode in ('abs','absx','absy','ind'):
            addr=self.fetch()|(self.fetch()<<8)
            if mode=='absx': addr+=self.x
            elif mode=='absy': addr+=self.y
            elif mode=='ind': addr=self.word(addr)
            addr&=65535
        elif mode in ('indx','indy'):
            zp=self.fetch()
            if mode=='indx': zp=(zp+self.x)&255
            addr=(self.read(zp)|(self.read((zp+1)&255)<<8))
            if mode=='indy':addr=(addr+self.y)&65535
        else: raise Exception(mode)
        if mode=='rel':
            if {'bcc':not self.c,'bcs':self.c,'beq':self.z,'bne':not self.z,'bmi':self.n,'bpl':not self.n}[m]: self.pc=addr
        elif m=='jmp': self.pc=addr
        elif m=='jsr':
            r=self.pc-1;self.push(r>>8);self.push(r);self.pc=addr
        elif m=='rts': self.ret()
        elif m=='lda': self.a=self.flags(self.read(addr))
        elif m=='ldx': self.x=self.flags(self.read(addr))
        elif m=='ldy': self.y=self.flags(self.read(addr))
        elif m=='sta': self.write(addr,self.a)
        elif m=='stx': self.write(addr,self.x)
        elif m=='sty': self.write(addr,self.y)
        elif m in ('cmp','cpx','cpy'):
            v={'cmp':self.a,'cpx':self.x,'cpy':self.y}[m]-self.read(addr);self.c=int(v>=0);self.flags(v)
        elif m=='adc':
            v=self.a+self.read(addr)+self.c;self.c=int(v>255);self.a=self.flags(v)
        elif m=='sbc':
            v=self.a-self.read(addr)-(1-self.c);self.c=int(v>=0);self.a=self.flags(v)
        elif m in ('and','ora','eor'):
            v=self.read(addr);self.a=self.flags({'and':self.a&v,'ora':self.a|v,'eor':self.a^v}[m])
        elif m in ('inc','dec'):self.write(addr,self.flags(self.read(addr)+(1 if m=='inc' else -1)))
        elif m in ('asl','lsr','rol','ror'):
            v=self.a if mode=='imp' else self.read(addr);oldc=self.c
            if m in ('asl','rol'):self.c=(v>>7)&1;v=(v<<1)|(oldc if m=='rol' else 0)
            else:self.c=v&1;v=(v>>1)|((oldc<<7) if m=='ror' else 0)
            v=self.flags(v)
            if mode=='imp':self.a=v
            else:self.write(addr,v)
        elif m=='clc':self.c=0
        elif m=='sec':self.c=1
        elif m in ('cld','cli','sei','nop'):pass
        elif m=='tax': self.x=self.flags(self.a)
        elif m=='tay': self.y=self.flags(self.a)
        elif m=='txa': self.a=self.flags(self.x)
        elif m=='tya': self.a=self.flags(self.y)
        elif m=='txs': self.sp=self.x
        elif m=='tsx': self.x=self.flags(self.sp)
        elif m=='pha':self.push(self.a)
        elif m=='pla':self.a=self.flags(self.pull())
        elif m=='dex':self.x=self.flags(self.x-1)
        elif m=='dey':self.y=self.flags(self.y-1)
        elif m=='inx':self.x=self.flags(self.x+1)
        elif m=='iny':self.y=self.flags(self.y+1)
        else:raise Exception(f'Unsupported instruction {m} at {oldpc:04x}')
    def until(self,addr,limit=500000):
        for _ in range(limit):
            if self.pc==addr:return
            self.step()
        raise AssertionError(f'Timeout waiting for {addr:04x}, at {self.pc:04x}')
    def row(self,y): return ''.join(chr(32+x) for x in self.mem[0x9c00+y*40:0x9c00+(y+1)*40])

def check_game_init(cpu,labels,mode):
    cpu.mem[0x2fc]=0x1f if mode==1 else 0x1e
    cpu.until(labels['play'])
    assert cpu.mem[0x8ffd]==mode and cpu.mem[0x8fff]==0x94
    assert cpu.word(0x8ff6)==0x6150 and cpu.word(0x230)==0x6036
    assert cpu.mem[0x22f]==62 and cpu.mem[0xd40e]==192
    assert cpu.mem[0x948c:0x9494]==bytes([24,60,24,126,255,90,36,102])
    assert cpu.mem[0x958c:0x9594]==(bytes([24,60,24,126,255,90,36,102]) if mode==2 else bytes(8))
    for r in range(20,188):
        row=cpu.mem[0x6150+40*r:0x6150+40*(r+1)]
        if r in (20,187):assert row==bytes([15]+[255]*38+[240])
        else:assert row==bytes([8]+[0]*38+[16])
    assert cpu.sp==255

def frame(cpu,labels):
    cpu.step();cpu.until(labels['play']);assert cpu.sp==255

def force_result(cpu,labels,score1,score2,seconds,collision):
    cpu.set_word(0x8ff0,seconds);cpu.set_word(0x8ff2,score1);cpu.set_word(0x8ff4,score2)
    cpu.collision=collision
    cpu.step();cpu.until(labels['replay_wait'])
    cpu.collision=0
    assert cpu.sp==255

if __name__=='__main__':
    xex,lab,eng=build()
    c=CPU(xex,record=struct.pack('<H',42));c.until(lab['menu_wait'])
    assert c.segments==[(0x2000,0x2000+len((Path(__file__).resolve().parents[1]/'dist/launcher.bin').read_bytes())-1),(0x4000,0x4fff),(0x5000,0x53ff),(0x2e0,0x2e1)]
    assert c.word(lab['hi_record'])==42
    assert c.word(0x230)==0x9b00 and c.mem[0x2f4]==0x98
    assert c.mem[0x9a00:0x9aa0]==c.mem[lab['menu_screen']:lab['menu_screen']+160]
    assert c.mem[0x9b00:0x9b1e]==c.mem[lab['menu_dl']:lab['menu_dl']+30]
    print('PASS: XEX segments, run address, menu bytes, existing highscore.')
    check_game_init(c,lab,2)
    frame(c,lab)
    c.set_word(0x8ff0,20);frame(c,lab);assert c.mem[eng['ball2active']]==1
    c.set_word(0x8ff0,40);frame(c,lab);assert c.mem[eng['swcount']]==1
    print('PASS: 2-player init, border, sprite memory, engine calls, second and third ball.')
    force_result(c,lab,79,1,79,3)
    assert 'TIME: 01:19' in c.row(5),c.row(5)
    assert 'PLAYER 1: 00079' in c.row(8),c.row(8)
    assert 'PLAYER 2: 00001' in c.row(10),c.row(10)
    assert 'PLAYER 1 WINS!' in c.row(13),c.row(13)
    assert 'NEW HIGHSCORE: 00079' in c.row(16),c.row(16)
    assert c.record==struct.pack('<H',79)
    assert c.mem[0x22f]==34 and c.mem[0xd40e]==64
    print('PASS: score formatting, winner, new record, sound routine returns.')
    c.mem[0x2fc]=0x0c;c.until(lab['menu_wait']);check_game_init(c,lab,1)
    assert c.mem[eng['ball2active']]==0 and c.mem[eng['swcount']]==0 and c.word(0x8ff0)==0
    frame(c,lab);force_result(c,lab,8,0,8,1)
    assert 'PLAYER 1: 00008' in c.row(8)
    assert not c.row(10).strip() and not c.row(13).strip()
    assert 'HIGHSCORE: 00079' in c.row(16)
    print('PASS: restart and reset engine state, single-player result, previous record retained.')
    d=CPU(xex,readonly=True);d.until(lab['menu_wait']);check_game_init(d,lab,2);frame(d,lab)
    force_result(d,lab,12,12,12,3)
    assert 'DRAW!' in d.row(13)
    assert 'RECORD NOT SAVED' in d.row(18)
    assert d.word(lab['hi_record'])==12
    print('PASS: missing/read-only storage fallback, draw, session record.')
    e=CPU(xex,host_device=False,disk_device=True,record=struct.pack('<H',33));e.until(lab['menu_wait'])
    assert e.word(lab['hi_record'])==33
    check_game_init(e,lab,1);frame(e,lab);force_result(e,lab,44,0,44,1)
    assert e.record==struct.pack('<H',44)
    print('PASS: D1: fallback when H: device is absent.')
    print('All CPU-level smoke tests passed. Real Atari video, timing, audio and OS I/O still need emulator verification.')
