//! This module provides a high level representation for defining machine instructions.

const std = @import("std");
const root = @import("root.zig");
const Register = @import("register.zig").Register;

/// A tagged union representing the operands of an instruction.
pub const Operand = union(enum){
    /// Represents a memory operand.
    pub const Memory = struct {
        /// Segement overrides 
        segement: ?enum(u8){
            cs = 0x2E,
            ss = 0x36,
            ds = 0x3E,
            es = 0x26,
            fs = 0x64,
            gs = 0x65,
        } = null,

        /// Scale applied to the index register.
        scale: enum(u2){
            x1 = 0b00,
            x2 = 0b01,
            x4 = 0b10,
            x8 = 0b11,
        } = .x1,

        /// Index register.
        index: ?Register = null,
        
        /// Base register.
        base: ?Register = null,
        
        /// Memory's displacement. 
        displacement: i64 = 0,

        /// Size of the memory operand. 
        size: root.Size,

        /// Whether the address uses RIP-relative addressing.
        rip: bool = false,
    };

    /// A memory operand.
    memory: Memory,

    /// An immediate operand.
    immediate: struct {
        /// The value of the immediate.
        int: i64,
        /// The size of the immediate
        /// byte-qword.
        size: root.Size,
    },

    /// A register operand.
    register: Register,


    /// Gets the size of an operand.
    pub fn size(self: *const Operand) root.Size{
        switch (self.*) {
            .immediate => |imm| return imm.size,
            .memory => |mem| return mem.size,
            .register => |reg| return reg.size,
        }
    }

    /// Validates an operand, ensuring they dont break any rules.
    pub fn verify(self: *const Operand) !void{
        switch (self.*) {
            .register => return, // Should be safe, unless the user broke the api contract. [TODO] add checks later.
            .memory => |mem|{
                if(mem.scale != .x1 and mem.index == null) return error.ScaleWithoutIndex;
                if(mem.rip){
                    if(mem.base != null or mem.index != null) return error.RipWithIndexOrBase;
                    if(std.math.cast(i32, mem.displacement) == null) return error.RipDisplacementExceedsI32;
                }

                if(mem.index)|index|{
                    if(index.class != .gpr) return error.IndexMustBeGpr;
                    if(index.size != .qword and index.size != .dword) return error.IndexIsNotQwordOrDword;
                    if(index.encoding == Register.rsp.encoding) return error.RspAsIndex;
                }
                if(mem.base)|base|{
                    if(base.class != .gpr) return error.BaseMustBeGpr;
                    if(base.size != .qword and base.size != .dword) return error.BaseIsNotQwordOrDword;
                }
            },
            .immediate => |imm|{
                if(@backingInt(imm.size) > 8) return error.ImmediateTooLarge;
                if(imm.size == .byte and std.math.cast(i8, imm.int) == null) return error.ImmediateDoesNotFitInI8;
                if(imm.size == .word and std.math.cast(i16, imm.int) == null) return error.ImmediateDoesNotFitInI16;
                if(imm.size == .dword and std.math.cast(i32, imm.int) == null) return error.ImmediateDoesNotFitInI32;
            },
        }
    }
};

/// Enables or disables the emission of optional instructions bytes, such as prefixes.
pub const InternalOptions = struct {
    /// Sets REX.W if operand size is 64 bits.
    rex_w: bool = false,
    /// Emits the operand override prefix if operand size is 16 bits.
    operand_on_16: bool = false,
};


/// A tagged union of the avaible non-legacy prefixes.
pub const Prefix = union(enum){
    /// Meta info needed to generate a REX prefix.
    ///
    /// Null means the bit is unset.
    rex: struct {
        /// Operand index used to determine the REX.R bit. 
        r: ?u3 = null,
    
        /// Operand index used to determine the REX.X bit. 
        x: ?u3 = null,
        
        /// Operand index used to determine the REX.B bit. 
        b: ?u3 = null,
    },
};

/// Meta info required to generate the ModRM byte.
pub const ModRM = struct {
    /// A tagged union used to decide if modrm field is fixed or dependant on an operand.
    pub const ModRMField = union(enum){
        fixed: u3,
        operand: u3,
    };
    
    /// ModRMField used to determine the ModRM.rm bits.
    rm: ?ModRMField = null,
    
    /// ModRMField used to determine the ModRM.reg bits.
    reg: ?ModRMField = null,
};

/// A tagged union used to decide how operands are encoded.
pub const OperandEncoding = union(enum){
    /// Use ModRM to encode operands, SIB will be emitted if needed.
    modrm: ModRM,
    
    /// Encode the register operand in the opcode. 
    opemm: u3,
    
    /// Dump immediate(can be used for moffs).
    opimm: u3,
};

/// Describes the encoding structure of an instruction.
pub const EncodingForm = struct {
    /// An optional prefix to be emitted before an instruction.
    ///
    /// Note: Even if this field is REX, it will only be emitted if needed.
    prefix: ?Prefix = null,

    /// The opcode to be emitted for the instruction.
    opcode: []const u8,

    /// The format by which the operands will be encoded in.
    operandEncoding: OperandEncoding,

    /// Emission options.
    options: InternalOptions = .{},

    /// Decides the size of the instruction.
    size: union(enum){
        fixed: root.Size,
        operand: u4,
    },
};
