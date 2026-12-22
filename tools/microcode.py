"""Write the literal horizontal control bits for Vivado's control_rom.
Usage: python tools/microcode.py
One number n sets exactly bit Cn. Compare LOAD to course slides 30 and 31.
"""
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / 'coe'
meaning = [
    'CAR=CAR+1', 'CAR=entry(IR)', 'CAR=0', 'MBR=M[MAR]',
    'IR=MBR[15:8]', 'MAR=MBR[7:0]', 'PC=PC+1', 'BR=MBR',
    'ACC=0', 'ACC=ACC+BR', 'MAR=PC', 'MBR=ACC', 'M[MAR]=MBR',
    'ACC=ACC-BR', 'PC=MBR.lo', 'PC=(ACC>=0)?MBR.lo:PC+1',
    'MR:ACC=signed(ACC)*signed(BR)', 'ACC=ACC&BR', 'ACC=ACC|BR',
    'ACC=~ACC', 'ACC=ACC>>1', 'ACC=ACC<<1', 'HALT', 'FAULT',
    'DIV init', 'DIV one bit', 'DIV signs'
]
rom = {}

def program(start, name, rows):
    for address, bits in enumerate(rows, start):
        assert address<128 and address not in rom
        assert all(0<=bit<27 for bit in bits) and len(set(bits))==len(bits)
        assert len(set(bits) & {0,1,2,22,23})==1
        rom[address]=(name,bits)

# Each tuple below is one row in the microprogram table, e.g. (3,0) = C3+C0.
program(0x00, 'FETCH', [(3,0), (4,0), (1,)])
program(0x08, 'STORE', [(5,6,0), (11,0), (12,0), (10,2)])
program(0x10, 'LOAD',  [(5,6,0), (3,0), (7,8,0), (9,0), (10,2)])
program(0x18, 'ADD',   [(5,6,0), (3,0), (7,0), (9,0), (10,2)])
program(0x20, 'SUB',   [(5,6,0), (3,0), (7,0), (13,0), (10,2)])
program(0x28, 'JMPGEZ',[(15,0), (10,2)])
program(0x2C, 'JMP',   [(14,0), (10,2)])
program(0x30, 'HALT',  [(22,)])
program(0x38, 'MPY',   [(5,6,0), (3,0), (7,0), (16,0), (10,2)])
# Save the dividend in MBR only after the divisor is read into BR.
program(0x40, 'DIV',   [(5,6,0), (3,0), (7,0), (11,24,0)] +
                       [(25,0)]*16 + [(26,0), (10,2)])
program(0x58, 'AND',   [(5,6,0), (3,0), (7,0), (17,0), (10,2)])
program(0x60, 'OR',    [(5,6,0), (3,0), (7,0), (18,0), (10,2)])
program(0x68, 'NOT',   [(5,6,0), (3,0), (7,8,0), (9,0), (19,0), (10,2)])
program(0x70, 'SHIFTR',[(6,20,0), (10,2)])
program(0x78, 'SHIFTL',[(6,21,0), (10,2)])
program(0x7F, 'TRAP',  [(23,)])

if __name__=='__main__':
    words=[]
    listing=['CAR NAME     HEX      SIGNALS           MICRO-OPERATIONS']
    for i in range(128):
        name,bits=rom.get(i,('UNUSED',(23,)))
        word=sum(1<<b for b in bits)
        words.append(f'{word:07X}')
        names=' '.join(f'C{b}' for b in bits)
        actions=', '.join(meaning[b] for b in bits)
        listing.append(f'{i:02X}  {name:8} {word:07X}  {names:17} {actions}')
    (OUT/'control.coe').write_text('memory_initialization_radix=16;\nmemory_initialization_vector=\n'+',\n'.join(words)+';\n',encoding='ascii')
    (OUT/'control.lst').write_text('\n'.join(listing)+'\n',encoding='ascii')
