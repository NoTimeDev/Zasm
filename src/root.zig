//! This module provides the needed tools to generate assembly at runtime.
const std = @import("std");
pub const Assembler = @import("assembler.zig");
pub const Memory = @import("encoding.zig").Operand.Memory;
pub const Register = @import("register.zig").Register;
pub const Immediate = @import("encoding.zig").Operand.Immediate;
pub const Operand = @import("encoding.zig").Operand;

/// Represent the size of an operand.
pub const Size = enum(u8) {
    byte = 1,
    word = 2,
    dword = 4,
    qword = 8,
    tword = 10,
    oword = 16,
    yword = 32,
};

test {
    std.testing.refAllDecls(@This());
}
