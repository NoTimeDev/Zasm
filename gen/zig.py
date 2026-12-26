"""
This python script contains the python representation of structures in 
`/src/instruction.zig` and `/src/encoding.zig` which can then be translate into zig code.
"""

INDENT = "    "
from dataclasses import dataclass, field
from typing import Optional
from enum import Enum, auto

class MandatoryPrefix(Enum):
    p66 = auto() 
    pF3 = auto()
    pF2 = auto()

    
@dataclass
class Rex:
    @dataclass
    class W1:
        pass 

    w: Optional[int | str] = None 
    r: Optional[int] = None
    x: Optional[int] = None
    b: Optional[int] = None
    
    def tostring(self: Rex):
        pass 

@dataclass 
class Vex:
    class OpcodeMap(Enum):
        map_0F = auto()
        map_0F_38 = auto()
        map_0F_3A = auto()

    vvvv: Optional[int] = None
    l: Optional[str | int] = None
    pp: Optional[MandatoryPrefix] = None 
    map: Optional[OpcodeMap] = None 
    w: Optional[int | str] = None 
    r: Optional[int] = None
    x: Optional[int] = None
    b: Optional[int] = None

    def tostring(self: Vex):
        pass 

@dataclass
class Prefix:
    mprefix: Optional[MandatoryPrefix] = None 
    prefix: Optional[Rex | Vex] = None 
    
    def tostring(self: Prefix):
        pass 

@dataclass
class Fixed:
    val: int 
@dataclass
class Operand:
    op: int 

@dataclass
class ModRM:
    rm: Fixed | Operand
    reg: Fixed | Operand
    
    def tostring(self: ModRM):
        pass 


@dataclass
class Mode:
    bits32: bool
    bits64: bool 

@dataclass
class OpEmm:
    op: int

@dataclass
class Moffs:
    op: int

@dataclass 
class Options:
    class Lock(Enum):
        implicit = auto()
        explicit = auto()

    operand_on_16: Optional[str | int] = None
    lock: Optional[Lock] = None
    rep: bool = False 
    repne: bool = False 
    def tostring(self: Options):
        pass 

