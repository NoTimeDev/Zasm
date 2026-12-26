"""
The module parses the text of encodings and operands into structure data.
"""
import enum
from typing import Optional
import re 
import string
import zig

def is_valid_hex(s: str) -> bool:
    return bool(s) and all(c in string.hexdigits for c in s)

def trailing_number(s: str) -> str:
    i = len(s)

    while i > 0 and s[i - 1].isdigit():
        i -= 1

    return s[i:]

VARIABLE_OPERANDS = [
    "axv",
    "immv",

    "rv", "ry", "my", "mv", "xy", "mxy",

    "r32/m16", "r32/m16", "r64/m16", "r32/m8", "xmm/m16",
    "rv/mv", "ry/my", "xy/mxy",
    "xmm/m32", "xmm/m64", "mm/m32", "xmm/m8"
]

def parse_operands(name: str, operands: str) -> Optional[list[str]]:
    # All operands to be ignore, instruction kind not supporte but dont error.
    operandList: list[str] = []

    if len(operands) > 1 and operands[1] == ':':
        operands = operands[2:]
    operandParsed: list[str] = [ re.sub(r"^[RWXrwx]:", "", re.sub(r"@\d+", "", re.sub(r"\[\d+:\d+\]", "", x.strip()))).strip("~") for x in operands.split(", ") if x.strip("~") ]
   
    #opcodes stored excatly as they are written

    #General rule can only end with v is the size varies/
    HANDLE = VARIABLE_OPERANDS + [
        "r8", "r16", "r32", "r64",
        "m8", "m16", "m32", "m64", "m128",
        "m",
        
        "imm8", "imm16", "imm32", "imm64",
        "imms8", "imms32",
        "immu8", "immu16", "immu32",
        "rel8", "rel16", "rel32",
       
        "al", "ax", "eax", "rax",
        "dx",
        "cl", "1", "st0", "sti",

        "xmm", "ymm", "sreg", "fs", "gs",
    
        "m8_abs", "m16_abs", "m32_abs", "m64_abs",

        "r8/m8", "r16/m16", "r32/m32", "r64/m64", "m256",
        "xmm/m128", "ymm/m256", "mm", "mm/m64",
        "creg", "dreg",
        "m8(ds:zsi)", "m8(es:zdi)", "m16(ds:zsi)", "m16(es:zdi)", "m32(ds:zsi)",
        "m32(es:zdi)", "m64(ds:zsi)", "m64(es:zdi)", "m16_16","m16_32", "m16_64",
        "m32_fp", "m64_fp", "m80_dec", "m80_bcd", "m16_int", "m32_int", "m64_int", "m80_fp",
        "vm32x","vm32y","vm64x","vm64y",
    ]
    IGNORE = []
    #This seems pointless and it kinda is but it just ensures that we can handle all of these operands.
    for op in operandParsed:
        if op in HANDLE:
            operandList.append(op)
        elif op in IGNORE:
            return None
        elif op.startswith("<") and op.endswith(">"):
            continue
        else:
            raise RuntimeError(f"{name}: Unsupported operand, add to ingore or create match: '{op}'")
    return operandList


def findvariable(operands: list[str]) -> Optional[int]:
    for idx, op in enumerate(operands):
        if op in VARIABLE_OPERANDS:
            return idx 
    return None
