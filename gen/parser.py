"""
The module parses the text of encodings and operands into structure data.
"""
from dataclasses import dataclass
import json
from os import EFD_NONBLOCK
from typing import Optional
import re 
import string
from typing_extensions import NoExtraItems

def is_valid_hex(s: str) -> bool:
    return bool(s) and all(c in string.hexdigits for c in s)

def trailing_number(s: str) -> str:
    i = len(s)

    while i > 0 and s[i - 1].isdigit():
        i -= 1

    return s[i:]

def parse_operands(name: str, operands: str) -> Optional[list[str]]:
    # All operands to be ignore, instruction kind not supporte but dont error.
    IGNORE = ["creg", "dreg"]
    operandList: list[str] = []

    if len(operands) > 1 and operands[1] == ':':
        operands = operands[2:]
    operandParsed: list[str] = [ re.sub(r"^[RWXrwx]:", "", re.sub(r"@\d+", "", re.sub(r"\[\d+:\d+\]", "", x))).strip("~") for x in operands.split(", ") if x.strip("~") ]
   
    #opcodes stored excatly as they are written

    #General rule can only end with v is the size varies/
    SAME = [
        "axv",
        "immv",
        
        "rv", "ry", "my",

        "r8", "r16", "r32", "r64",
        "m8", "m16", "m32", "m64", "m128",
        "imm8", "imm16", "imm32", "imm64",
        "imms8", "imms32",
        "immu8", "immu16", "immu32",
        "al", "ax", "eax", "rax",
        "cl",

        "xmm", "sreg", "fs", "gs",
    ]
    for op in operandParsed:
        if op == "rv/mv":
            operandList.append("rmv")
        elif op == "ry/my":
            operandList.append("rymy")
        elif op in SAME:
            operandList.append(op)

        elif op in ["r8/m8", "r16/m16", "r32/m32", "r64/m64"]:
            operandList.append("rm"+trailing_number(op))


        elif op in ["xmm/m32", "xmm/m64", "xmm/m128"]:
            operandList.append("xmm_m"+trailing_number(op))
        elif op  == "mm":
            operandList.append("mmx")
        elif op in ["mm/m64", "mm/m32"]:
            operandList.append("mmxm"+trailing_number(op))
        
        elif op in ["rel8", "rel16", "rel32"]:
            operandList.append("imm"+trailing_number(op))
        
        elif op in ["m8_abs", "m16_abs", "m32_abs", "m64_abs"]:
            operandList.append("moffs"+trailing_number(op[:-4]))
        
        elif op in ["r32/m16", "r32@16/m16"]:
            operandList.append("r32_m16")
        elif op == "r64/m16":
            operandList.append("r64_m16")
        elif op == "r32/m8":
            operandList.append("r32_m8")
        elif op == "xmm/m16":
            operandList.append("xmm_m16")
        elif op == "m":
            operandList.append("mem")

        elif op == "r32@16":
            operandList.append("r32")

        elif op == "1":
            operandList.append("one")
        elif op in IGNORE:
            return None
        elif op.startswith("<") and op.endswith(">"):
            continue
        else:
            raise RuntimeError(f"{name}: Unsupported operand, add to ingore or create match: '{op}'")
    return operandList


