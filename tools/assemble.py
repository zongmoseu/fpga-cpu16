"""Small two-pass assembler. Numeric literals are hex, including addresses."""
import sys
from pathlib import Path

OP={s:n for n,s in enumerate('STORE LOAD ADD SUB JMPGEZ JMP HALT MPY DIV AND OR NOT SHIFTR SHIFTL'.split(),1)}

def assemble(source):
    labels,rows={},[]
    pc=0
    for n,line in enumerate(source.splitlines(),1):
        line=line.partition(';')[0].strip().upper()
        if ':' in line:
            label,line=map(str.strip,line.split(':',1))
            if not label.isidentifier() or label in labels:
                raise ValueError(f'line {n}: bad or duplicate label')
            labels[label]=pc
        if not line: continue
        if line.startswith('@'):
            pc=int(line[1:],16)
            if not 0<=pc<256: raise ValueError(f'line {n}: bad origin')
            continue
        op,*args=line.replace(',',' ').split()
        if op=='.WORD':
            if not args: raise ValueError(f'line {n}: missing data')
            for x in args:
                rows.append((pc,op,x,n));pc+=1
        else:
            if op not in OP or len(args)>1 or (not args and op not in ('HALT','SHIFTR','SHIFTL')) or (args and op=='HALT'):
                raise ValueError(f'line {n}: bad instruction or operand: {line}')
            rows.append((pc,op,args[0] if args else '00',n));pc+=1
    mem=[0]*256
    seen=set()
    listing=['ADDR WORD  SOURCE']
    for addr,op,x,n in rows:
        if addr in seen or addr>=256: raise ValueError(f'line {n}: overlap or address overflow')
        seen.add(addr)
        val=labels[x] if x in labels else int(x,16)
        if op=='.WORD':
            if not -32768<=val<=65535: raise ValueError(f'line {n}: not a 16-bit word')
            word=val&65535
        else:
            if not 0<=val<=255: raise ValueError(f'line {n}: not an 8-bit address')
            word=OP[op]*256+val
        mem[addr]=word
        listing.append(f'{addr:02X}   {word:04X}  {op:8} {x}')
    return mem,listing

def build(file,out):
    words,listing=assemble(Path(file).read_text(encoding='utf-8-sig'))
    Path(out).write_text('memory_initialization_radix=16;\nmemory_initialization_vector=\n'+
                     ',\n'.join(f'{x:04X}' for x in words)+';\n',encoding='ascii')
    Path(out).with_suffix('.lst').write_text('\n'.join(listing)+'\n',encoding='ascii')
if __name__=='__main__':
    root=Path(__file__).resolve().parents[1]
    src=Path(sys.argv[1]) if len(sys.argv)>1 else root/'coe/demo.asm'
    build(src,Path(sys.argv[2]) if len(sys.argv)>2 else src.with_suffix('.coe'))