def parse_encoding(extension: Optional[str], name: str, encoding: str, operands: list[str], category: str) -> Optional[zig.EncodingForm]:
    enc = encoding[encoding.index(":")+2:]

    etype = encoding[:min(encoding.index(" "), encoding.index(":"))] 
    etype = "m" if etype == "op" and re.search(r"/[0-7]\b", encoding) else etype

    Enc: zig.EncodingForm = zig.EncodingForm(
        opcode=[]
    ) 
    IGNORE = ("ib", "iw", "NFx", "id", "11:rrr:bbb", "iq", "/r", "iv", "NP", "moff", "cb", "cw", "cd")
    if enc.startswith("VEX"):
        vex = zig.Vex()
        parts = enc[:enc.index(" ")].split(".")[1:]
        for p in parts:
            match p:
                case "LZ" | "L0" | "128" | "LIG":
                    vex.l = "l0"
                case "256" | "L1":
                    vex.l = "l1"
                case "Lxy":
                    vex.l = findvariable(operands)
                
                case "F2":
                    vex.pp = zig.MandatoryPrefix.pF2 
                case "F3":
                    vex.pp = zig.MandatoryPrefix.pF3 
                case "66":
                    vex.pp = zig.MandatoryPrefix.p66

                case "0F3A":
                    vex.map = zig.Vex.OpcodeMap.map_0F_3A
                case "0F38":
                    vex.map = zig.Vex.OpcodeMap.map_0F_38
                case "0F":
                    vex.map = zig.Vex.OpcodeMap.map_0F 

                case "W0":
                    vex.w = "w0"
                case "W1":
                    vex.w = "w1"

                case "Wy":
                    vex.w = findvariable(operands) 
                case "NP" | "WIG":
                    pass 
                case _:
                    raise RuntimeError(f"{name}: Unhandled vex value: {p}")
        Enc.prefix.prefix = vex 
        enc = enc[enc.index(" ")+1:]
    match etype:
        case "op":
            if not set(operands).isdisjoint(["m8_abs", "m16_abs", "m32_abs", "m64_abs"]):
                Enc.operandEncoding = zig.Moffs(op=0)
                for idx, op in enumerate(operands):
                    if "_abs" in op:
                        Enc.operandEncoding.op = idx 
                        break


            for b in enc.split(" "):
                if b in IGNORE:
                    pass
                elif b.endswith("+r") or b.endswith("+i"):
                    for idx, op in enumerate(operands):
                        SKIP = [
                            "imm8", "imm16", "imm32", "imm64",
                            "imms8", "imms32",
                            "immu8", "immu16", "immu32",
                            "rel8", "rel16", "rel32",
                            "al", "ax", "eax", "rax",
                            "dx",
                            "cl", "1", "st0",
                            "fs", "gs",
                            "r32/m16", "r32/m16", "r64/m16", "r32/m8", "xmm/m16",
                            "rv/mv", "ry/my", "r8/m8", "r16/m16", "r32/m32", "r64/m64", 
                            "xmm/m32", "xmm/m64", "xmm/m128", "mm", "mm/m64", "mm/m32",
                            "m8(ds:zsi)", "m8(es:zdi)", "m16(ds:zsi)", "m16(es:zdi)", "m32(ds:zsi)",
                            "m32(es:zdi)", "m64(ds:zsi)", "m64(es:zdi)", "m16_16","m16_32", "m16_64",
                            "m32_fp", "m64_fp", "m80_dec", "m80_bcd", "m16_int", "m32_int", "m64_int", "m80_fp"
                        ]
                        if op not in SKIP:
                            if op not in ["r8", "sti", "r16", "r32", "r64", "ry", "rv"]:
                                raise RuntimeError(f"{name}: Unhandled Operand {op}")
                            if Enc.operandEncoding != None:
                                Enc.operandEncoding.op = idx # pyright: ignore
                            else:
                                Enc.operandEncoding = zig.OpEmm(op=idx)
                            if b.endswith("+r"):
                                if Enc.prefix.prefix == None:
                                    Enc.prefix.prefix = zig.Rex()
                                Enc.prefix.prefix.b = idx

                    Enc.opcode.append("0x"+b[:-2])
                elif b == "REX.W":
                    if Enc.prefix.prefix == None:
                        Enc.prefix.prefix = zig.Rex()
                    Enc.prefix.prefix.w = "w1"
                else:
                    if(is_valid_hex(b)):
                        Enc.opcode.append(f"0x{b}")
                    else:
                        raise RuntimeError(f"{name}: Unhandled byte kind: {b}")
            
        case "mr" | "m" | "rm" | "rvm" | "rmv" | "vm" | "r" | "mvr" | "rm_":
            if etype == "r":
                etype = "m"
            def get(letter: str) -> zig.Fixed | zig.Operand:
                f = etype.find(letter)
                if f != -1:
                    return zig.Operand(op=f)
                else:
                    return zig.Fixed(val=0)

            Enc.operandEncoding = zig.ModRM(rm=get("m"), reg=get("r"))
            for b in enc.split(" "):
                if b in IGNORE:
                    pass 
                elif b == "REX.W":
                    if Enc.prefix.prefix == None:
                        Enc.prefix.prefix = zig.Rex()
                    Enc.prefix.prefix.w = "w1"
                elif re.match("/[0-7]", b):
                    Enc.operandEncoding.reg = zig.Fixed(val=int(b[1:]))
                else:
                    if(is_valid_hex(b)):
                        Enc.opcode.append(f"0x{b}")
                    else:
                        raise RuntimeError(f"{name}: Unhandled byte kind: {b}, {encoding}")
            if Enc.prefix.prefix == None:
                Enc.prefix.prefix = zig.Rex()
            
            if etype.find("r") != -1:
                Enc.prefix.prefix.r = etype.find("r")
            Enc.prefix.prefix.b = etype.find("m")
            Enc.prefix.prefix.x = etype.find("m")
            if etype.find("v") != -1:
                Enc.prefix.prefix.vvvv = etype.find("v") # pyright: ignore
        case "rvms":
            return None
        case e:
            raise RuntimeError(f"{name}: Unhandled encoding format: {encoding}")
    imm = 0 
    for idx, op in enumerate(operands):
        if "imm" in op or "rel" in op:
            if imm == 0:
                Enc.imm1 = idx 
            else:
                Enc.imm2 = idx
            imm+=1
    if category in ["GP", "SSE SIMD", "AVX SIMD CRYPTO_HASH", "AVX SIMD", "MMX SIMD", "MMX STATE", "SSE STATE", "SSE SIMD CRYPTO_HASH", "AVX STATE"]:
        if category == "GP":
            v = findvariable(operands)
            if v != None:
                if Enc.prefix.prefix == None:
                    Enc.prefix.prefix = zig.Rex()
                Enc.prefix.prefix.w = v
                Enc.options.operand_on_16 = v
        match Enc.opcode[0]:
            case "0x66":
                if category == "GP":
                    Enc.options.operand_on_16 = "g"
                    Enc.opcode = Enc.opcode[1:]
                else:
                    Enc.prefix.mprefix = zig.MandatoryPrefix.p66
                    Enc.opcode = Enc.opcode[1:]
            case "0xF3":
                Enc.prefix.mprefix = zig.MandatoryPrefix.pF3
                Enc.opcode = Enc.opcode[1:]
            case "0xF2":
                Enc.prefix.mprefix = zig.MandatoryPrefix.pF2
                Enc.opcode = Enc.opcode[1:]
    else:
        IGNORE = ["FPU"]
        if category not in IGNORE:
            raise RuntimeError(f"{name}: Unhandled category: {category}")
    if extension != None:
        exts = extension.split("|")
        KNOWN = {"lock_implicit", "lock", "rep", "rep_ignored", "repne"}
        if not set(exts) <= KNOWN:
            raise RuntimeError(f"{name}: Unhandled extension {extension}")
        
        if "lock_implicit" in exts:
            Enc.options.lock = zig.Options.Lock.implicit
        elif "lock" in exts:
            Enc.options.lock = zig.Options.Lock.explicit
        elif "rep" in exts or "rep_ignored" in exts:
            Enc.options.rep = True 
        elif "repne" in exts:
            Enc.options.repne = True
            
    return Enc