@dataclass
class EncodingForm:
    opcode: list[str]
    operandEncoding: Optional[ModRM | OpEmm | Moffs] = None
    imm1: Optional[int] = None 
    imm2: Optional[int] = None
    options: Options = field(default_factory=Options)
    prefix: Prefix = field(default_factory=Prefix)

    def tostring(self: EncodingForm) -> str:
        lines: list[str] = [f"{INDENT*2}.{{"]
        lines.append(f"{INDENT*3}.opcode = &.{{{','.join(self.opcode)}}},")
        if self.prefix != Prefix():
            lines.append(f"{INDENT*3}.prefix = .{{")
            if self.prefix.mprefix != None:
                lines.append(f"{INDENT*4}.mprefix = .{self.prefix.mprefix.name},")
            if self.prefix.prefix != None:
                match self.prefix.prefix:
                    case Rex(w=w, r=r, b=b, x=x):
                        rex: str = f"{INDENT*4}.prefix = .{{.rex = .{{"

                        if w != None:
                            if type(w) == int:
                                rex+=f".w = .{{.op = {w}}}, "
                            else:
                                rex+=f".w = .w1, "

                        if r != None:
                            rex+=f".r = {r}, "
                        if x != None:
                            rex+=f".x = {x}, "
                        if b != None:
                            rex+=f".b = {b}, "
                        rex+="}},"
                        lines.append(rex)
                    case Vex(vvvv=vvvv, l=l, pp=pp, map=map, w=w, r=r, x=x, b=b):
                        lines.append(f"{INDENT*4}.prefix = .{{.vex = .{{")
                        if vvvv != None:
                            lines.append(f"{INDENT*5}.vvvv = {vvvv},")
                        if l != None:
                            if type(l) == int:
                                lines.append(f"{INDENT*5}.l = .{{.op = {l}}},") 
                            else:
                                lines.append(f"{INDENT*5}.l = .{l},")

                        if pp != None:
                            lines.append(f"{INDENT*5}.pp = .{pp.name},")
                        
                        if map != None:
                            lines.append(f"{INDENT*5}.map = .{map.name},")

                        if w != None:
                            if type(w) == int:
                                lines.append(f"{INDENT*5}.w = .{{.op = {w}}},")
                            else:
                                lines.append(f"{INDENT*5}.w = .{w},")

                        if r != None:
                            lines.append(f"{INDENT*5}.r = {r},")
                        if x != None:
                            lines.append(f"{INDENT*5}.x = {x},")
                        if b != None:
                            lines.append(f"{INDENT*5}.b = {b},")
                        lines.append(f"{INDENT*4}}}}}")
                    case _:
                        raise RuntimeError(f"Unhandled prefix: {self.prefix.prefix}")

            lines.append(f"{INDENT*3}}},")
        if self.operandEncoding != None:
            match self.operandEncoding:
                case OpEmm(op=op):
                    lines.append(f"{INDENT*3}.operandEncoding = .{{.opemm = {op}}},")
                case Moffs(op=op):    
                    lines.append(f"{INDENT*3}.operandEncoding = .{{.moffs = {op}}},")
                case ModRM(rm=rm, reg=reg):
                    match rm:
                        case Fixed(val=val):
                            rm=f".{{.fixed = {val}}}"
                        case Operand(op=op):
                            rm=f".{{.operand = {op}}}"

                    match reg:
                        case Fixed(val=val):
                            reg=f".{{.fixed = {val}}}"
                        case Operand(op=op):
                            reg=f".{{.operand = {op}}}"

                    lines.append(f"{INDENT*3}.operandEncoding = .{{.modrm = .{{.rm = {rm}, .reg = {reg}}} }},")
                case _:
                    raise RuntimeError(f"Unhandled operandEncoding: {self.operandEncoding}")
        if self.imm1 != None:
            lines.append(f"{INDENT*3}.imm1 = {self.imm1},")
        if self.imm2 != None:
            lines.append(f"{INDENT*3}.imm2 = {self.imm2},")

        if self.options != Options():
            lines.append(f"{INDENT*3}.options = .{{")
            if self.options.operand_on_16 != None:
                if type(self.options.operand_on_16) == int:
                    lines.append(f"{INDENT*4}.operand_on_16 = .{{.op = {self.options.operand_on_16}}},")
                else:
                    lines.append(f"{INDENT*4}.operand_on_16 = .g,")
            if self.options.lock != None:
                lines.append(f"{INDENT*4}.lock = .{self.options.lock.name},")
            if self.options.rep != False:
                lines.append(f"{INDENT*4}.rep = true,")
            if self.options.repne != False:
                lines.append(f"{INDENT*4}.repne = true,")

            lines.append(f"{INDENT*3}}},")
        lines.append(f"{INDENT*2}}},")
        return f'{INDENT}\n'.join(lines)
@dataclass
class Instruction:
    name: str
    operands: list[int]
    rules: list[Optional[str]]
    encodings: list[EncodingForm]

    def tostring(self: Instruction) -> str:
        lines: list[str] = [f"pub const {self.name}: Instruction = .{{"]
        
        lines.append(f"{INDENT}.operands = &.{{")
        for op in self.operands:
            lines.append(f"{INDENT*2}{op},")
        lines.append(f"{INDENT}}},")
        
        lines.append(f"{INDENT}.rules = &.{{")
        for rule in self.rules:
            if rule:
                lines.append(f"{INDENT*2}.{rule},")
            else:
                lines.append(f"{INDENT*2}null,")
        lines.append(f"{INDENT}}},")
        
        lines.append(f"{INDENT}.encodings = &.{{")
        for i in self.encodings:
            lines.append(f"{i.tostring()}")
        
        lines.append(f"{INDENT}}},")

        lines.append("};")
        return '\n'.join(lines) 
