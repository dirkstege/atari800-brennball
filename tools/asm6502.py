"""Small two-pass assembler for the subset used by BRENNBALL.
For portability only; sources are also accepted by ca65. No relaxation/macros.
"""
from pathlib import Path
import ast, operator, re

OPS = {}
def add(m, **modes):
    for mode, code in modes.items(): OPS[m, mode] = code

def alu(m, codes):
    for mode, code in zip(('imm','zp','zpx','abs','absx','absy','indx','indy'), codes):
        if code is not None: OPS[m,mode]=code
alu('lda',(0xA9,0xA5,0xB5,0xAD,0xBD,0xB9,0xA1,0xB1))
alu('sta',(None,0x85,0x95,0x8D,0x9D,0x99,0x81,0x91))
alu('adc',(0x69,0x65,0x75,0x6D,0x7D,0x79,0x61,0x71))
alu('sbc',(0xE9,0xE5,0xF5,0xED,0xFD,0xF9,0xE1,0xF1))
alu('and',(0x29,0x25,0x35,0x2D,0x3D,0x39,0x21,0x31))
alu('ora',(0x09,0x05,0x15,0x0D,0x1D,0x19,0x01,0x11))
alu('eor',(0x49,0x45,0x55,0x4D,0x5D,0x59,0x41,0x51))
alu('cmp',(0xC9,0xC5,0xD5,0xCD,0xDD,0xD9,0xC1,0xD1))
add('ldx',imm=0xA2,zp=0xA6,zpy=0xB6,abs=0xAE,absy=0xBE)
add('ldy',imm=0xA0,zp=0xA4,zpx=0xB4,abs=0xAC,absx=0xBC)
add('stx',zp=0x86,zpy=0x96,abs=0x8E)
add('sty',zp=0x84,zpx=0x94,abs=0x8C)
add('cpx',imm=0xE0,zp=0xE4,abs=0xEC)
add('cpy',imm=0xC0,zp=0xC4,abs=0xCC)
add('inc',zp=0xE6,zpx=0xF6,abs=0xEE,absx=0xFE)
add('dec',zp=0xC6,zpx=0xD6,abs=0xCE,absx=0xDE)
for m, codes in {'asl':(0x0A,0x06,0x16,0x0E,0x1E),'lsr':(0x4A,0x46,0x56,0x4E,0x5E),'rol':(0x2A,0x26,0x36,0x2E,0x3E),'ror':(0x6A,0x66,0x76,0x6E,0x7E)}.items():
    add(m,**dict(zip(('imp','zp','zpx','abs','absx'),codes)))
for m,code in {'bcc':0x90,'bcs':0xB0,'beq':0xF0,'bne':0xD0,'bmi':0x30,'bpl':0x10,'bvc':0x50,'bvs':0x70}.items(): add(m,rel=code)
add('jsr',abs=0x20); add('jmp',abs=0x4C,ind=0x6C)
for m,code in {'rts':0x60,'rti':0x40,'clc':0x18,'sec':0x38,'cld':0xD8,'cli':0x58,'sei':0x78,'tax':0xAA,'tay':0xA8,'txa':0x8A,'tya':0x98,'txs':0x9A,'tsx':0xBA,'pha':0x48,'pla':0x68,'php':0x08,'plp':0x28,'dex':0xCA,'dey':0x88,'inx':0xE8,'iny':0xC8,'nop':0xEA}.items(): add(m,imp=code)

BINOPS = {ast.Add:operator.add,ast.Sub:operator.sub,ast.Mult:operator.mul,ast.FloorDiv:operator.floordiv,ast.BitAnd:operator.and_,ast.BitOr:operator.or_,ast.LShift:operator.lshift,ast.RShift:operator.rshift}
def expr(s, syms):
    s=s.strip()
    prefix=s[:1] if s[:1] in ('<','>') else ''
    if prefix: s=s[1:]
    s=re.sub(r'\$([a-fA-F0-9]+)',r'0x\1',s)
    def walk(n):
        if isinstance(n,ast.Constant) and isinstance(n.value,int): return n.value
        if isinstance(n,ast.Name): return syms[n.id]
        if isinstance(n,ast.BinOp) and type(n.op) in BINOPS: return BINOPS[type(n.op)](walk(n.left),walk(n.right))
        if isinstance(n,ast.UnaryOp) and isinstance(n.op,ast.USub): return -walk(n.operand)
        raise ValueError(f'Unsupported expression: {s}')
    v=walk(ast.parse(s,mode='eval').body)
    return v & 255 if prefix=='<' else (v>>8)&255 if prefix=='>' else v

