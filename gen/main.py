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

INSTRUCTIONS: list[str] = [
    "mov", "movabs", "movsx", "movsxd", "movzx", "lea",
    "xchg", "xadd", "cmpxchg", "cmpxchg8b", "cmpxchg16b", "bswap",
    "push", "pop", "pushfq", "popfq",
    "add", "adc", "sub", "sbb", "inc", "dec", "neg",
    "mul", "imul", "div", "idiv",
    "and", "or", "xor", "not", "cmp", "test",
    "shl", "shr", "sar", "rol", "ror", "rcl", "rcr",
    "shld", "shrd",
    "popcnt", "lzcnt", "tzcnt", "bsf", "bsr",
    "bt", "bts", "btr", "btc",
    "cbw", "cwde", "cdqe", "cwd", "cdq", "cqo",
    "leave", "enter",
    "clc", "stc", "cmc", "cld", "std", "lahf", "sahf",
    "call", "ret", "jmp", "loop", "loope", "loopne",
    "jecxz", "jrcxz",
    "jz", "jnz", "jl", "jle", "jge", "jg",
    "jb", "jbe", "jae", "ja",
    "js", "jns", "jo", "jno", "jp", "jnp",
    "nop", "pause", "int", "int3", "ud2", "hlt",
    "syscall", "sysret", "cpuid", "rdtsc", "rdtscp",
    "lfence", "sfence", "mfence", "clflush",
    "prefetchnta", "prefetcht0", "prefetcht1", "prefetcht2",

    "setz", "setnz", "setl", "setle", "setge", "setg",
    "setb", "setbe", "setae", "seta",
    "sets", "setns", "seto", "setno", "setp", "setnp",

    "cmovz", "cmovnz", "cmovl", "cmovle", "cmovge", "cmovg",
    "cmovb", "cmovbe", "cmovae", "cmova",
    "cmovs", "cmovns", "cmovo", "cmovno", "cmovp", "cmovnp",

    "movss", "movsd", "movaps", "movups", "movapd", "movupd",
    "movhps", "movlps", "movhpd", "movlpd",
    "movhlps", "movlhps", "movd", "movq", "movdqa", "movdqu",
    "movntps", "movntpd", "movntdq", "movnti",
    "movmskps", "movmskpd", "movntdqa",

    "addss", "subss", "mulss", "divss",
    "sqrtss", "minss", "maxss", "rcpss", "rsqrtss",
    "addps", "subps", "mulps", "divps",
    "sqrtps", "minps", "maxps", "rcpps", "rsqrtps",
    "addsd", "subsd", "mulsd", "divsd",
    "sqrtsd", "minsd", "maxsd",
    "addpd", "subpd", "mulpd", "divpd",
    "sqrtpd", "minpd", "maxpd",
    "andps", "andnps", "orps", "xorps",
    "andpd", "andnpd", "orpd", "xorpd",
    "comiss", "ucomiss", "comisd", "ucomisd",
    "cmpps", "cmppd", "cmpss", "cmpsd",

    "cvtsi2ss", "cvttss2si", "cvtss2si",
    "cvtsi2sd", "cvttsd2si", "cvtsd2si",
    "cvtsd2ss", "cvtss2sd",
    "cvtps2pd", "cvtpd2ps",
    "cvtdq2ps", "cvtdq2pd",
    "cvtps2dq", "cvttps2dq",
    "cvtpd2dq", "cvttpd2dq",

    "shufps", "shufpd",
    "unpcklps", "unpckhps", "unpcklpd", "unpckhpd",

    "paddb", "paddw", "paddd", "paddq",
    "paddsb", "paddsw", "paddusb", "paddusw",
    "psubb", "psubw", "psubd", "psubq",
    "psubsb", "psubsw", "psubusb", "psubusw",
    "pmullw", "pmulhw", "pmulhuw", "pmuludq",
    "pmaddwd", "pmaddubsw", "pmulhrsw", "pmulld", "pmuldq",
    "psadbw",
    "packsswb", "packssdw", "packuswb", "packusdw",
    "pcmpeqb", "pcmpeqw", "pcmpeqd", "pcmpeqq",
    "pcmpgtb", "pcmpgtw", "pcmpgtd", "pcmpgtq",
    "pminub", "pminsw", "pminsb", "pminuw", "pminsd", "pminud",
    "pmaxub", "pmaxsw", "pmaxsb", "pmaxuw", "pmaxsd", "pmaxud",
    "pavgb", "pavgw",
    "pand", "pandn", "por", "pxor",
    "psllw", "pslld", "psllq",
    "psrlw", "psrld", "psrlq",
    "psraw", "psrad",
    "pslldq", "psrldq",
    "pshufd", "pshuflw", "pshufhw",
    "punpckhbw", "punpckhwd", "punpckhdq", "punpckhqdq",
    "punpcklbw", "punpcklwd", "punpckldq", "punpcklqdq",
    "pmovmskb", "pextrw", "pinsrw",

    "addsubps", "addsubpd", "haddps", "haddpd",
    "hsubps", "hsubpd",
    "movddup", "movshdup", "movsldup", "lddqu",

    "pshufb", "palignr",
    "phaddw", "phaddd", "phaddsw",
    "phsubw", "phsubd", "phsubsw",
    "psignb", "psignw", "psignd",
    "pabsb", "pabsw", "pabsd",

    "blendps", "blendpd", "blendvps", "blendvpd",
    "dpps", "dppd",
    "roundps", "roundpd", "roundss", "roundsd",
    "insertps", "extractps",
    "ptest", "pblendw", "pblendvb",
    "pextrb", "pextrd", "pextrq",
    "pinsrb", "pinsrd", "pinsrq",
    "phminposuw",

    "pmovsxbw", "pmovsxbd", "pmovsxbq",
    "pmovsxwd", "pmovsxwq", "pmovsxdq",
    "pmovzxbw", "pmovzxbd", "pmovzxbq",
    "pmovzxwd", "pmovzxwq", "pmovzxdq",

    "crc32",
    "pcmpestri", "pcmpestrm", "pcmpistri", "pcmpistrm",

    "aesenc", "aesenclast", "aesdec", "aesdeclast",
    "aesimc", "aeskeygenassist", "pclmulqdq",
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

    Groups: dict[str, list] = {}
    for category in isa['instructions']:
        for e in cast(dict, category['instructions']):
            if e.get("any") == None and e.get("x64") == None: continue
            
            inst = cast(str, e['inst'])
            if inst.startswith("["):
                extension = inst[1:inst.index("]")]
                inst = inst[inst.index("]")+2:]
            else:
                extension = None 
            
            spli = inst.partition(" ")
            name, operands = spli[0], spli[2]
            
            if name in INSTRUCTIONS:
                enc: str = e.get("any") or e.get("x64")
                
                operandList = parser.parse_operands(name, operands)
                if operandList == None:
                    continue

                Enc = parser.parse_encoding(name, enc, operandList, category['category'])
                Enc['Extension'] = extension
                Groups.setdefault(name, []).append((operandList, Enc))
    
        
    def length(form):
        operands, enc = form
        size = len(enc["Opcode"]) + (enc["Kind"] == "ModRM")
        for op in operands:
            m = re.fullmatch(r"imm[su]?(\d+)", op)
            if m:
                size += int(m[1]) // 8
        return size

    # Puts the instructions that require the least amount of bytes closer to the start
    for encodings in Groups.values():
        encodings.sort(key=length)
    Block: str = ""
    OpMatch: dict[str, list[str]] = {}
    INDENT: str = "    "
    for name, encodings in Groups.items():
        Operands: list[str] = [f"{INDENT}.operands = &.{{"]
        Rules: list[str] = [f"{INDENT}.rules = &.{{"]
        Encodings: list[str] = [f"{INDENT}.encodings = &.{{"]
        
        INDENT+="   "
        for operands, encoding in encodings:
            if len(operands) != 0:
                of = "_".join(operands)
                OpMatch[of] = operands
                Rules.append(f"{INDENT}.{of},")
            else:
                Rules.append(f"{INDENT}null,")
            Operands.append(f"{INDENT}{len(operands)},")

            Encodings.append(f"{INDENT}.{{")
            INDENT+="   "
            
            prefix = f"{INDENT}.prefix = .{{"
            Encodings.append(prefix)
            INDENT+="   "
            
            if encoding['MPrefix'] != None:
                Encodings.append(f"{INDENT}.mprefix = .{encoding['MPrefix']},")

            Rex: str = f"{INDENT}.prefix = .{{.rex = .{{"
            rexs: str = Rex 
            if encoding['REX.W'] != None:
                if encoding['REX.W'].startswith("OPERAND-"):
                    Rex+=f".w = .{{.op = {encoding['REX.W'][8:]}}},"
                else:
                    Rex+=f".w = .w1,"

            match encoding['Kind']:
                case "Opemm":
                    if encoding['Operand'] != None:
                        Rex+=f" .b = {encoding['Operand']},"
                case "ModRM":
                    if encoding["REG"].startswith("OPERAND-"):
                        Rex+=f" .r = {encoding['REG'][8:]},"
                    if encoding["RM"].startswith("OPERAND-"):
                        Rex+=f" .b = {encoding['RM'][8:]}, .x = {encoding['RM'][8:]},"
                case e:
                    if e not in ["OpMoff"]:
                        raise RuntimeError(f"{name}: Unhandled encoding format: {e}")
            Rex+="}}"
            if Rex != rexs:
                Encodings.append(Rex+"")

            INDENT = INDENT.removeprefix("   ")
            if Encodings[-1] != prefix: 
                Encodings.append(f"{INDENT}}},")
            else:
                Encodings.pop()
            
            Encodings.append(f"{INDENT}.opcode = &.{{{','.join(encoding['Opcode'])}}},")
            match encoding['Kind']:
                case "Opemm":
                    if encoding['Operand'] != None:
                        Encodings.append(f"{INDENT}.operandEncoding = .{{.opemm = {encoding['Operand']}}},")
                case "OpMoff":
                    Encodings.append(f"{INDENT}.operandEncoding = .{{.moffs = {encoding['Operand']}}},")
                case "ModRM":
                    rm = ""
                    reg = ""
                    if encoding['RM'].startswith("OPERAND-"):
                        rm = f".{{.operand = {encoding['RM'][8:]}}}"
                    
                    if encoding['REG'].startswith("OPERAND-"):
                        reg = f".{{.operand = {encoding['REG'][8:]}}}"
                    else:
                        reg = f".{{.fixed = {encoding['REG'][6:]}}}"
                    Encodings.append(f"{INDENT}.operandEncoding = .{{.modrm = .{{.rm = {rm}, .reg = {reg}}}}},")
                case e:
                    if e not in ["OpMoff"]:
                        raise RuntimeError(f"{name}: Unhandled encoding format: {e}")
        
            if encoding['Extension'] != None or encoding['O16'] != None:
                Encodings.append(f"{INDENT}.options = .{{")
                INDENT+="   "
                
                if encoding['O16'] != None:
                    if encoding['O16'].startswith("OPERAND-"):
                        Encodings.append(f"{INDENT}.operand_on_16 = .{{.op = {encoding['O16'][8:]}}},")
                    else:
                        Encodings.append(f"{INDENT}.operand_on_16 = .g,")
                if encoding['Extension'] != None:
                    exts = encoding['Extension'].split("|")
                    if "lock_implicit" in exts:
                        Encodings.append(f"{INDENT}.lock = .implicit,")
                    elif "lock" in exts:
                        Encodings.append(f"{INDENT}.lock = .explicit,")
                    elif not {"rep", "rep_ignored"}.isdisjoint(exts):
                        Encodings.append(f"{INDENT}.rep = true,")
                    elif "repne" in exts:
                       Encodings.append(f"{INDENT}.repne = true")
                    else:
                        #Yo i should rename this to like, prefix or sm
                        raise RuntimeError(f"{name}: Unhandled extension {encoding['Extension']}")
                INDENT = INDENT.removeprefix("   ")
                Encodings.append(f"{INDENT}}},")
            immx = 1 
            for idx, i in enumerate(operands):
                if i in ["immv", "imm8", "imm16", "imm32", "imm64", "imms8", "imms32", "immu8", "immu16", "immu32"]:
                    Encodings.append(f"{INDENT}.imm{immx} = {idx},")
                    immx+=1;
            INDENT = INDENT.removeprefix("   ")
            Encodings.append(f"{INDENT}}},")
        INDENT = INDENT.removeprefix("   ")

        Operands.append(f"{INDENT}}},")
        Rules.append(f"{INDENT}}},")
        Encodings.append(f"{INDENT}}},")
        if name in ZIG_KEYWORDS:
            name = f'@"{name}"'
        code = f"pub const {name}: Instruction = .{{\n{'\n'.join(Operands)}\n{'\n'.join(Rules)}\n{'\n'.join(Encodings)}\n}};\n"
        Block+=code


    eblock: list[str] = []
    for i in OpMatch.keys():
        eblock.append(f"{INDENT}{i},") 

    eblock.append(INDENT+"pub fn match(self: Rule, operands: []const encoding.Operand) bool{")
    eblock.append(INDENT*2+"switch(self) {")

    from parser import trailing_number
    for name, operands in OpMatch.items():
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
                p = peek()
                if p != None:
                    match p:
                        case "rmv" | "rv" | "ry" | "axv" | "rymy" | "my":
                            after.append(INDENT*4+f"if(operands[{idx}].size() != operands[{idx+1}].size()) return false;")
                        case "immv":
                            after.append(INDENT*4+f"switch(operands[{idx}].size()){{")
                            after.append(INDENT*5+f".byte => if(operands[{idx+1}].size() != .byte) return false,")
                            after.append(INDENT*5+f".word => if(operands[{idx+1}].size() != .word) return false,")
                            after.append(INDENT*5+f".qword, .dword => if(operands[{idx+1}].size() != .dword) return false,")
                            after.append(INDENT*5+f"else => unreachable,")
                            after.append(INDENT*4+"}")
                        case e:
                            if e.endswith("v"):
                                raise RuntimeError(f"{name}: Unhandled variable size: {e}")
            match o:
                case "rmv":
                    ensureeq()
                    orule = ".mem16 = true, .mem32 = true, .mem64 = true, .gpr16 = true, .gpr32 = true, .gpr64 = true"
                case "axv":
                    ensureeq()
                    orule = ".ax = true, .eax = true, .rax = true"
                case "immv":
                    ensureeq()
                    orule = ".imm16 = true, .imm32 = true, .imm64 = true"
                case "rv":
                    ensureeq()
                    orule = ".gpr16 = true, .gpr32 = true, .gpr64 = true"
                case "ry":
                    ensureeq()
                    orule = ".gpr32 = true, .gpr64 = true"
                case "my":
                    ensureeq()
                    orule = ".mem32 = true, .mem64 = true"
                case "rymy":
                    ensureeq()
                    orule = ".gpr32 = true, .gpr64 = true, .mem32 = true, .mem64 = true"


                case "r32_m16":
                    orule = ".gpr32 = true, .mem16 = true"
                case "r64_m16":
                    orule = ".gpr64 = true, .mem16 = true"
                case "r32_m8":
                    orule = ".gpr32 = true, .mem8 = true"
                case "xmm_m16":
                    orule = ".xmm = true, .mem16 = true"

                case "rm8" | "rm16" | "rm32" | "rm64":
                    s = trailing_number(o)
                    orule = f".gpr{s} = true, .mem{s} = true"

                case "m8" | "m16" | "m32" | "m64" | "m128":
                    s = trailing_number(o)
                    orule = f".mem{s} = true"
                case "r8" | "r16" | "r32" | "r64":
                    s = trailing_number(o)
                    orule = f".gpr{s} = true"
                case "mmx":
                    orule = ".mmx = true"
                case "mmxm64" | "mmxm32":
                    s = trailing_number(o)
                    orule = f".mmx = true, .mem{s} = true"
                case "xmm_m32" | "xmm_m64" | "xmm_m128":
                    orule = f".xmm = true, .mem{trailing_number(o)} = true"
                case e:
                    if e in [
                        "imm8", "imm16", "imm32", "imm64",
                        "moffs8", "moffs16", "moffs32", "moffs64",
                        "imms8", "imms16", "imms32",
                        "immu8", "immu16", "immu32",
                        "al", "ax", "eax", "rax",
                        "cl", "one",
                        "sreg", "fs","gs", "xmm", "mem",        
                    ]:
                        orule = f".{e} = true"
                    else:
                        raise RuntimeError(f"{name}: Unhandled operand match kind: {e}")

            eblock.append(INDENT*4+f"if(!(OperandRule{{{orule}}}).match(operands[{idx}])) return false;")
            eblock = eblock+after
            idx+=1
        eblock.append(INDENT*3+"},")

    eblock.append(INDENT*2+"}")
    eblock.append(INDENT*2+"return true;")
    eblock.append(INDENT+"}")
    eblock.append("")

    def replace_region(lines, name, text):
        start = next(i for i, l in enumerate(lines) if l.strip() == f"//START_{name}") + 1
        end   = next(i for i, l in enumerate(lines) if l.strip() == f"//END_{name}")
        if text and not text.endswith("\n"):
            text += "\n"
        return lines[:start] + [text] + lines[end:]
    
    with open(INSTRUCTION_PATH, "r") as f:
        lines = f.readlines()
    
    lines = replace_region(lines, "ENUM_EAT", "\n".join(eblock))
    lines = replace_region(lines, "EAT", Block)
    
    with open(INSTRUCTION_PATH, "w") as f:
        f.writelines(lines)
if __name__ == '__main__':
    main(len(sys.argv), sys.argv)
