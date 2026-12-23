"""
The module parses the text of encodings and operands into structure data.
"""
from dataclasses import dataclass

@dataclass
class ModRM:
    operand: str = ""

Encoding = ModRM 
def parse_operands(operands: str) -> list[str]:
    operandList: list[str] = []

    if operands[1] == ':':
        operands = operands[2:]
    operandParsed: list[str] = [x.strip("~") for x in operands.split(", ")]
    print(operandParsed)
    
    for op in operandParsed:
        if i in ["r8/"]
    return operandList

def parse_encoding(encoding: str) -> Encoding:
    return ModRM(operand="0") 
