#!/usr/bin/env python3
"""Build BRENNBALL.XEX from the original engine and native launcher."""
from pathlib import Path
import hashlib, struct, re, sys
from tools.asm6502 import assemble

ROOT=Path(__file__).resolve().parent
NATIVE=ROOT/'native'
DIST=ROOT/'dist'

def screen_code(s):
    assert all(32<=ord(c)<=95 for c in s)
    return bytes(ord(c)-32 for c in s)

def data_block(name, data):
    return name+':\n'+''.join('    .byte '+','.join(str(v) for v in data[i:i+16])+'\n' for i in range(0,len(data),16))

def segment(start, data):
    assert 0<len(data)<=65536-start
    return struct.pack('<HH',start,start+len(data)-1)+data

def build():
    DIST.mkdir(exist_ok=True)
    # Assemble the unchanged 0.9.3 engine and verify the original release.
    engine, elabels=assemble(ROOT/'src/movement.asm',0x8000)
    original=(ROOT/'BRENNBALL.BIN').read_bytes()
    if engine!=original:
        print('NOTE: freshly assembled engine differs from the original backup.')
    else:
        print('Engine: byte-for-byte identical to uploaded V0.9.3.')
    assert 0<len(engine)<=0xFF0
    assert engine[0]==0x68 and engine[elabels['sndgameover']-0x8000]==0x68
    assert elabels['hud_dli']>=0x8000
    # Reuse the exact title design from the tested BASIC DATA statements.
    values=[]
    for line in (ROOT/'BRENNBALL.LST').read_text().splitlines():
        match=re.fullmatch(r'(\d+) DATA (.*)',line)
        if match and 31500<=int(match[1])<32000:
            values.extend(int(v) for v in match[2].split(','))
    assert len(values)==406 and all(0<=v<=255 for v in values)
    patches=bytes(values[:216]); menu=bytes(values[216:376]); mdl=bytes(values[376:])
    # 3 x 8 blank overscan lines, 16 lines ANTIC E, then 176 lines ANTIC F.
    # Reproduce the BASIC layout, including the 4 KiB bitmap LMS crossing.
    gdl=bytes([112]*3+[0x4E,0x50,0x61]+[14]*14+[0x8E]+[15]*78+[0x4F,0,0x70]+[15]*97+[65,0x36,0x60])
    rdl=bytes([112]*3+[0x42,0,0x9C]+[2]*23+[65,0,0x9B])
    assert len(gdl)==202 and len(rdl)==32
    text={
        'text_one':'PLAYER 1 WINS!', 'text_two':'PLAYER 2 WINS!',
        'text_draw':'DRAW!', 'text_new':'NEW HIGHSCORE: ',
        'text_old':'HIGHSCORE: ', 'text_fail':'RECORD NOT SAVED',
    }
    graphics='; Generated from the original title and screen layout.\n'
    for name,data in [('menu_patches',patches),('menu_screen',menu),('menu_dl',mdl),('game_dl',gdl),('result_dl',rdl)]:
        graphics+=data_block(name,data)
    for name,t in text.items(): graphics+=data_block(name,screen_code(t))
    (NATIVE/'graphics.inc').write_text(graphics)
    (NATIVE/'generated.inc').write_text(
        f'; Generated engine addresses.\nHUD_DLI = ${elabels["hud_dli"]:04X}\nEND_SOUND = ${elabels["sndgameover"]:04X}\nGAME_DL_LEN = {len(gdl)}\nRESULT_DL_LEN = {len(rdl)}\n')
    boot, labels=assemble(NATIVE/'standalone.asm',0x2000)
    assert len(boot)<=0x2000, 'Launcher overlaps the engine backup'
    # Text screen template, 40 columns; four whole pages for fast restore.
    template=bytearray(1024)
    def at(row,col,s):
        t=screen_code(s);assert col+len(t)<=40
        template[row*40+col:row*40+col+len(t)]=t
    for row,col,t in [(2,15,'GAME OVER'),(5,14,'TIME: '),(8,10,'PLAYER 1: '),(10,10,'PLAYER 2: '),(20,9,'PRESS FIRE OR ANY KEY'),(21,13,'TO PLAY AGAIN'),(22,11,'STEGEMANN SOFTWARE')]: at(row,col,t)
    xex=b'\xff\xff'+segment(0x2000,boot)+segment(0x4000,engine.ljust(4096,b'\0'))+segment(0x5000,bytes(template))+segment(0x02E0,struct.pack('<H',labels['start']))
    (DIST/'BRENNBALL.XEX').write_bytes(xex)
    (DIST/'engine.bin').write_bytes(engine)
    (DIST/'launcher.bin').write_bytes(boot)
    (DIST/'symbols.txt').write_text(''.join(f'{v:04X} {k}\n' for k,v in sorted(labels.items(),key=lambda x:x[1])))
    print(f'Launcher: {len(boot)} bytes; engine: {len(engine)} bytes; XEX: {len(xex)} bytes')
    print('SHA256:',hashlib.sha256(xex).hexdigest())
    return xex,labels,elabels

if __name__=='__main__': build()
