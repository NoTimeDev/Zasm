"""
This file is used to generate instructions for zasm.
This uses asm jit's database.(https://github.com/asmjit/asmjit/tree/master/db)

This file must not be moved.

First time use:
    python gen/main.py pull  

All instructions in the INSTRUCTIONS list will be emitted
python gen/main.py 
"""

import json
import pathlib
import subprocess
import sys 
import os
import re
import parser
import zig
from typing import Optional, cast

ZIG_KEYWORDS = [
    "addrspace", "align", "allowzero", "and",
    "anyframe", "anytype", "asm", "bitpack",
    "break", "callconv", "catch", "comptime",
    "const", "continue", "defer", "else",
    "enum", "errdefer", "error", "export",
    "extern", "fn", "for", "if",
    "inline", "noalias", "noinline", "nosuspend",
    "opaque", "or", "orelse", "packed",
    "pub", "resume", "return", "linksection",
    "struct", "suspend", "switch", "test",
    "threadlocal", "try", "union", "unreachable",
    "var", "volatile", "while"
]

PATH = str(pathlib.Path(__file__).resolve().parent)
INSTRUCTION_PATH = PATH+"/../src/instruction.zig"

def err(arg: str):
    print(arg, file=sys.stderr)
    sys.exit(1)

def main(argc: int, argv: list[str]):
    if not os.path.exists(INSTRUCTION_PATH):
        err(f"Cannot find path {INSTRUCTION_PATH}")
    
    if argc > 1:
        if argv[1] == "pull":
            result = subprocess.run(["curl", "-fL", "-o", PATH+"/isa_x86.json", r"https://raw.githubusercontent.com/asmjit/asmjit/master/db/isa_x86.json"])
            if(result.returncode != 0): sys.exit(1)
    
    if not os.path.isfile(PATH+"/isa_x86.json"):
        err(f"Cannot find isa_x86.json")
    
    with open(PATH+"/isa_x86.json", "r") as File:
        isa = json.load(File)
        FIXES = {
            "vmovupd W:xy, xy/mxy":   "rm : VEX.Lxy.66.0F.WIG 10 /r",
            "vmovupd W:xy/mxy, xy":   "mr : VEX.Lxy.66.0F.WIG 11 /r",
            "vmovups W:xy, xy/mxy":   "rm : VEX.Lxy.NP.0F.WIG 10 /r",
            "vmovups W:xy/mxy, xy":   "mr : VEX.Lxy.NP.0F.WIG 11 /r",
        }
        for group in isa["instructions"]:
            for entry in group["instructions"]:
                if entry["inst"] in FIXES:
                    entry["any"] = FIXES[entry["inst"]]
        
        # Fixing some instructions 
    Groups: dict[str, list] = {}
    for category in isa['instructions']:
        for e in cast(dict, category['instructions']):
            if e.get("any") == None and e.get("x64") == None: continue
           
            ext = category.get("ext", e.get("ext"))
            if ext != None:
                SUPPORTED = {
                    "I486", "CMOV", "CMPXCHG8B", "CMPXCHG16B", "LAHFSAHF", "MOVBE",
                    "POPCNT", "LZCNT", "BMI", "BMI2", "ADX", "RDTSC", "RDTSCP",
                    "RDRAND", "RDSEED", "FSGSBASE", "RDPID",

                    "FPU", "MMX", "MMX2",
                    "SSE", "SSE2", "SSE3", "SSSE3", "SSE4_1", "SSE4_2",
                    "AVX", "AVX2", "FMA", "F16C", "AVX_VNNI",
                    "AVX_IFMA", "AVX_VNNI_INT8", "AVX_VNNI_INT16",

                    "AESNI", "PCLMULQDQ", "SHA", "GFNI", "VAES", "VPCLMULQDQ",

                    "CLFLUSH", "CLFLUSHOPT", "CLWB", "PREFETCHW", "CLDEMOTE",
                    "XSAVE", "XSAVEC", "XSAVEOPT", "XSAVES", "FXSR",

                    "CET_IBT", "SERIALIZE", "MOVDIRI", "OSPKE",
                    "CLZERO", "MONITORX", "RDPRU",
                }
                if SUPPORTED.isdisjoint(ext.split()): continue
            inst = cast(str, e['inst'])
            if inst.startswith("["):
                extension = inst[1:inst.index("]")]
                inst = inst[inst.index("]")+2:]
            else:
                extension = None 
            

            spli = inst.partition(" ")
            name, operands = spli[0], spli[2]
            
            enc: str = e.get("any") or e.get("x64")
            if "EVEX" in enc: continue
            operandList = parser.parse_operands(name, operands)
            if operandList == None:
                continue

            Enc = parser.parse_encoding(extension, name, enc, operandList, category['category'])
            if Enc == None:
                continue
            Groups.setdefault(name, []).append((operandList, Enc))
   
    def length(form):
        operands, enc = form
        prefix = enc.prefix.prefix
    
        size = len(enc.opcode)
        size += isinstance(enc.operandEncoding, zig.ModRM)
        size += enc.prefix.mprefix is not None
        size += enc.options.operand_on_16 == "g"
    
        if isinstance(prefix, zig.Vex):
            size += 3
        elif isinstance(prefix, zig.Rex):
            size += prefix.w == "w1"
    
        for op in operands:
            if m := re.fullmatch(r"(?:imm[su]?|rel)(\d+)", op):
                size += int(m[1]) // 8
            elif op == "immv":
                size += 4
                # note to self yes the max is 8 bytes buttttt most arent soooo wasa!
            elif op.endswith("_abs"):
                size += 8 
    
        return size
    Block = ""
    Rules: dict[str, list[str]] = {}
    for name, encodings in Groups.items():
        encodings.sort(key=length)
        Encoding = zig.Instruction(name=f'@"{name}"' if name in ZIG_KEYWORDS else name, operands=[], rules=[], encodings=[])
        for encoding in encodings:
            Encoding.operands.append(len(encoding[0]))
            if len(encoding[0]) != 0:
                Rl = "_".join([x.replace("/", "_").replace("(", "_").replace(")", "").replace(":", "_") for x in encoding[0]])
                Rules[Rl] = encoding[0] 
                Encoding.rules.append(Rl)
            else:
                Encoding.rules.append(None)
            Encoding.encodings.append(encoding[1])
        Block+=Encoding.tostring()+"\n"

    def replace_region(lines, name, text):
        start = next(i for i, l in enumerate(lines) if l.strip() == f"//START_{name}") + 1
        end   = next(i for i, l in enumerate(lines) if l.strip() == f"//END_{name}")
        if text and not text.endswith("\n"):
            text += "\n"
        return lines[:start] + [text] + lines[end:]

    INDENT = zig.INDENT
    eblock: list[str] = []
    for i in Rules.keys():
        eblock.append(f"{INDENT}{i},") 

    eblock.append(INDENT+"pub fn match(self: Rule, operands: []const encoding.Operand) bool{")
    eblock.append(INDENT*2+"switch(self) {")

    from parser import trailing_number
    for name, operands in Rules.items():
        eblock.append(INDENT*3+f".{name} => {{")
        idx = 0
        while idx < len(operands):
            o = operands[idx]
            orule = ""
            after = []
            def peek() -> Optional[str]:
                if idx+1 < len(operands):
                    return operands[idx+1]
                else:
                    return None

            def ensureeq():
                p = parser.findvariable(operands) # pyright: ignore
                if p != None:
                    if operands[idx] == "immv":
                       after.append(INDENT*4+f"switch(operands[{idx}].size()){{")
                       after.append(INDENT*5+f".byte => if(operands[{p}].size() != .byte) return false,")
                       after.append(INDENT*5+f".word => if(operands[{p}].size() != .word) return false,")
                       after.append(INDENT*5+f".qword, .dword => if(operands[{p}].size() != .dword) return false,")
                       after.append(INDENT*5+f"else => unreachable,")
                       after.append(INDENT*4+"}")
                    else:
                        after.append(INDENT*4+f"if(operands[{idx}].size() != operands[{p}].size()) return false;")
            match o:
                case "axv":
                    ensureeq()
                    orule = ".axv = true"
                case "immv":
                    ensureeq()
                    orule = ".imm16 = true, .imm32 = true"
                case "rv/mv":
                    ensureeq()
                    orule = ".gpr16 = true, .gpr32 = true, .gpr64 = true, .mem16 = true, .mem32 = true, .mem64 = true"
                case "rv":
                    ensureeq()
                    orule = ".gpr16 = true, .gpr32 = true, .gpr64 = true"
                case "mv":
                    ensureeq()
                    orule = ".mem16 = true, .mem32 = true, .mem64 = true"
                
                case "ry/my":
                    ensureeq()
                    orule = ".gpr32 = true, .gpr64 = true, .mem32 = true, .mem64 = true"
                case "my":
                    ensureeq()
                    orule = ".mem32 = true, .mem64 = true"
                case "ry":
                    ensureeq()
                    orule = ".gpr32 = true, .gpr64 = true"
                case "xy":
                    ensureeq()
                    orule = ".ymm = true, .xmm = true"
                case "xy/mxy":
                    ensureeq()
                    orule = ".ymm = true, .xmm = true, .mem128 = true, .mem256 = true"
                case "mxy":
                    ensureeq()
                    orule = ".mem128 = true, .mem256 = true"
                case "m":
                    ensureeq()
                    orule = ".mem = true"

                case "rel8" | "rel32":
                    orule = f".imms{trailing_number(o)} = true"
                case "m16_16" | "m16_32" | "m16_64":
                    orule = f".mem{trailing_number(o[o.index("_")+1:])} = true"

                case "m8(ds:zsi)" | "m16(ds:zsi)" | "m32(ds:zsi)" | "m64(ds:zsi)":
                    orule = f".m{trailing_number(o[:o.index("(")])}_rsi = true"
                case "m8(es:zdi)" | "m16(es:zdi)" | "m32(es:zdi)" | "m64(es:zdi)":
                    orule = f".m{trailing_number(o[:o.index("(")])}_rdi = true"
                
                case "m8_abs" | "m16_abs" | "m32_abs" | "m64_abs":
                    orule = f".moffs{trailing_number(o[:o.index("_")])} = true"
                case "m32_fp" | "m64_fp" | "m80_dec" | "m80_bcd" | "m16_int" | "m32_int" | "m64_int" | "m80_fp":
                    orule = f".mem{trailing_number(o[:o.index("_")])} = true"

                case "m8" | "m16" | "m32" | "m64" | "m80" | "m128" | "m256":
                    orule = f".mem{trailing_number(o)} = true"
                case "r8" |"r16" | "r32" | "r64":
                    orule = f".gpr{trailing_number(o)} = true"
                
                case "ymm/m256" | "xmm/m8" | "r8/m8" | "r16/m16" | "r32/m32" | "r64/m64" | "r32/m16" | "r64/m16" | "xmm/m128" | "mm/m64" | "xmm/m64" | "mm/m32" | "xmm/m32" | "r32/m8" | "xmm/m16":
                    spl = o.split("/")
                    clas = "gpr" if o[0][0] == "r" else spl[0]
                    orule = f".{clas}{trailing_number(spl[0])} =  true, .mem{trailing_number(spl[1])} = true"

                case "vm32x" | "vm64x" | "vm32y" | "vm64y":
                    orule = f".vm{o[-1]} = true"
                case "1":
                    orule = f".one = true"
                case e:
                    if e in [
                        "imm8", "imm16", "imm32", "imm64",
                        "moffs8", "moffs16", "moffs32", "moffs64",
                        "imms8", "imms16", "imms32",
                        "immu8", "immu16", "immu32",
                        "al", "ax", "eax", "rax",
                        "cl", "dx",
                        "sreg", "fs","gs", "xmm", "creg",
                        "dreg", "st0", "sti", "mm", "ymm" 
                    ]:
                        orule = f".{e} = true"
                    else:
                        raise RuntimeError(f"{name}: Unhandled operand match kind: {e}")

            eblock.append(INDENT*4+f"if(operands.len > {idx} and !(OperandRule{{{orule}}}).match(operands[{idx}])) return false;")
            eblock = eblock+after
            idx+=1
        eblock.append(INDENT*3+"},")

    eblock.append(INDENT*2+"}")
    eblock.append(INDENT*2+"return true;")
    eblock.append(INDENT+"}")
    eblock.append("")

    with open(INSTRUCTION_PATH, "r") as f:
        lines = f.readlines()
    
    lines = replace_region(lines, "ENUM_EAT", "\n".join(eblock))
    lines = replace_region(lines, "EAT", Block)
    
    with open(INSTRUCTION_PATH, "w") as f:
        f.writelines(lines)
    #print(f"Generated {len(Groups.keys())} instructions!")
if __name__ == '__main__':
    main(len(sys.argv), sys.argv)
