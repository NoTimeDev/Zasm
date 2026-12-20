//! This module holds structs used to encode registers 

const Size = @import("root.zig").Size;

/// enum representing the different register type 
pub const RegisterClass = enum {
    gpr,
    sreg,
};


/// Encodes meta data about a register
///
/// Note: Use the provided register, creating your own instance and using it can cause undefined behaviour.
pub const Register = struct {
    size: Size,
    encoding: u5,
    class: RegisterClass,
    rex: bool = false,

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
};

