//! This module contains functions to emit bytes based on the operands and instruction meta data
const encoding = @import("encoding.zig");
const Register = @import("register.zig").Register;
const root = @import("root.zig");
const std = @import("std");

const Format = struct {
    /// x86_64 legacy prefixes.
    pub const LegacyPrefixes = struct {
        // prefix group 1
        pub const LOCK: u8 = 0xF0;
        pub const REPNE: u8 = 0xF2;
        pub const REP: u8 = 0xF3;

        // preifx group 3
        pub const OperandOverride: u8 = 0x66;

        // preifx group 4
        pub const AddressSizeOverride: u8 = 0x67;
    };

    pub const Rex = packed struct(u8) {
        b: u1 = 0,
        x: u1 = 0,
        r: u1 = 0,
        w: u1 = 0,
        _: u4 = 0b0100,
    };

    pub const Vex2 = packed struct(u8) {
        pp: u2 = 0,
        l: u1 = 0,
        vvvv: u4 = 0,
        r: u1 = 1,
        const prefix: u8 = 0xC5;
    };

    pub const Vex3 = packed struct(u16) {
        pp: u2 = 0,
        l: u1 = 0,
        vvvv: u4 = 0b1111,
        w: u1 = 0,
        mmmmm: u5 = 0,
        b: u1 = 1,
        x: u1 = 1,
        r: u1 = 1,

        const prefix: u8 = 0xC4;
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

        const prefix: u8 = 0x62;
    };

    pub const ModRM = packed struct(u8) {
        rm: u3 = 0,
        reg: u3 = 0,
        mod: u2 = 0,
    };

    pub const SIB = packed struct(u8) {
        base: u3 = 0,
        index: u3 = 0,
        scale: u2 = 0,
    };
};

const ModRMField = union(enum) {
    fixed: u3,
    operand: encoding.Operand,
};

const Displacement = enum { disp8, disp32, none };

const ModRMResults = struct {
    byte: Format.ModRM = .{},
    sib_required: bool = false,
    displacement: Displacement = .none,
};

/// Encodes a rex instruction
pub fn emitRex(w: u1, r_r: ?encoding.Operand, r_b: ?encoding.Operand, r_x: ?encoding.Operand) Format.Rex {
    var rex: Format.Rex = .{
        .w = w,
    };

    if (r_r) |r| {
        rex.r = @truncate(r.register.encoding >> 3);
    }

    if (r_b) |b| {
        if (b == .register) {
            rex.b = @truncate(b.register.encoding >> 3);
        } else if (b == .memory) {
            if (b.memory.base != null) {
                rex.b = @truncate(b.memory.base.?.encoding >> 3);
            }
        }
    }

    if (r_x) |x| {
        if (x == .memory) {
            if (x.memory.index != null) {
                rex.x = @truncate(x.memory.index.?.encoding >> 3);
            }
        }
    }

    return rex;
}

/// Encodes a modrm prefix
pub fn emitModRM(rm: ModRMField, reg: ModRMField) ModRMResults {
    var sib_required: bool = false;
    var displacement: Displacement = .none;
    var modrm: Format.ModRM = .{};

    switch (rm) {
        .fixed => |f| {
            modrm.mod = 0b11;
            modrm.rm = f;
        },
        .operand => |op| {
            if (op == .memory) {
                const mem = op.memory;
                const base_low: u3 = if (mem.base) |base|
                    @truncate(base.encoding)
                else
                    0;

                if (mem.rip) {
                    return .{
                        .sib_required = false,
                        .displacement = .disp32,
                        .byte = Format.ModRM{ .rm = 0b101, .reg = switch (reg) {
                            .fixed => |f| f,
                            .operand => |o| @truncate(o.register.encoding),
                        } },
                    };
                }
                if (mem.base == null or mem.index != null or base_low == 4) sib_required = true;
                if (mem.base == null) {
                    displacement = .disp32;
                } else if (base_low == 5 and mem.displacement == 0) {
                    modrm.mod = 0b01;
                    displacement = .disp8;
                } else if (mem.displacement != 0) {
                    if (std.math.cast(i8, mem.displacement)) |_| {
                        modrm.mod = 0b01;
                        displacement = .disp8;
                    } else {
                        modrm.mod = 0b10;
                        displacement = .disp32;
                    }
                }
                modrm.rm = if (sib_required) 0b100 else base_low;
            } else {
                modrm.mod = 0b11;
                modrm.rm = @truncate(op.register.encoding);
            }
        },
    }
    switch (reg) {
        .fixed => |f| modrm.reg = f,
        .operand => |op| modrm.reg = @truncate(op.register.encoding),
    }
    return .{
        .sib_required = sib_required,
        .displacement = displacement,
        .byte = modrm,
    };
}

const VexVariable = union(enum) {
    v0,
    v1,
    op: encoding.Operand,
};

