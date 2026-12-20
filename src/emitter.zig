//! This module contains functions to emit bytes based on the operands and instruction meta data
const encoding = @import("encoding.zig");
const Register = @import("register.zig").Register;
const std = @import("std");

const Format = struct{
    /// x86_64 legacy prefixes.
    pub const LegacyPrefixes = struct {
        // prefix group 1
        pub const LOCK: u8 = 0xF0;
        pub const REPNE: u8 = 0xF2;
        pub const REP: u8 = 0xF3;

        // preifx group 3
        pub const OperandOverride: u8 = 0x67;

        // preifx group 4
        pub const AddressSizeOverride: u8 = 0x67;
    };

    pub const Rex = packed struct(u8){
        b: u1 = 0,
        x: u1 = 0,
        r: u1 = 0,
        w: u1 = 0,
        _: u4 = 0b0100,
    };

    pub const Vex3 = packed struct(u24) {
        pp: u2,
        l: bool,
        vvvv: u4,
        w: bool,
        mmmmm: u5,
        b: bool,
        x: bool,
        r: bool,
        _: u8 = 0xC4,
    };

    pub const Vex2 = packed struct(u16) {
        pp: u2,
        l: bool,
        vvvv: u4,
        r: bool,
        _: u8 = 0xC5,
    };

    pub const Evex = packed struct(u32) {
        aaa: u3,
        v2: bool,
        bcast: bool,
        ll: u2,
        z: bool,

        pp: u2,
        x4: bool = true,
        vvvv: u4,
        w: bool,

        mmm: u3,
        b4: bool = false,
        r2: bool,
        b: bool,
        x: bool,
        r: bool,

        opcode: u8 = 0x62,
    };

    pub const ModRM = packed struct(u8){
        rm: u3 = 0,
        reg: u3 = 0,
        mod: u2 = 0,
    };

    pub const SIB = packed struct(u8){
        scale: u2 = 0,
        index: u3 = 0,
        base: u3 = 0,
    };
};

/// Encodes a rex instruction
pub fn emitRex(w: u1, r_r: ?encoding.Operand, r_b: ?encoding.Operand, r_x: ?encoding.Operand) u8{
    var rex: Format.Rex = .{
        .w = w,
    };

    if(r_r)|r|{
        rex.r = @truncate(r.register.encoding >> 3);
    }

    if(r_b)|b|{
        if(b == .register){
            rex.b = @truncate(b.register.encoding >> 3);
        }
        else if(b == .memory){
            if(b.memory.base != null){
                rex.b = @truncate(b.memory.base.?.encoding >> 3);
            }
        }
    }

    if(r_x)|x|{
        if(x == .memory){
            if(x.memory.index != null){
                rex.x = @truncate(x.memory.index.?.encoding >> 3);
            }
        }
    }

    return @backingInt(rex);
}

const ModRMField = union(enum){
    fixed: u3,
    operand: encoding.Operand,
};

const Displacement = enum{
    disp8,
    disp32,
    none
};

const ModRMResults = struct{
    byte: u8 = 0,
    sib_required: bool = false, 
    displacement: Displacement = .none,
};

/// Encodes a modrm prefix 
pub fn emitModRM(rm: ModRMField, reg: ModRMField) ModRMResults{
    var sib_required: bool = false;
    var displacement: Displacement = .none;
    var modrm: Format.ModRM = .{};

    switch (rm) {
        .fixed => |f| modrm.rm = f,
        .operand => |op|{
            if(op == .memory){
                const mem = op.memory;
                const base_low: u3 = if (mem.base) |base|
                    @truncate(base.encoding)
                else
                    0;

                if(mem.rip){
                    return .{
                        .sib_required = false,
                        .displacement = .disp32,
                        .byte = @backingInt(Format.ModRM{
                            .rm = 0b101,
                            .reg = switch (reg) {
                                .fixed => |f| f,
                                .operand => |o| @truncate(o.register.encoding)
                            }
                        })
                    };
                }
                if(mem.base == null or mem.index != null or base_low == 4) sib_required = true;
                if(mem.base == null){
                    displacement = .disp32;
                }else if(base_low  == 5 and mem.displacement == 0){
                    modrm.mod = 0b01;
                    displacement = .disp8;
                }else if(mem.displacement != 0){
                    if(std.math.cast(i8, mem.displacement))|_|{
                        modrm.mod = 0b01;
                        displacement = .disp8;
                    } else {
                        modrm.mod = 0b10;
                        displacement = .disp32;
                    }
                }
                modrm.rm = if(sib_required) 0b100 else base_low;
            }else{
                modrm.mod = 0b11;
                modrm.rm = @truncate(op.register.encoding);
            }
        }
    }
    switch (reg) {
        .fixed => |f| modrm.reg = f,
        .operand => |op| modrm.reg = @truncate(op.register.encoding)
    }
    return .{
        .sib_required = sib_required,
        .displacement = displacement,
        .byte = @backingInt(modrm),
    };
}


/// Takes in an instruction and its operands and shits out the bytes.
pub fn emit(buffer: []u8, instruction: encoding.EncodingForm, operands: []const encoding.Operand) usize{
    var pos: usize = 0;
    const size = switch (instruction.size) {
        .operand => |op| operands[op].size(),
        .fixed => |f| f,
    };
    if(instruction.options.operand_on_16 and size == .word){
        buffer[pos] = Format.LegacyPrefixes.OperandOverride;
        pos+=1;
    }
    
    var force_rex: bool = false;
    for(operands)|o|{
        if(o == .memory){
            if(o.memory.segement)|seg|{
                buffer[pos] = @backingInt(seg);
                pos+=1;
            }
        }else if(o == .register){
            if(o.register.rex){
                force_rex = true;
            }
        }
    }

    if(instruction.prefix)|prefix|{
        switch (prefix) {
            .rex => |prex|{
                const byte = emitRex(
                    if(instruction.options.rex_w and size == .qword) 1 else 0,
                    if(prex.r)|r| operands[r] else null, 
                    if(prex.b)|b| operands[b] else null,
                    if(prex.x)|x| operands[x] else null,
                );
                if(byte != 0x40 or force_rex){
                    buffer[pos] = byte;
                    pos+=1;
                }
            },
        }
    }
    return pos;
}


test "Rex Test"{

    try std.testing.expectEqual(0x40, emitRex(0, null, null, null));
    
    try std.testing.expectEqual(Format.Rex{.w = 1}, @as(Format.Rex, @fromBackingInt(emitRex(1, null, null, null))));
    
    try std.testing.expectEqual(Format.Rex{.r = 1}, @as(Format.Rex, @fromBackingInt(emitRex(0, .{.register = .r8}, null, null))));
    
    try std.testing.expectEqual(Format.Rex{.b = 1}, @as(Format.Rex, @fromBackingInt(emitRex(0, null, .{.register = .r8}, null))));
    try std.testing.expectEqual(Format.Rex{.b = 1}, @as(Format.Rex, @fromBackingInt(emitRex(0, null, .{.memory = .{.base = .r8, .size = .qword}}, null))));

    try std.testing.expectEqual(Format.Rex{.x = 1}, @as(Format.Rex, @fromBackingInt(emitRex(0, null, null, .{.memory = .{.index = .r8, .size = .qword}}))));
}

test "ModRM test" {
    const result = emitModRM(
        .{ .operand = .{ .register = .rax } },
        .{ .fixed = 3 },
    );

    try std.testing.expectEqual(@as(u8, 0xD8), result.byte);
    try std.testing.expect(!result.sib_required);
    try std.testing.expectEqual(Displacement.none, result.displacement);
}
