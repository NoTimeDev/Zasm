//! A struct used to manage the bytes produced by instructions.
const Assembler = @This();

const alloc = @import("alloc.zig");
const emitter = @import("emitter.zig");
const std = @import("std");
const encoding = @import("encoding.zig");
const Instruction = @import("instruction.zig");

/// Owns executable memory containing machine code produced by an `Assembler`.
///
/// The memory is allocated directly through the operating system and is
/// independent of the allocator supplied to `Assembler`.
pub const Code = struct {
    bytes: []u8,
    len: usize,

    /// Frees the executable memory
    pub fn deinit(self: *const Code) void {
        alloc.free(self.bytes);
    }

    /// Returns a function pointer to the bytes.
    pub fn function(self: *const Code, comptime funcptr: type) funcptr {
        return @ptrCast(self.bytes.ptr);
    }

    /// Returns an immutable slice to the executable bytes.
    pub fn slice(self: *const Code) []const u8 {
        return self.bytes[0..self.len];
    }
};

bytes: std.ArrayList(u8),
allocator: std.mem.Allocator,

/// Creates a new Assembler
pub fn init(allocator: std.mem.Allocator) Assembler {
    return .{ .allocator = allocator, .bytes = .empty };
}

/// Deinits an assembler.
pub fn deinit(self: *Assembler) void {
    self.bytes.deinit(self.allocator);
}

// Internal function used to find the appropriate encoding for an instruction, based on the operands.
fn findMatch(instruction: Instruction, operands: []const encoding.Operand) !encoding.EncodingForm {
    for (0..instruction.rules.len) |idx| {
        const instr = instruction.encodings[idx];

        const operand = instruction.operands[idx];
        if (operand != operands.len) continue;
        if(operand == 0) return instr;

        const rule = instruction.rules[idx];
        if (!rule.match(operands)) continue;

        // FOUND IT!
        return instr;
    }
    return error.FoundNoMatch;
}

/// Writes the bytes emitted by an instruction to the internal buffer.
pub fn emit(self: *Assembler, instruction: Instruction, operands: []const encoding.Operand) !void {
    if (operands.len > 4) return error.TooMuchOperands;
    var high: bool = false;
    var rex: bool = false;

    for (operands) |op| {
        try op.verify();
        switch (op) {
            .register => |r| {
                if (r.needsRex()) rex = true;
                if (r.ishigh()) high = true;
            },
            .memory => |m| {
                if (m.base) |b| {
                    if (b.needsRex()) rex = true;
                }
                if (m.index) |i| {
                    if (i.needsRex()) rex = true;
                }
            },
            else => {},
        }
    }
    if (high and rex) return error.HighAndRex;

    var buffer: [15]u8 = undefined;
    const match = try findMatch(instruction, operands);
    const pos = try emitter.emit(&buffer, match, operands);
    try self.bytes.appendSlice(self.allocator, buffer[0..pos]);
}

/// Converts the internal buffer into a `Code` instance allowing you to execute the bytes.
///
/// This also resets the `Assembler` instance.
pub fn take(self: *Assembler) !Code {
    const len = self.bytes.items.len;
    if (len == 0) return error.EmptyBuffer;

    const ptr = try alloc.alloc(len);
    @memcpy(ptr[0..len], self.bytes.items);

    try alloc.protect(ptr);

    const new = init(self.allocator);
    self.deinit();
    self.* = new;

    return .{ .len = len, .bytes = ptr };
}
test {
    std.testing.refAllDecls(@This());
    std.testing.refAllDecls(emitter);
    std.testing.refAllDecls(alloc);
}

pub fn toReadableAsm(allocator: std.mem.Allocator, io: std.Io, code: *const Code, dir: std.Io.Dir) ![]const u8 {
    const gpa = allocator;

    try dir.writeFile(io, .{ .data = code.slice(), .sub_path = "code.bin" });

    const res = try std.process.run(gpa, io, .{
        .argv = &.{ "objdump", "-M", "intel", "-D", "-b", "binary", "-m", "i386:x86-64", "code.bin" },
        .cwd = .{ .dir = dir },
    });
    defer gpa.free(res.stderr);
    errdefer gpa.free(res.stdout);

    if (!res.term.success()) {
        std.debug.print("objdump failed: {any}\nstderr: {s}\n", .{ res.term, res.stderr });
        return error.ObjdumpFailed;
    }
    return res.stdout;
}

const Size = @import("root.zig").Size;
const mem: encoding.Operand.Memory = .{ .size = .dword, .base = .r12};

test "General" {
    var tmp_dir = std.testing.tmpDir(.{});
    defer tmp_dir.cleanup();

    var a: Assembler = .init(std.testing.allocator);
    defer a.deinit();

    try a.emit(Instruction.movabs, &.{ .{ .register = .r11 }, .{ .immediate = .{ .int = 90, .size = .qword } } });
    try a.emit(Instruction.mov, &.{ .{ .register = .rax }, .{ .memory = .{ .size = .qword, .displacement = 0x1234} } });
    try a.emit(Instruction.mov, &.{ .{ .register = .rax }, .{ .memory = .{ .size = .qword, .index = .rcx, .scale = .x4, .displacement = 0x10} } });
    try a.emit(Instruction.mov, &.{ .{ .register = .rax }, .{ .memory = .{ .size = .qword, .displacement = 0x10, .rip = true} } });
    
    try a.emit(Instruction.mov, &.{ .{ .register = .rax }, .{ .memory = .{ .size = .qword, .base = .rax, .displacement = 127} } });
    try a.emit(Instruction.mov, &.{ .{ .register = .rax }, .{ .memory = .{ .size = .qword, .base = .rax, .displacement = 128} } });

    const code = try a.take();
    defer code.deinit();
}
