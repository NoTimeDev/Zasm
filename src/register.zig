//! This module holds structs used to encode registers
const Size = @import("root.zig").Size;

/// enum representing the different register type
pub const RegisterClass = enum {
    gpr,
    sreg,
    dreg,
    creg,
    x87,
    mmx,
    xmm,
    ymm,
};

/// Encodes meta data about a register
///
/// Note: Use the provided register, creating your own instance and using it can cause undefined behaviour.
pub const Register = struct {
    size: Size,
    encoding: u5,
    class: RegisterClass,
    rex: bool = false,

    pub fn needsRex(self: *const Register) bool {
        return self.rex == true or self.encoding >= 8;
    }

    pub fn ishigh(self: *const Register) bool {
        return self.size == .byte and !self.rex and self.encoding >= ah.encoding and self.encoding <= bh.encoding;
    }

    // gpr registers 
    pub const rax: Register = .{ .size = .qword, .encoding = 0, .class = .gpr };
    pub const eax: Register = .{ .size = .dword, .encoding = 0, .class = .gpr };
    pub const ax: Register = .{ .size = .word, .encoding = 0, .class = .gpr };
    pub const al: Register = .{ .size = .byte, .encoding = 0, .class = .gpr };
    pub const ah: Register = .{ .size = .byte, .encoding = 4, .class = .gpr };

    pub const rcx: Register = .{ .size = .qword, .encoding = 1, .class = .gpr };
    pub const ecx: Register = .{ .size = .dword, .encoding = 1, .class = .gpr };
    pub const cx: Register = .{ .size = .word, .encoding = 1, .class = .gpr };
    pub const cl: Register = .{ .size = .byte, .encoding = 1, .class = .gpr };
    pub const ch: Register = .{ .size = .byte, .encoding = 5, .class = .gpr };

    pub const rdx: Register = .{ .size = .qword, .encoding = 2, .class = .gpr };
    pub const edx: Register = .{ .size = .dword, .encoding = 2, .class = .gpr };
    pub const dx: Register = .{ .size = .word, .encoding = 2, .class = .gpr };
    pub const dl: Register = .{ .size = .byte, .encoding = 2, .class = .gpr };
    pub const dh: Register = .{ .size = .byte, .encoding = 6, .class = .gpr };

    pub const rbx: Register = .{ .size = .qword, .encoding = 3, .class = .gpr };
    pub const ebx: Register = .{ .size = .dword, .encoding = 3, .class = .gpr };
    pub const bx: Register = .{ .size = .word, .encoding = 3, .class = .gpr };
    pub const bl: Register = .{ .size = .byte, .encoding = 3, .class = .gpr };
    pub const bh: Register = .{ .size = .byte, .encoding = 7, .class = .gpr };

    pub const rsp: Register = .{ .size = .qword, .encoding = 4, .class = .gpr };
    pub const esp: Register = .{ .size = .dword, .encoding = 4, .class = .gpr };
    pub const sp: Register = .{ .size = .word, .encoding = 4, .class = .gpr };
    pub const spl: Register = .{ .size = .byte, .encoding = 4, .class = .gpr, .rex = true };

    pub const rbp: Register = .{ .size = .qword, .encoding = 5, .class = .gpr };
    pub const ebp: Register = .{ .size = .dword, .encoding = 5, .class = .gpr };
    pub const bp: Register = .{ .size = .word, .encoding = 5, .class = .gpr };
    pub const bpl: Register = .{ .size = .byte, .encoding = 5, .class = .gpr, .rex = true };

    pub const rsi: Register = .{ .size = .qword, .encoding = 6, .class = .gpr };
    pub const esi: Register = .{ .size = .dword, .encoding = 6, .class = .gpr };
    pub const si: Register = .{ .size = .word, .encoding = 6, .class = .gpr };
    pub const sil: Register = .{ .size = .byte, .encoding = 6, .class = .gpr, .rex = true };

    pub const rdi: Register = .{ .size = .qword, .encoding = 7, .class = .gpr };
    pub const edi: Register = .{ .size = .dword, .encoding = 7, .class = .gpr };
    pub const di: Register = .{ .size = .word, .encoding = 7, .class = .gpr };
    pub const dil: Register = .{ .size = .byte, .encoding = 7, .class = .gpr, .rex = true };

    pub const r8: Register = .{ .size = .qword, .encoding = 8, .class = .gpr };
    pub const r8d: Register = .{ .size = .dword, .encoding = 8, .class = .gpr };
    pub const r8w: Register = .{ .size = .word, .encoding = 8, .class = .gpr };
    pub const r8b: Register = .{ .size = .byte, .encoding = 8, .class = .gpr };

    pub const r9: Register = .{ .size = .qword, .encoding = 9, .class = .gpr };
    pub const r9d: Register = .{ .size = .dword, .encoding = 9, .class = .gpr };
    pub const r9w: Register = .{ .size = .word, .encoding = 9, .class = .gpr };
    pub const r9b: Register = .{ .size = .byte, .encoding = 9, .class = .gpr };

    pub const r10: Register = .{ .size = .qword, .encoding = 10, .class = .gpr };
    pub const r10d: Register = .{ .size = .dword, .encoding = 10, .class = .gpr };
    pub const r10w: Register = .{ .size = .word, .encoding = 10, .class = .gpr };
    pub const r10b: Register = .{ .size = .byte, .encoding = 10, .class = .gpr };

    pub const r11: Register = .{ .size = .qword, .encoding = 11, .class = .gpr };
    pub const r11d: Register = .{ .size = .dword, .encoding = 11, .class = .gpr };
    pub const r11w: Register = .{ .size = .word, .encoding = 11, .class = .gpr };
    pub const r11b: Register = .{ .size = .byte, .encoding = 11, .class = .gpr };

    pub const r12: Register = .{ .size = .qword, .encoding = 12, .class = .gpr };
    pub const r12d: Register = .{ .size = .dword, .encoding = 12, .class = .gpr };
    pub const r12w: Register = .{ .size = .word, .encoding = 12, .class = .gpr };
    pub const r12b: Register = .{ .size = .byte, .encoding = 12, .class = .gpr };

    pub const r13: Register = .{ .size = .qword, .encoding = 13, .class = .gpr };
    pub const r13d: Register = .{ .size = .dword, .encoding = 13, .class = .gpr };
    pub const r13w: Register = .{ .size = .word, .encoding = 13, .class = .gpr };
    pub const r13b: Register = .{ .size = .byte, .encoding = 13, .class = .gpr };

    pub const r14: Register = .{ .size = .qword, .encoding = 14, .class = .gpr };
    pub const r14d: Register = .{ .size = .dword, .encoding = 14, .class = .gpr };
    pub const r14w: Register = .{ .size = .word, .encoding = 14, .class = .gpr };
    pub const r14b: Register = .{ .size = .byte, .encoding = 14, .class = .gpr };

    pub const r15: Register = .{ .size = .qword, .encoding = 15, .class = .gpr };
    pub const r15d: Register = .{ .size = .dword, .encoding = 15, .class = .gpr };
    pub const r15w: Register = .{ .size = .word, .encoding = 15, .class = .gpr };
    pub const r15b: Register = .{ .size = .byte, .encoding = 15, .class = .gpr };

    // Segment registers
    pub const es: Register = .{ .size = .word, .encoding = 0, .class = .sreg };
    pub const cs: Register = .{ .size = .word, .encoding = 1, .class = .sreg };
    pub const ss: Register = .{ .size = .word, .encoding = 2, .class = .sreg };
    pub const ds: Register = .{ .size = .word, .encoding = 3, .class = .sreg };
    pub const fs: Register = .{ .size = .word, .encoding = 4, .class = .sreg };
    pub const gs: Register = .{ .size = .word, .encoding = 5, .class = .sreg };

    // Control registers
    pub const cr0: Register = .{ .size = .qword, .encoding = 0, .class = .creg };
    pub const cr2: Register = .{ .size = .qword, .encoding = 2, .class = .creg };
    pub const cr3: Register = .{ .size = .qword, .encoding = 3, .class = .creg };
    pub const cr4: Register = .{ .size = .qword, .encoding = 4, .class = .creg };
    pub const cr8: Register = .{ .size = .qword, .encoding = 8, .class = .creg };

    // Debug registers
    pub const dr0: Register = .{ .size = .qword, .encoding = 0, .class = .dreg };
    pub const dr1: Register = .{ .size = .qword, .encoding = 1, .class = .dreg };
    pub const dr2: Register = .{ .size = .qword, .encoding = 2, .class = .dreg };
    pub const dr3: Register = .{ .size = .qword, .encoding = 3, .class = .dreg };
    pub const dr4: Register = .{ .size = .qword, .encoding = 4, .class = .dreg };
    pub const dr5: Register = .{ .size = .qword, .encoding = 5, .class = .dreg };
    pub const dr6: Register = .{ .size = .qword, .encoding = 6, .class = .dreg };
    pub const dr7: Register = .{ .size = .qword, .encoding = 7, .class = .dreg };

    // x87 FPU stack registers
    pub const st0: Register = .{ .size = .tword, .encoding = 0, .class = .x87 };
    pub const st1: Register = .{ .size = .tword, .encoding = 1, .class = .x87 };
    pub const st2: Register = .{ .size = .tword, .encoding = 2, .class = .x87 };
    pub const st3: Register = .{ .size = .tword, .encoding = 3, .class = .x87 };
    pub const st4: Register = .{ .size = .tword, .encoding = 4, .class = .x87 };
    pub const st5: Register = .{ .size = .tword, .encoding = 5, .class = .x87 };
    pub const st6: Register = .{ .size = .tword, .encoding = 6, .class = .x87 };
    pub const st7: Register = .{ .size = .tword, .encoding = 7, .class = .x87 };

    // MMX registers
    pub const mm0: Register = .{ .size = .qword, .encoding = 0, .class = .mmx };
    pub const mm1: Register = .{ .size = .qword, .encoding = 1, .class = .mmx };
    pub const mm2: Register = .{ .size = .qword, .encoding = 2, .class = .mmx };
    pub const mm3: Register = .{ .size = .qword, .encoding = 3, .class = .mmx };
    pub const mm4: Register = .{ .size = .qword, .encoding = 4, .class = .mmx };
    pub const mm5: Register = .{ .size = .qword, .encoding = 5, .class = .mmx };
    pub const mm6: Register = .{ .size = .qword, .encoding = 6, .class = .mmx };
    pub const mm7: Register = .{ .size = .qword, .encoding = 7, .class = .mmx };

    // XMM registers
    pub const xmm0: Register = .{ .size = .oword, .encoding = 0, .class = .xmm };
    pub const xmm1: Register = .{ .size = .oword, .encoding = 1, .class = .xmm };
    pub const xmm2: Register = .{ .size = .oword, .encoding = 2, .class = .xmm };
    pub const xmm3: Register = .{ .size = .oword, .encoding = 3, .class = .xmm };
    pub const xmm4: Register = .{ .size = .oword, .encoding = 4, .class = .xmm };
    pub const xmm5: Register = .{ .size = .oword, .encoding = 5, .class = .xmm };
    pub const xmm6: Register = .{ .size = .oword, .encoding = 6, .class = .xmm };
    pub const xmm7: Register = .{ .size = .oword, .encoding = 7, .class = .xmm };
    pub const xmm8: Register = .{ .size = .oword, .encoding = 8, .class = .xmm };
    pub const xmm9: Register = .{ .size = .oword, .encoding = 9, .class = .xmm };
    pub const xmm10: Register = .{ .size = .oword, .encoding = 10, .class = .xmm };
    pub const xmm11: Register = .{ .size = .oword, .encoding = 11, .class = .xmm };
    pub const xmm12: Register = .{ .size = .oword, .encoding = 12, .class = .xmm };
    pub const xmm13: Register = .{ .size = .oword, .encoding = 13, .class = .xmm };
    pub const xmm14: Register = .{ .size = .oword, .encoding = 14, .class = .xmm };
    pub const xmm15: Register = .{ .size = .oword, .encoding = 15, .class = .xmm };

    // YMM registers
    pub const ymm0: Register = .{ .size = .yword, .encoding = 0, .class = .ymm };
    pub const ymm1: Register = .{ .size = .yword, .encoding = 1, .class = .ymm };
    pub const ymm2: Register = .{ .size = .yword, .encoding = 2, .class = .ymm };
    pub const ymm3: Register = .{ .size = .yword, .encoding = 3, .class = .ymm };
    pub const ymm4: Register = .{ .size = .yword, .encoding = 4, .class = .ymm };
    pub const ymm5: Register = .{ .size = .yword, .encoding = 5, .class = .ymm };
    pub const ymm6: Register = .{ .size = .yword, .encoding = 6, .class = .ymm };
    pub const ymm7: Register = .{ .size = .yword, .encoding = 7, .class = .ymm };
    pub const ymm8: Register = .{ .size = .yword, .encoding = 8, .class = .ymm };
    pub const ymm9: Register = .{ .size = .yword, .encoding = 9, .class = .ymm };
    pub const ymm10: Register = .{ .size = .yword, .encoding = 10, .class = .ymm };
    pub const ymm11: Register = .{ .size = .yword, .encoding = 11, .class = .ymm };
    pub const ymm12: Register = .{ .size = .yword, .encoding = 12, .class = .ymm };
    pub const ymm13: Register = .{ .size = .yword, .encoding = 13, .class = .ymm };
    pub const ymm14: Register = .{ .size = .yword, .encoding = 14, .class = .ymm };
    pub const ymm15: Register = .{ .size = .yword, .encoding = 15, .class = .ymm };
};
