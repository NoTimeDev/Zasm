const std = @import("std");
const builtin = @import("builtin");
pub const Assembler = @import("assembler.zig");

pub const Size = enum(u8){
    byte = 1,
    word = 2,
    dword = 4,
    qword = 8,
};

test{
    std.testing.log_level = .debug;
    std.testing.refAllDecls(@This());
}
