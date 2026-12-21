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
    pub fn deinit(self: *const Code) void{
        alloc.free(self.bytes);
    }

    /// Returns a function pointer to the bytes.
    pub fn function(self: *const Code, comptime funcptr: type) funcptr{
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
pub fn init(allocator: std.mem.Allocator) Assembler{
    return .{
        .allocator = allocator,
        .bytes = .empty
    };
}

/// Deinits an assembler.
pub fn deinit(self: *Assembler) void{
    self.bytes.deinit(self.allocator);
}

// Internal function used to find the appropriate encoding for an instruction, based on the operands. 
fn findMatch(instruction: Instruction, operands: []const encoding.Operand) !encoding.EncodingForm{
    for(0..instruction.rules.len)|idx|{
        const instr  = instruction.encodings[idx];
        
        const operand = instruction.operands[idx];
        if(operand != operands.len) continue;

        const rule = instruction.rules[idx];
        if(rule.operand0)|o0|
            if(!o0.match(operands[0])) continue;
        if(rule.operand1)|o1| 
            if(!o1.match(operands[1])) continue;
        if(rule.operand2)|o2|
            if(!o2.match(operands[2])) continue;
        if(rule.operand3)|o3|
            if(!o3.match(operands[3])) continue;

        // FOUND IT! 
        return instr;
    }
    return error.FoundNoMatch;
}

/// Writes the bytes emitted by an instruction to the internal buffer.
pub fn emit(self: *Assembler, instruction: Instruction, operands: []const encoding.Operand) !void{
    if(operands.len > 4) return error.TooMuchOperands;
    var high: bool = false;
    var rex: bool = false;

    for(operands)|op|{
        try op.verify();
        switch (op) {
            .register => |r|{
                if(r.needsRex()) rex = true;
                if(r.ishigh()) high = true;
            },
            .memory => |m|{
                if(m.base)|b|{
                    if(b.needsRex()) rex = true;
                }
                if(m.index)|i|{
                    if(i.needsRex()) rex = true;
                }
            }, 
            else => {}
        }
    }
    if(high and rex) return error.HighAndRex;

    var buffer: [15]u8 = undefined;
    const match = try findMatch(instruction, operands);
    const pos = try emitter.emit(&buffer, match, operands);
    try self.bytes.appendSlice(self.allocator, buffer[0..pos]);
}

/// Converts the internal buffer into a `Code` instance allowing you to execute the bytes.
///
/// This also resets the `Assembler` instance.
pub fn take(self: *Assembler) !Code{
    const len = self.bytes.items.len;
    if(len == 0) return error.EmptyBuffer;

    const ptr = try alloc.alloc(len);
    @memcpy(ptr[0..len], self.bytes.items);

    const new = init(self.allocator);
    self.deinit();
    self.* = new;
    
    return .{
        .len = len,
        .bytes = ptr
    };
}
test{
    std.testing.refAllDecls(@This());
    std.testing.refAllDecls(emitter);
    std.testing.refAllDecls(alloc);
}
