const std = @import("std");
pub const Assembler = @import("assembler.zig");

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