def parse_encoding(name: str, encoding: str, operands: list[str], category: str) -> dict:
    enc = encoding[encoding.index(":")+2:]

    etype = encoding[:encoding.index(" ")] 
    etype = "m" if etype == "op" and re.search(r"/[0-7]\b", encoding) else etype

    def findvariable(operands: list[str]) -> Optional[int]:
        for idx, op in enumerate(operands):
            if op.endswith("v") or op in ["r64_m16", "r32_m16"]:
                return idx 
        return None

    """
    Basic rules every encoding. must have
    OPCODE,
    """
    Enc: dict = {
        "REX.W": None,
        "O16": None,
        "Opcode" : [],
        "Category" : category,
        "MPrefix": None,
    }
    IGNORE = ("ib", "iw", "id", "iq", "/r", "iv", "NP", "moff", "cb", "cw", "cd")
    match etype:
        case 'op':
            Enc: dict = Enc | {
                "Kind" : "OpMoff" if not set(operands).isdisjoint(["moffs16", "moffs8", "moffs32", "moffs64"]) else "Opemm",
                "Operand" : None,
            }
            for b in enc.split(" "):
                if b.endswith("+r"):
                    for idx, op in enumerate(operands):
                        SKIP = [
                            "imm8", "imm16", "imm32", "imm64",
                            "imms8", "imms32",
                            "immu8", "immu16", "immu32",
                            "al", "ax", "eax", "rax",
                            "fs", "gs",
                        ]
                        if op not in SKIP:
                            if op not in ["r8", "r16", "r32", "r64", "rv"]:
                                raise RuntimeError(f"{name}: Unhandled Operand {op}")
                            Enc['Operand'] = idx 
                    Enc['Opcode'].append("0x"+b[:-2])
                elif b == "REX.W":
                    Enc['REX.W'] = "FIXED" 
                elif b in IGNORE:
                    pass 
                else:
                    if(is_valid_hex(b)):
                        Enc['Opcode'].append("0x"+b)
                    else:
                        raise RuntimeError(f"{name}: Unhandled byte kind: {b}")
            if Enc["Opcode"][0] == "0x66":
                Enc['Opcode'] = Enc['Opcode'][1:]
                Enc['O16'] = "FIXED" 

            v = findvariable(operands)
            if v != None:
                Enc['REX.W'] = f"OPERAND-{v}"
                Enc['O16'] = f"OPERAND-{v}" 
            if Enc['Kind'] == "OpMoff":
                for idx, op in enumerate(operands):
                    if op.startswith("moffs"):
                        Enc["Operand"] = idx
        case 'mr' | "rm" | "m" as en:
            Enc['Kind'] = "ModRM"
            if en == "mr":
                Enc: dict = Enc | {
                    "RM" : "OPERAND-0",
                    "REG" : "OPERAND-1",
                }
            elif en == "rm":
                Enc: dict = Enc | {
                    "RM" : "OPERAND-1",
                    "REG" : "OPERAND-0",
                }
            else:
                Enc: dict = Enc | {
                    "RM" : "OPERAND-0",
                    "REG" : None,
                }
            for b in enc.split(" "):
                if b == "REX.W":
                    Enc['REX.W'] = "FIXED" 
                elif b in IGNORE:
                    pass
                elif re.match("/[0-7]", b):
                    if(Enc['REG'] != None):
                        raise RuntimeError(f"{name}: reg fixed while reg is non-null")
                    Enc['REG'] = f"FIXED-{b[1:]}"
                else:
                    if(is_valid_hex(b)):
                        Enc['Opcode'].append("0x"+b)
                    else:
                        raise RuntimeError(f"{name}: Unhandled byte kind: {b}")
            if Enc["Opcode"][0] == "0x66":
                Enc['Opcode'] = Enc['Opcode'][1:]
                Enc['O16'] = "FIXED" 
            if Enc['REG'] == None:
                Enc['REG'] = "FIXED-0"
            v = findvariable(operands)
            if v != None:
                Enc['REX.W'] = f"OPERAND-{v}"
                Enc['O16'] = f"OPERAND-{v}" 
        case e:
            raise RuntimeError(f"{name}: Unhandled encoding format: {e}-{encoding}")


    if category in ["SSE SIMD", "MMX SIMD", "GP", "SSE SIMD CRYPTO_HASH"]:
        match Enc['Opcode'][0]:
            case "0x66":
                Enc['MPrefix'] = "p66"
                Enc['Opcode'] = Enc['Opcode'][1:]
            case "0xF3":
                Enc['MPrefix'] = "pF3"
                Enc['Opcode'] = Enc['Opcode'][1:]
            case "0xF2":
                Enc['MPrefix'] = "pF2"
                Enc['Opcode'] = Enc['Opcode'][1:]
    else:
        raise RuntimeError(f"{name}: Unhandled category: {category}")
    return Enc
