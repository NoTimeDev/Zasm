//! A struct used to manage the bytes produced by instructions.
const Assembler = @This();

/// Place holder for a rel8.
pub const REL8: encoding.Operand = .{ .immediate = .{.int = 0, .size = .byte} };
/// Place holder for a rel32.
pub const REL32: encoding.Operand = .{ .immediate = .{.int = 0, .size = .dword} };
/// Place holder for a absolute.
pub const ABS: encoding.Operand = .{ .immediate = .{.int = 0, .size = .qword} };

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
const LabelId = usize;
pub const PatchSize = enum {
    abs,
    rel8,
    rel32,
};

bytes: std.ArrayList(u8),
allocator: std.mem.Allocator,
idTable: std.ArrayList(?usize),
labelPos: std.ArrayList(struct{
    id: LabelId,
    pos: usize,
    size: PatchSize,
}),

/// Creates a new Assembler
pub fn init(allocator: std.mem.Allocator) Assembler {
    return .{ .allocator = allocator, .bytes = .empty, .idTable = .empty, .labelPos = .empty };
}

/// Deinits an assembler.
pub fn deinit(self: *Assembler) void {
    self.bytes.deinit(self.allocator);
    self.idTable.deinit(self.allocator);
    self.labelPos.deinit(self.allocator);
}

// Internal function used to find the appropriate encoding for an instruction, based on the operands.
fn findMatch(instruction: Instruction, operands: []const encoding.Operand) !encoding.EncodingForm {
    for (0..instruction.rules.len) |idx| {
        const instr = instruction.encodings[idx];

        const operand = instruction.operands[idx];
        if (operand != operands.len) continue;
        if (operand == 0) return instr;

        const rule = instruction.rules[idx];
        if (!rule.match(operands)) continue;

        // FOUND IT!
        return instr;
    }
    return error.FoundNoMatch;
}

/// Creates a new label, error will be thrown when patching if the label was not binded.
pub fn newLabel(self: *Assembler) !LabelId{
    const id = self.idTable.items.len;
    try self.idTable.append(self.allocator, null);
    return id;
}

/// Binds a label to the current position.
pub fn bind(self: *Assembler, id: LabelId) !void{
    if(id >= self.idTable.items.len) return error.OutOfRange;
    self.idTable.items[id] = self.bytes.items.len;
}

/// Patches the last 2, 4, or  8 bytes with the relative or absolute position of a label. 
pub fn patch(self: *Assembler, id: LabelId, size: PatchSize) !void{
    if(id >= self.idTable.items.len) return error.OutOfRange;
    try self.labelPos.append(self.allocator, .{
        .pos = self.bytes.items.len,
        .id = id,
        .size = size
    });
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

/// Peforms patches and Converts the internal buffer into a `Code` instance allowing you to execute the bytes.
///
/// This also resets the `Assembler` instance.
pub fn take(self: *Assembler) !Code {
    const len = self.bytes.items.len;
    if (len == 0) return error.EmptyBuffer;

    const ptr = try alloc.alloc(len);
    errdefer alloc.free(ptr);
    
    @memcpy(ptr[0..len], self.bytes.items);

    for (self.labelPos.items) |pos| {
        const idpos = self.idTable.items[pos.id] orelse return error.UnbindedLabelUsed;
        const disp = @as(i64, @intCast(idpos)) - @as(i64, @intCast(pos.pos));
        switch (pos.size) {
            .abs => {
                const addr: u64 = @intFromPtr(&ptr[idpos]);
                @memcpy(ptr[pos.pos - 8 .. pos.pos], std.mem.asBytes(&addr));
            },
            .rel8 => {
                const d = std.math.cast(i8, disp) orelse return error.JumpOutOfRange;
                ptr[pos.pos - 1] = @bitCast(d);
            },
            .rel32 => {
                const d = std.math.cast(i32, disp) orelse return error.JumpOutOfRange;
                @memcpy(ptr[pos.pos - 4 .. pos.pos], std.mem.asBytes(&d));
            },
        }

    }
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
const mem: encoding.Operand.Memory = .{ .size = .dword, .base = .r12 };

test "General" {
    var tmp_dir = std.testing.tmpDir(.{});
    defer tmp_dir.cleanup();

    var a: Assembler = .init(std.testing.allocator);
    defer a.deinit();

    const lab = try a.newLabel();

    try a.emit(.ret, &.{});
    try a.emit(.ret, &.{});
    try a.emit(.ret, &.{});
    try a.bind(lab);
    try a.emit(.ret, &.{});
    try a.emit(.ret, &.{});
    try a.emit(.ret, &.{});
    try a.emit(.cmp, &.{ .{.register = .rax}, .{.register = .rcx}});
    try a.emit(.jmp, &.{REL8} );
    try a.patch(lab, .rel8);
    try a.emit(.ret, &.{});

    const code = try a.take();
    defer code.deinit();

    const s = try toReadableAsm(std.testing.allocator, std.testing.io, &code, tmp_dir.dir);
    defer std.testing.allocator.free(s);

    std.debug.print("{s}\n", .{s});
}
