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
from typing import cast


INSTRUCTIONS: list[str] = [
    "mov",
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
            
                extension: str = inst[1:inst.index("]")]
                inst = inst[inst.index("]")+2:]
            
            else:

                extension: str = ""
            
            spli = inst.partition(" ")
            name, operands = spli[0], spli[2]
            
            if name in INSTRUCTIONS:
                enc: str = e.get("any") or e.get("x64")
                
                operandList = parser.parse_operands(operands)
                if operandList == None:
                    continue

                encodingList = parser.parse_encoding(enc)
                if encodingList == None:
                    continue
                
                Groups.setdefault(name, []).append((operandList, encodingList))

if __name__ == '__main__':
    main(len(sys.argv), sys.argv)
