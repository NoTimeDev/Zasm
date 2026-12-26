//! This module provides a somewhat high level representation for defining machine instructions.

const std = @import("std");
const root = @import("root.zig");
const Register = @import("register.zig").Register;

/// A tagged union representing the operands of an instruction.
pub const Operand = union(enum) {
    pub const Immediate = struct {
        /// The value of the immediate.
        int: i64,
        /// The size of the immediate
        /// byte-qword.
        size: root.Size,
        /// The signedness of a immediate
        signed: bool = true,
    };

    /// Represents a memory operand.
    pub const Memory = struct {
        /// Segement overrides
        segement: ?enum(u8) {
            cs = 0x2E,
            ss = 0x36,
            ds = 0x3E,
            es = 0x26,
            fs = 0x64,
            gs = 0x65,
        } = null,

        /// Scale applied to the index register.
        scale: enum(u2) {
            x1 = 0b00,
            x2 = 0b01,
            x4 = 0b10,
            x8 = 0b11,
        } = .x1,

        /// Index register
        index: ?Register = null,

        /// Base register.
        base: ?Register = null,

        /// Memory's displacement.
        displacement: i64 = 0,

        /// Size of the memory operand.
        size: root.Size,

        /// Whether the address uses RIP-relative addressing.
        rip: bool = false,

        pub inline fn ismoffs(self: *const Memory) bool {
            return !self.rip and self.index == null and self.base == null;
        }

        pub inline fn isbaseonly(self: *const Memory) bool {
            return self.base != null and self.scale == .x1 and self.index == null and self.displacement == 0;
        }
    };

    /// A memory operand.
    memory: Memory,

    /// An immediate operand.
    immediate: Immediate,

    /// A register operand.
    register: Register,

    /// Gets the size of an operand.
    pub fn size(self: *const Operand) root.Size {
        switch (self.*) {
            .immediate => |imm| return imm.size,
            .memory => |mem| return mem.size,
            .register => |reg| return reg.size,
        }
    }

    /// Validates an operand, ensuring they dont break any rules.
    pub fn verify(self: *const Operand) !void {
        switch (self.*) {
            .register => return, // Should be safe, unless the user broke the api contract. [TODO] add checks later.
            .memory => |mem| {
                if (mem.scale != .x1 and mem.index == null) return error.ScaleWithoutIndex;
                if (mem.rip) {
                    if (mem.base != null or mem.index != null) return error.RipWithIndexOrBase;
                    if (std.math.cast(i32, mem.displacement) == null) return error.RipDisplacementExceedsI32;
                }

                if (mem.index) |index| {
                    if (index.class != .gpr and index.class != .xmm and index.class != .ymm) return error.IndexMustBeGprXmmYmm;
                    if (index.size != .qword and index.size != .dword and index.size != .oword and index.size != .yword) return error.IndexIsNotQwordOrDwordOwordYword;
                    if (index.encoding == Register.rsp.encoding) return error.RspAsIndex;
                }
                if (mem.base) |base| {
                    if (base.class != .gpr) return error.BaseMustBeGpr;
                    if (base.size != .qword and base.size != .dword) return error.BaseIsNotQwordOrDword;
                }
            },
            .immediate => |imm| {
                if (imm.signed) {
                    if (@backingInt(imm.size) > 8) return error.ImmediateTooLarge;
                    if (imm.size == .byte and std.math.cast(i8, imm.int) == null) return error.ImmediateDoesNotFitInI8;
                    if (imm.size == .word and std.math.cast(i16, imm.int) == null) return error.ImmediateDoesNotFitInI16;
                    if (imm.size == .dword and std.math.cast(i32, imm.int) == null) return error.ImmediateDoesNotFitInI32;
                } else {
                    const i: u64 = @bitCast(imm.int);
                    if (@backingInt(imm.size) > 8) return error.ImmediateTooLarge;
                    if (imm.size == .byte and std.math.cast(u8, i) == null) return error.ImmediateDoesNotFitInU8;
                    if (imm.size == .word and std.math.cast(u16, i) == null) return error.ImmediateDoesNotFitInU16;
                    if (imm.size == .dword and std.math.cast(u32, i) == null) return error.ImmediateDoesNotFitInU32;
                }
            },
        }
    }
};

