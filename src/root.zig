const std = @import("std");
const alloc = @import("alloc.zig");
const emitter = @import("emitter.zig");

pub const Size = enum(u8){
    byte = 1,
    word = 2,
    dword = 4,
    qword = 8,
};

test {
    std.testing.refAllDecls(@This());
    std.testing.refAllDecls(emitter);
    std.testing.refAllDecls(alloc);
}