/// Encodes a vex prefix.
pub fn emitVex(map: ?encoding.OpcodeMap, v_w: ?VexVariable, v_r: ?encoding.Operand, v_b: ?encoding.Operand, v_x: ?encoding.Operand, vvvv: ?encoding.Operand, v_l: ?VexVariable, v_pp: ?encoding.MandatoryPrefix) union(enum) { v2: Format.Vex2, v3: Format.Vex3 } {
    var vex: Format.Vex3 = .{};
    if (map) |m| {
        switch (m) {
            .map_0F => vex.mmmmm = 0b00001,
            .map_0F_38 => vex.mmmmm = 0b00010,
            .map_0F_3A => vex.mmmmm = 0b00011,
        }
    }

    if (v_w) |w| {
        switch (w) {
            .v0 => vex.w = 0,
            .v1 => vex.w = 1,
            .op => |o| {
                if (o.size() == .qword) vex.w = 1;
            },
        }
    }

    if (v_r) |r| {
        vex.r = ~@as(u1, @truncate(r.register.encoding >> 3));
    }

    if (v_b) |b| {
        if (b == .register) {
            vex.b = ~@as(u1, @truncate(b.register.encoding >> 3));
        } else if (b == .memory) {
            if (b.memory.base != null) {
                vex.b = ~@as(u1, @truncate(b.memory.base.?.encoding >> 3));
            }
        }
    }

    if (v_x) |x| {
        if (x == .memory) {
            if (x.memory.index != null) {
                vex.x = ~@as(u1, @truncate(x.memory.index.?.encoding >> 3));
            }
        }
    }

    if (vvvv) |v| {
        vex.vvvv = ~@as(u4, @truncate(v.register.encoding));
    }

    if (v_l) |l| {
        switch (l) {
            .v0 => vex.l = 0,
            .v1 => vex.l = 1,
            .op => |o| {
                if (o.size() == .yword) vex.l = 1;
            },
        }
    }

    if (v_pp) |pp| {
        switch (pp) {
            .p66 => vex.pp = 0b01,
            .pF2 => vex.pp = 0b11,
            .pF3 => vex.pp = 0b10,
        }
    }

    if (vex.mmmmm != 0 or vex.w != 0 or vex.b != 1 or vex.x != 1) {
        return .{ .v3 = vex };
    } else {
        return .{ .v2 = .{
            .vvvv = vex.vvvv,
            .pp = vex.pp,
            .l = vex.l,
            .r = vex.r,
        } };
    }
}

