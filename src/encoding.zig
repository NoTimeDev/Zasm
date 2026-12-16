//! Internal module provides abstraction's on how instructions are generated

const reg = @import("register.zig");
const root = @import("root.zig");
const std = @import("std");

pub const Options = struct {
    rip: bool = false,
};

pub const InternalOptions = struct {
    rex_on_64: bool = false,
    rex_on_high: bool = false,
    operand_on_16: bool = false,
    
    max_imm: root.Size = .qword,
    min_imm: root.Size = .byte,
};


/// Represents an x86_64 operand
pub const Operand = union(enum){
    pub const Memory = struct {
        scale: enum(u2){
            x1 = 0b00,
            x2 = 0b01,
            x4 = 0b10,
            x8 = 0b11,
        } = .x1,
        index: ?reg.Register = null,
        base: ?reg.Register = null,
        displacement: i32 = 0,
        size: root.Size,
    };
    immediate: i64,
    register: reg.Register, 
    memory: Memory,

    pub fn size(self: *const Operand) root.Size{
        switch (self.*) {
            .register => |r| return r.size,
            .immediate => |imm|{
                if (imm >= std.math.minInt(i8) and imm <= std.math.maxInt(i8)) return .byte;
                if (imm >= std.math.minInt(i16) and imm <= std.math.maxInt(i16)) return .word;
                if (imm >= std.math.minInt(i32) and imm <= std.math.maxInt(i32)) return .dword;
                return .qword;
            },
            .memory => |mem| return mem.size,
        }
    }
};

pub const RexPrefix = struct {
    w: u1 = 0,
    r: ?u3 = null,
    x: ?u3 = null,
    b: ?u3 = null,
};

pub const ModrmField = union(enum){
    fixed: u3,
    operand: u4,
};

pub const Modrm = struct {
    reg: ModrmField,
    rm: ModrmField
};

pub const Prefix = union(enum){
    rex: RexPrefix,
};

pub const Encoding = union(enum){
    modrm: Modrm,
    oi: OpcodeImmediate
};

pub const OpcodeImmediate = struct{
    reg: u4 = 0,
};

/// A collection of x86_64 instructions
pub const Instruction = struct {
    prefix: ?Prefix = null,
    opcode: []const u8,
    encoding: ?Encoding = null,
    options: InternalOptions = .{},
    size: union(enum){
        fixed: root.Size,
        operand: u4,
    },

    pub const mov_rm_r_64: Instruction = .{
        .prefix = .{
            .rex = .{
                .r = 1,
                .x = 0,
                .b = 0,
            }, 
        },
        .opcode = &.{0x89},
        .encoding = .{ .modrm = .{
            .rm = .{ .operand = 0 },
            .reg = .{ .operand = 1 },
        }},
        .options = .{
            .rex_on_64 = true,
            .operand_on_16 = true,
        },
        .size = .{ .operand = 1 },
    };

    pub const mov_rm_r_8: Instruction = .{
        .prefix = .{
            .rex = .{
                .r = 1,
                .x = 0,
                .b = 0,
            }
        },
        .opcode = &.{0x88},
        .encoding = .{ .modrm = .{
            .rm = .{ .operand = 0 },
            .reg = .{ .operand = 1 },
        }},
        .options = .{
            .rex_on_high = true,
        },
        .size = .{ .fixed = .byte },
    };

    pub const mov_r_64_imm: Instruction = .{
        .prefix = .{
            .rex = .{
                .b = 0,
            }
        },
        .opcode = &.{0xB8},
        .encoding = .{ .oi = .{
            .reg = 0,
        } },
        .options = .{
            .rex_on_64 = true,
            .operand_on_16 = true,
            .min_imm = .word,
        },
        .size = .{ .operand = 0 },
    };
    
    pub const mov_rm_64_imm: Instruction = .{
        .prefix = .{
            .rex = .{
                .x = 0,
                .b = 0,
            }, 
        },
        .opcode = &.{0xC7},
        .encoding = .{ .modrm = .{
            .rm = .{ .operand = 0 },
            .reg = .{ .fixed = 0 },
        }},
        .options = .{
            .rex_on_64 = true,
            .operand_on_16 = true,
            .min_imm = .word,
            .max_imm = .dword
        },
        .size = .{ .operand = 0 },
    };
};