def expand(path):
    out=[]
    rows=path.read_text().splitlines();i=0
    while i<len(rows):
        ln=i+1;s=rows[i].split(';',1)[0].strip();i+=1
        if not s: continue
        inc=re.fullmatch(r'\.include\s+"([^\"]+)"',s)
        if inc: out += expand(path.parent/inc[1]);continue
        rep=re.fullmatch(r'\.repeat\s+(\d+),\s*(\w+)',s)
        if rep:
            body=[]
            while rows[i].strip()!='.endrepeat': body.append((i+1,rows[i].split(';',1)[0].strip()));i+=1
            i+=1
            for j in range(int(rep[1])):
                for n,line in body: out.append((path,n,re.sub(r'\b'+rep[2]+r'\b',str(j),line)))
            continue
        out.append((path,ln,s))
    return out

def instruction(s, syms):
    parts=s.split(None,1);m=parts[0].lower();a=parts[1].strip() if len(parts)>1 else ''
    if not a or a.lower()=='a': return m,'imp',''
    if (m,'rel') in OPS: return m,'rel',a
    if a.startswith('#'): return m,'imm',a[1:]
    match=re.fullmatch(r'\((.+)\),\s*y',a,re.I)
    if match: return m,'indy',match[1]
    match=re.fullmatch(r'\((.+),\s*x\)',a,re.I)
    if match: return m,'indx',match[1]
    match=re.fullmatch(r'\((.+)\)',a)
    if match and m=='jmp': return m,'ind',match[1]
    suffix=''
    match=re.fullmatch(r'(.+),\s*([xy])',a,re.I)
    if match: a=match[1];suffix=match[2].lower()
    try: v=expr(a,syms)
    except KeyError: v=256
    zp='zp'+suffix; ab='abs'+suffix
    mode=zp if 0<=v<256 and (m,zp) in OPS else ab
    return m,mode,a

SIZES={'imp':1,'imm':2,'rel':2,'zp':2,'zpx':2,'zpy':2,'indx':2,'indy':2,'abs':3,'absx':3,'absy':3,'ind':3}

def assemble(path, origin):
    rows=expand(Path(path));syms={};layout=[];pc=origin
    for p,n,s in rows:
        try:
            lab=re.match(r'^(\w+):\s*(.*)$',s)
            if lab:
                if lab[1] in syms: raise ValueError(f'duplicate label {lab[1]}')
                syms[lab[1]]=pc;s=lab[2]
            if not s or s.startswith(('.setcpu','.segment','.export')): continue
            eq=re.fullmatch(r'(\w+)\s*=\s*(.+)',s)
            if eq: syms[eq[1]]=expr(eq[2],syms);continue
            if s.startswith(('.byte ','.word ','.res ')):
                typ,args=s.split(None,1); vals=args.split(',')
                count=expr(vals[0],syms) if typ=='.res' else len(vals)*(1 if typ=='.byte' else 2)
                layout.append((p,n,pc,typ,vals,count));pc+=count;continue
            m,mode,arg=instruction(s,syms)
            if (m,mode) not in OPS: raise ValueError(f'Unknown opcode {m} {mode} {arg}')
            count=SIZES[mode];layout.append((p,n,pc,m,mode,arg,count));pc+=count
        except Exception as e: raise ValueError(f'{p}:{n}: {s}: {e}') from e
    result=bytearray()
    for item in layout:
        p,n,pc,*rest=item
        try:
            assert origin+len(result)==pc
            if rest[0].startswith('.'):
                typ,vals,count=rest
                if typ=='.res': result.extend([expr(vals[1],syms) if len(vals)>1 else 0]*count)
                else:
                    for v in vals: result.extend(expr(v,syms).to_bytes(1 if typ=='.byte' else 2,'little'))
                continue
            m,mode,arg,count=rest
            result.append(OPS[m,mode])
            if count>1:
                v=expr(arg,syms)
                if mode=='rel':
                    off=v-pc-2
                    if not -128<=off<=127: raise ValueError(f'branch out of range {off}')
                    v=off&255
                result.extend(v.to_bytes(count-1,'little'))
        except Exception as e: raise ValueError(f'{p}:{n}: {rest}: {e}') from e
    return bytes(result),syms