/// Enables or disables the emission of optional instructions bytes, such as prefixes.
pub const InternalOptions = struct {
    /// Emits the operand override prefix if operand size is 16 bits.
    operand_on_16: ?union(enum) {
        /// determined by size of operand at this index.
        op: u3,
        /// Always generated
        g,
    } = null,
    /// Allows a lock prefix.
    lock: ?enum { implicit, explicit } = null,
    /// Allows a rep prefix.
    rep: bool = false,
    /// Allows a repne prefix.
    repne: bool = false,
};

pub const OpcodeMap = enum {
    map_0F,
    map_0F_38,
    map_0F_3A,
};

pub const MandatoryPrefix = enum(u8) {
    p66 = 0x66,
    pF3 = 0xF3,
    pF2 = 0xF2,
};

/// A structure representing optional legacy and non-legacy prefixes.
pub const Prefix = struct {
    /// Optional sse prefix.
    mprefix: ?MandatoryPrefix = null,

    /// A tagged union of the avaible non-legacy prefixes.
    prefix: ?union(enum) {
        /// Meta info needed to generate a REX prefix.
        ///
        /// Null means the bit is unset.
        rex: struct {
            /// Used to determine the value of a REX.W bit.
            ///
            /// Null means it is unset.
            w: ?union(enum) {
                /// always 1.
                w1,
                /// determined by size of operand at this index.
                op: u3,
            } = null,

            /// Operand index used to determine the REX.R bit.
            r: ?u3 = null,

            /// Operand index used to determine the REX.X bit.
            x: ?u3 = null,

            /// Operand index used to determine the REX.B bit.
            b: ?u3 = null,
        },

        /// Meta info needed to generate a VEX Prefix.
        /// Whether is it uses 2 bytes or 3 bytes is determined by its operands and map.
        ///
        /// Null means the bit is unset.
        vex: struct {
            /// Operand index used to determine the register bits, null means it is unset.
            vvvv: ?u3 = null,

            /// Vector length. null means it is ignored/unset.
            l: ?union(enum) {
                /// always 1 or vector length is 256 bits.
                l1,
                /// always 0 or vector length is 128 bits.
                l0,
                /// determined by the size of the operand at this index.
                op: u3,
            } = null,

            /// Simd prefix, null means it is unset.
            pp: ?MandatoryPrefix = null,

            /// Vex opcode map
            map: ?OpcodeMap = null,

            /// VEX.W, null means it is ignored/unset.
            w: ?union(enum) {
                /// always 1.
                w1,
                /// always 0.
                w0,
                /// determined by size of operand at this index.
                op: u3,
            } = null,

            /// Operand index used to determine the VEX.R bit, null means the bit is unset,
            r: ?u3 = null,

            /// Operand index used to determine the VEX.X bit, null means the bit is unset,
            x: ?u3 = null,

            /// Operand index used to determine the VEX.B bit, null means the bit is unset,
            b: ?u3 = null,
        },
    } = null,
};

/// Meta info required to generate the ModRM byte.
pub const ModRM = struct {
    /// A tagged union used to decide if modrm field is fixed or dependant on an operand.
    pub const ModRMField = union(enum) {
        fixed: u3,
        operand: u3,
    };

    /// ModRMField used to determine the ModRM.rm bits.
    rm: ModRMField = .{ .fixed = 0 },

    /// ModRMField used to determine the ModRM.reg bits.
    reg: ModRMField = .{ .fixed = 0 },
};

/// A tagged union used to decide how operands are encoded.
pub const OperandEncoding = union(enum) {
    /// Use ModRM to encode operands, SIB will be emitted if needed.
    modrm: ModRM,

    /// Encode the register operand in the opcode.
    opemm: u3,

    /// Used for moffs.
    moffs: u3,
};

/// Encoding Options to enable or disable certain features.
pub const Option = struct {
    /// Optional prefix to be emitted before an instruction.
    prefix: ?enum {
        rep,
        repne,
        lock,
    } = null,
};

/// Describes the encoding structure of an instruction.
pub const EncodingForm = struct {
    /// An optional prefix to be emitted before an instruction.
    ///
    /// Note: Even if this field is REX, it will only be emitted if needed.
    prefix: Prefix = .{},

    /// The opcode to be emitted for the instruction.
    opcode: []const u8,

    /// The format by which the operands will be encoded in.
    operandEncoding: ?OperandEncoding = null,

    /// The index of the first immediate.
    imm1: ?u3 = null,

    /// The index of the second immediate.
    imm2: ?u3 = null,

    /// Emission options.
    options: InternalOptions = .{},
};
