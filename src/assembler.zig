//! A struct used to manage the bytes produced by instructions.

const std = @import("std");
const alloc = @import("alloc.zig");
const encoding = @import("encoding.zig");
const emitter = @import("emitter.zig");
const Assembler = @This();

const Operand = encoding.Operand;
const Instruction = encoding.Instruction;
pub const Options = encoding.Options;

/// Owns executable memory containing machine code produced by an `Assembler`.
///
/// The memory is allocated directly through the operating system and is
/// independent of the allocator supplied to `Assembler`.
pub const Code = struct {
    len: usize,
    bytes: []u8,

    fn init(bytes: []const u8) !Code {
        const mem = try alloc.alloc(bytes.len);
        @memcpy(mem[0..bytes.len], bytes);
        try alloc.protect(mem);
        return .{
            .len = bytes.len,
            .bytes = mem,
        };
    }

    /// Returns a function pointer from the allocated bytes.
    pub fn function(self: *const Code, comptime funcptr: type) funcptr {
        return @ptrCast(self.bytes.ptr);
    }

    /// Frees the executable memory.
    pub fn deinit(self: *const Code) void {
        alloc.free(self.bytes);
    }

    /// Returns an immutable slice to the executable bytes.
    pub fn slice(self: *const Code) []const u8{
        return self.bytes[0..self.len];
    }
};
allocator: std.mem.Allocator,
bytes: std.ArrayList(u8),

/// Creates a new Assembler.
pub fn init(allocator: std.mem.Allocator) Assembler {
    return .{
        .bytes = .empty,
        .allocator = allocator,
    };
}

/// Emits the bytes for an instruction 
pub fn emit(self: *Assembler, instruction: Instruction, operands: []const Operand, options: Options) !void{
    //max size is 15 bytes
    var buffer: [15]u8 = undefined;

    const size = try emitter.encode(&buffer, instruction, operands, options);
    try self.bytes.appendSlice(self.allocator, buffer[0..size]);
}

/// Deinits an Assembler, does not destroy any `Code` taken from the assembler
pub fn deinit(self: *Assembler) void {
    self.bytes.deinit(self.allocator);
}

/// Copies the generated machine code to produce a `Code` instance
///
/// Clears the assembler's byte buffer
pub fn takeCode(self: *Assembler) !Code {
    const code: Code = try .init(self.bytes.items); 
    self.bytes.deinit(self.allocator);
    self.bytes = .empty;
    return code;
}


fn toReadableAsm(code: *const Code, dir: std.Io.Dir) ![]const u8 {
    const io = std.testing.io;
    const gpa = std.testing.allocator;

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

test {
    std.testing.refAllDecls(@This());
    std.testing.refAllDecls(alloc);
}

test "General Test" {
    var tmp_dir = std.testing.tmpDir(.{});
    defer tmp_dir.cleanup();

    var a: Assembler = .init(std.testing.allocator);
    defer a.deinit();
    
    try a.emit(.mov_rm_64_imm, &.{
        .{ .memory = Operand.Memory{
            .index =  .eax,
            .size = .word,
        }},
        .{ .immediate = 90 }
    }, .{});
    
    const code = try a.takeCode();
    defer code.deinit();

    const bytes = try toReadableAsm(&code, tmp_dir.dir);
    defer std.testing.allocator.free(bytes);
    
    std.debug.print("{s}\n", .{bytes});
}