/// Takes in an instruction and its operands and shits out the bytes.
pub fn emit(buffer: []u8, instruction: encoding.EncodingForm, operands: []const encoding.Operand, options: encoding.Option) !usize {
    var pos: usize = 0;

    if (options.prefix) |prefix| {
        switch (prefix) {
            .lock =>{
                if(instruction.options.lock == .explicit){
                    buffer[pos] = Format.LegacyPrefixes.LOCK;
                    pos += 1;
                }
            },
            .rep => {
                buffer[pos] = Format.LegacyPrefixes.REP;
                pos += 1;
            },
            .repne => {
                buffer[pos] = Format.LegacyPrefixes.REPNE;
                pos += 1;
            }
        }
    }

    if(instruction.options.operand_on_16)|o16|{
        switch (o16) {
            .g => {
                buffer[pos] = Format.LegacyPrefixes.OperandOverride;
                pos += 1;
            },
            .op => |op|{
                if(operands[op].size() == .word){
                    buffer[pos] = Format.LegacyPrefixes.OperandOverride;
                    pos += 1;
                }
            }
        }
    }

    var force_rex: bool = false;
    var high: bool = false;
    var adr_ovr: bool = false;
    for (operands) |o| {
        if (o == .memory) {
            if (o.memory.segement) |seg| {
                buffer[pos] = @backingInt(seg);
                pos += 1;
            }
            if (o.memory.base) |b| {
                if (b.size == .dword and !adr_ovr) {
                    adr_ovr = true;
                    buffer[pos] = Format.LegacyPrefixes.AddressSizeOverride;
                    pos += 1;
                }
            } else if (o.memory.index) |i| {
                if (i.size == .dword and !adr_ovr) {
                    adr_ovr = true;
                    buffer[pos] = Format.LegacyPrefixes.AddressSizeOverride;
                    pos += 1;
                }
            }
        } else if (o == .register) {
            if (o.register.rex) {
                force_rex = true;
            }
            if (o.register.ishigh()) high = true;
        }
    }

    if (instruction.prefix.mprefix) |m| {
        buffer[pos] = @backingInt(m);
        pos += 1;
    }

    if (instruction.prefix.prefix) |prefix| {
        switch (prefix) {
            .rex => |prex| {
                const byte = emitRex(
                    if (prex.w) |w| switch (w){
                        .w1 => 1,
                        .op => |o| if(operands[o].size() == .qword) 1 else 0,
                    } else 0,
                    if (prex.r) |r| operands[r] else null,
                    if (prex.b) |b| operands[b] else null,
                    if (prex.x) |x| operands[x] else null,
                );
                if (@backingInt(byte) != 0x40 or force_rex) {
                    if (high) return error.HighAndRex;
                    buffer[pos] = @backingInt(byte);
                    pos += 1;
                }
            },
            .vex => |pvex| {
                //ugly ass function call
                const vex = emitVex(
                    pvex.map,
                    if (pvex.w) |w| switch (w) {
                        .w0 => VexVariable.v0,
                        .w1 => VexVariable.v1,
                        .op => |o| VexVariable{ .op = operands[o] },
                    } else null,
                    if (pvex.r) |o| operands[o] else null,
                    if (pvex.b) |o| operands[o] else null,
                    if (pvex.x) |o| operands[o] else null,
                    if (pvex.vvvv) |o| operands[o] else null,
                    if (pvex.l) |l| switch (l) {
                        .l0 => VexVariable.v0,
                        .l1 => VexVariable.v1,
                        .op => |o| VexVariable{ .op = operands[o] },
                    } else null,
                    pvex.pp,
                );
                switch (vex) {
                    .v2 => |v| {
                        buffer[pos] = Format.Vex2.prefix;
                        buffer[pos + 1] = @backingInt(v);
                        pos += 2;
                    },
                    .v3 => |v| {
                        const bytes = std.mem.toBytes(@backingInt(v));
                        buffer[pos] = Format.Vex3.prefix;
                        buffer[pos + 1] = bytes[0];
                        buffer[pos + 2] = bytes[1];
                        pos += 3;
                    },
                }
            },
        }
    }

    @memcpy(buffer[pos .. pos + instruction.opcode.len], instruction.opcode);
    pos += instruction.opcode.len;

    if (instruction.operandEncoding) |op| {
        switch (op) {
            .opemm => |o| buffer[pos - 1] += @as(u3, @truncate(operands[o].register.encoding)),
            .moffs => |m|{
                const disp = operands[m].memory.displacement;
                const s: u8 = @backingInt(  
                if(std.math.cast(i8, disp))|_| root.Size.byte
                    else if(std.math.cast(i16, disp))|_| root.Size.word
                        else if(std.math.cast(i32, disp))|_| root.Size.dword else root.Size.qword);
                switch (s) {
                    1 => buffer[pos] = @truncate(@as(u64, @bitCast(disp))),
                    2 => std.mem.writeInt(i16, @ptrCast(buffer[pos .. pos + 2].ptr), @intCast(disp), .little),
                    4 => std.mem.writeInt(i32, @ptrCast(buffer[pos .. pos + 4].ptr), @intCast(disp), .little),
                    8 => std.mem.writeInt(i64, @ptrCast(buffer[pos .. pos + 8].ptr), @intCast(disp), .little),
                    else => unreachable,
                }
            },
            .modrm => |m| {
                const modrm = emitModRM(switch (m.rm) {
                    .operand => |o| ModRMField{ .operand = operands[o] },
                    .fixed => |f| ModRMField{ .fixed = f },
                }, switch (m.reg) {
                    .operand => |o| ModRMField{ .operand = operands[o] },
                    .fixed => |f| ModRMField{ .fixed = f },
                });
                buffer[pos] = @backingInt(modrm.byte);
                pos += 1;
                if (modrm.sib_required) {
                    var sib: Format.SIB = .{};
                    const mem = operands[m.rm.operand].memory;
                    sib.scale = @backingInt(mem.scale);
                    sib.base = if (mem.base) |b| @as(u3, @truncate(b.encoding)) else 0b101;
                    sib.index = if (mem.index) |i| @as(u3, @truncate(i.encoding)) else 0b100;
                    buffer[pos] = @backingInt(sib);
                    pos += 1;
                }
                switch (modrm.displacement) {
                    .disp8 => {
                        buffer[pos] = @truncate(@as(u64, @bitCast(operands[m.rm.operand].memory.displacement)));
                        pos += 1;
                    },
                    .disp32 => {
                        std.mem.writeInt(i32, @ptrCast(buffer[pos .. pos + 4].ptr), @intCast(operands[m.rm.operand].memory.displacement), .little);
                        pos += 4;
                    },
                    else => {},
                }
            },
        }
    }
    for (operands) |o| {
        if (o == .immediate) {
            const s = @backingInt(o.immediate.size);
            const int = o.immediate.int;
            switch (s) {
                1 => buffer[pos] = @truncate(@as(u64, @bitCast(int))),
                2 => std.mem.writeInt(i16, @ptrCast(buffer[pos .. pos + 2].ptr), @intCast(int), .little),
                4 => std.mem.writeInt(i32, @ptrCast(buffer[pos .. pos + 4].ptr), @intCast(int), .little),
                8 => std.mem.writeInt(i64, @ptrCast(buffer[pos .. pos + 8].ptr), @intCast(int), .little),
                else => unreachable,
            }
            pos += s;
        }
    }
    return pos;
}
