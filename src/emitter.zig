const std = @import("std");
const root = @import("root.zig");
const reg = @import("register.zig");
const encoding = @import("encoding.zig");
const bits = @import("bits.zig");

inline fn ishigh(register: reg.Register) bool{
    const Register = reg.Register;
    const ec = register.encoding;
    return ec == Register.ah.encoding or ec == Register.ch.encoding or ec == Register.dh.encoding or ec == Register.bh.encoding; 
}

const Rex = packed struct{
    b: u1 = 0,
    x: u1 = 0,
    r: u1 = 0,
    w: u1 = 0,
    _: u4 = 0b0100,
};

const ModRM = packed struct {
    rm: u3 = 0,
    reg: u3 = 0,
    mod: u2 = 0,
};

const Sib = packed struct {
    base: u3 = 0,
    index: u3 = 0,
    scale: u2 = 0,
};
const Disp = enum{none, disp8, disp32};
fn emitModRM(ins_modrm: encoding.Modrm, operands: []const encoding.Operand, options: encoding.Options) struct{
    modrm: ModRM,
    needs_sib: bool,
    disp: Disp,
}{
    if(options.rip){
        return .{
            .modrm = .{
                .rm = 0b101,
                .reg = switch (ins_modrm.reg) {
                    .fixed => |f| f,
                    .operand => |op| @truncate(operands[op].register.encoding)
                }
            },
            .needs_sib = false,
            .disp = .disp32,
        };
    }
    var modrm: ModRM = .{};
    var needs_sib: bool = false;
    var disp: Disp = .none;

    if(ins_modrm.rm == .operand){
        const rmop = operands[ins_modrm.rm.operand];
        if(rmop == .register and ins_modrm.reg == .operand){
            modrm.mod = 0b11;
            modrm.rm = @truncate(operands[ins_modrm.rm.operand].register.encoding);
        }
        else if(rmop == .memory){
            const mem = rmop.memory;
            const base_low: u3 = if (mem.base) |base|
                @truncate(base.encoding)
            else
                0;

            if(mem.base == null or mem.index != null or base_low == 4) needs_sib = true;

            if(mem.base == null){
                disp = .disp32;
            }else if (base_low == 5 and mem.displacement == 0) {
                modrm.mod = 0b01;
                disp = .disp8;
            } else if (mem.displacement != 0) {
                if (mem.displacement >= std.math.minInt(i8) and mem.displacement <= std.math.maxInt(i8)) {
                    modrm.mod = 0b01;
                    disp = .disp8;
                } else {
                    modrm.mod = 0b10;
                    disp = .disp32;
                }
            }

            modrm.rm = if (needs_sib) 0b100 else base_low;
        }
    }else{
        modrm.mod = 0;
        modrm.rm = ins_modrm.rm.fixed;
    }
    modrm.reg = switch (ins_modrm.reg) {
        .fixed => |f| f,
        .operand => |op| @truncate(operands[op].register.encoding)
    };

    return .{
        .modrm = modrm,
        .needs_sib = needs_sib,
        .disp = disp
    };
}

pub fn emitSib(mem: encoding.Operand.Memory) Sib{
    const sib: Sib = .{
        .scale = @intFromEnum(mem.scale),
        .base = if(mem.base)|base| @truncate(base.encoding) else 0b101,
        .index = if(mem.index)|base| @truncate(base.encoding) else 0b100,
    };
    return sib;
}

pub fn encode(buffer: []u8, instruction: encoding.Instruction, operands: []const encoding.Operand, options: encoding.Options) !usize{
    var pos: usize = 0;
    const size: root.Size = switch (instruction.size) {
        .fixed => |f| f,
        .operand => |idx| operands[idx].size(),
    };

    if(size == .word and instruction.options.operand_on_16){
        buffer[pos] = 0x66;
        pos+=1;
    }
    if(instruction.encoding)|e|{
        if(e == .modrm){
            const m = e.modrm;
            if(m.rm == .operand and operands[m.rm.operand] == .memory) blk: {
                const mem = operands[m.rm.operand].memory;
                if(mem.base)|b|{
                    if(b.size == .dword){
                        buffer[pos] = 0x67;
                        pos+=1;
                        break :blk;
                    }
                }
                if(mem.index)|i|{
                    if(i.size == .dword){
                        buffer[pos] = 0x67;
                        pos+=1;
                        break :blk;
                    }
                }
            }
        }
    }
    var force_rex: bool = false;
    for(operands)|op|{
        if( (op == .register and (op.register.rex or bits.getRex(op.register.encoding) == 1) ) ){
            force_rex = true;
            break;
        }
    }
    if(instruction.prefix)|prefix|{
        switch (prefix) {
            .rex => |rex_p|{
                if(instruction.options.rex_on_64 and size == .qword or force_rex){
                    var rex: Rex = .{};

                    if(instruction.options.rex_on_64 and size == .qword)
                        rex.w = 1;
                    
                    if(rex_p.r)|r|
                        rex.r = bits.getRex(operands[r].register.encoding);
                    

                    if(rex_p.b)|b| if(operands[b] == .register){
                        rex.b = bits.getRex(operands[b].register.encoding);
                    }else{ 
                        rex.b = if(operands[b].memory.base)|base|
                            bits.getRex(base.encoding)
                        else 0;
                    };

                    if(rex_p.x)|x| if(operands[x] == .memory){
                        rex.x = if(operands[x].memory.index)|index|
                            bits.getRex(index.encoding)
                        else 0;
                    };

                    buffer[pos] = @bitCast(rex);
                    pos+=1;
                }
            }
        }
    }
    
    @memcpy(buffer[pos..pos+instruction.opcode.len], instruction.opcode);
    pos+=instruction.opcode.len;

    if(instruction.encoding)|e|{
        if(e == .modrm){
            const m = e.modrm;
            const modrm = emitModRM(m, operands, options);
            buffer[pos] = @bitCast(modrm.modrm);
            pos+=1;
            if(modrm.needs_sib){
                const mem = operands[m.rm.operand].memory;
                const sib = emitSib(mem);
                buffer[pos] = @bitCast(sib);
                pos+=1;
            }
            if(modrm.disp != .none){
                const mem = operands[m.rm.operand].memory;
                if(modrm.disp == .disp8){
                    buffer[pos] = @bitCast(@as(i8, @intCast(mem.displacement)));
                    pos+=1;
                }else{
                    std.mem.writeInt(i32, @ptrCast(buffer[pos..pos+4].ptr), mem.displacement, .little);
                    pos+=4;
                }
            }
        }else if(e == .oi){
            const oi = e.oi;
            if(operands[oi.reg] == .register){
                buffer[pos-1]+=@as(u3, @truncate(operands[oi.reg].register.encoding));
            }
        }
    }
    for(operands)|op|{
        if(op == .immediate){
            const imm_size = @min(@intFromEnum(instruction.options.max_imm), @max(@intFromEnum(size), @intFromEnum(instruction.options.min_imm)));
            switch (imm_size) {
                1 => buffer[pos] = @intCast(op.immediate),
                2 => std.mem.writeInt(i16, @ptrCast(buffer[pos..pos+2].ptr), @intCast(op.immediate), .little),
                4 => std.mem.writeInt(i32, @ptrCast(buffer[pos..pos+4].ptr), @intCast(op.immediate), .little),
                8 => std.mem.writeInt(i64, @ptrCast(buffer[pos..pos+8].ptr), @intCast(op.immediate), .little),
                else => unreachable
            }
            pos+=imm_size;
        }
    } 
    return pos;
}
