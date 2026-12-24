//! This module provides meta data around encodings to group encodings into one instruction.
//!
//! NOTE: do not create your own instructions instance, use the ones provided.
const root = @import("root");
const encoding = @import("encoding.zig");
const stdlib = @import("std");
const Register = @import("register.zig").Register;

const Instruction = @This();

const Rule = union(enum) {
    const OperandRule = struct {
        imm8: bool = false,
        imm16: bool = false,
        imm32: bool = false,
        imm64: bool = false,

        imms8: bool = false,
        imms16: bool = false,
        imms32: bool = false,

        immu8: bool = false,
        immu16: bool = false,
        immu32: bool = false,

        moffs8: bool = false,
        moffs16: bool = false,
        moffs32: bool = false,
        moffs64: bool = false,

        gpr8: bool = false,
        gpr16: bool = false,
        gpr32: bool = false,
        gpr64: bool = false,

        mem: bool = false,
        mem8: bool = false,
        mem16: bool = false,
        mem32: bool = false,
        mem64: bool = false,
        mem80: bool = false,
        mem128: bool = false,
        mem256: bool = false,

        x87: bool = false,
        sreg: bool = false,
        mmx: bool = false,
        xmm: bool = false,
        ymm: bool = false,

        // special register matching
        axv: bool = false,
        al: bool = false,
        ax: bool = false,
        eax: bool = false,
        rax: bool = false,

        fs: bool = false,
        gs: bool = false,
        cl: bool = false, 
        one: bool = false,

        fn match(self: OperandRule, operand: encoding.Operand) bool {
            switch (operand) {
                .register => |r| {
                    return switch (r.class) {
                        .x87 => self.x87,
                        .sreg => blk: {
                            if (self.fs)
                                return r.encoding == Register.fs.encoding;
                            if (self.gs)
                                return r.encoding == Register.gs.encoding;

                            break :blk self.sreg;
                        },
                        .mmx => self.mmx,
                        .xmm => self.xmm,
                        .ymm => self.ymm,
                        .gpr => blk: {
                            if (self.axv)
                                return r.encoding == Register.rax.encoding;

                            if (self.al) return r.encoding == Register.al.encoding and r.size == .byte;
                            if (self.ax) return r.encoding == Register.ax.encoding and r.size == .word;
                            if (self.eax) return r.encoding == Register.eax.encoding and r.size == .dword;
                            if (self.rax) return r.encoding == Register.rax.encoding and r.size == .qword;

                            if(self.cl) return r.encoding == Register.cl.encoding and r.size == .byte;

                            break :blk if (r.size == .qword and self.gpr64 == true) true else if (r.size == .dword and self.gpr32 == true) true else if (r.size == .word and self.gpr16 == true) true else if (r.size == .byte and self.gpr8 == true) true else false;
                        },
                    };
                },
                .memory => |m| {
                    if (self.mem) return true;
                    if (m.ismoffs() and (self.moffs8 or self.moffs16 or self.moffs32 or self.moffs64)) {
                        if (self.moffs8) return !(stdlib.math.cast(i8, m.displacement) == null);
                        if (self.moffs16) return !(stdlib.math.cast(i16, m.displacement) == null);
                        if (self.moffs32) return !(stdlib.math.cast(i32, m.displacement) == null);
                        if (self.moffs64) return !(stdlib.math.cast(i64, m.displacement) == null);
                        unreachable;
                    }
                    return switch (m.size) {
                        .byte => self.mem8,
                        .word => self.mem16,
                        .dword => self.mem32,
                        .qword => self.mem64,
                        .tword => self.mem80,
                        .oword => self.mem128,
                        .yword => self.mem256,
                    };
                },
                .immediate => |imm| {
                    if(self.one and imm.int == 1) return true;
                    return switch (imm.size) {
                        .byte => if (self.imm8) true else if (self.imms8) imm.signed else self.immu8,
                        .word => if (self.imm16) true else if (self.imms16) imm.signed else self.immu16,
                        .dword => if (self.imm32) true else if (self.imms32) imm.signed else self.immu32,
                        .qword => self.imm64,
                        else => unreachable,
                    };
                },
            }
            return false;
        }
    };

    // The code in between these two points is generated by a script do not edit!
    //START_ENUM_EAT
    axv_immv,
    al_imm8,
    rm8_r8,
    rmv_rv,
    rmv_immv,
    r8_rm8,
    rv_rmv,
    rm8_imm8,
    rmv_imms8,
    ax_imm16,
    rm16_imm16,
    eax_imm32,
    rax_immu32,
    rax_imms32,
    rm32_imm32,
    r64_immu32,
    rm64_imms32,
    rv,
    rmv_imm8,
    rm64,
    imm32,
    rm8,
    rmv,
    imm16_imm8,
    rv_rmv_immv,
    rv_rmv_imms8,
    imm8,
    r32_mem,
    r64_mem,
    r16_mem,
    al_moffs8,
    ax_moffs16,
    eax_moffs32,
    rax_moffs64,
    moffs8_al,
    moffs16_ax,
    moffs32_eax,
    moffs64_rax,
    r8_imm8,
    rm16_sreg,
    r32_m16_sreg,
    r64_m16_sreg,
    sreg_rm16,
    sreg_r32_m16,
    sreg_r64_m16,
    r16_imm16,
    r32_imm32,
    r64_imm64,
    rv_rm8,
    ry_rm16,
    r16_rm16,
    r32_rm32,
    r64_rm32,
    r32_rm16,
    r64_rm16,
    r16,
    r64,
    rm16,
    fs,
    gs,
    imm16,
    imms32,
    rm8_cl,
    rmv_cl,
    rm8_one,
    rmv_one,
    immu16,
    rmv_rv_cl,
    rmv_rv_imm8,
    ax_r16,
    eax_r32,
    rax_r64,
    r16_ax,
    r32_eax,
    r64_rax,
    m64,
    m128,
    r32_rm8,
    r64_rm8,
    r64_rm64,
    mem,
    my_ry,
    mmx_rm32,
    rm32_mmx,
    rm32_xmm,
    xmm_rm32,
    mmx_mmxm64,
    mmx_rm64,
    mmxm64_mmx,
    rm64_mmx,
    rm64_xmm,
    xmm_rm64,
    xmm_xmm_m64,
    xmm_m64_xmm,
    xmm_xmm_m128,
    mmx_mmxm64_imm8,
    xmm_xmm_m128_imm8,
    r32_mmx_imm8,
    r32_xmm_imm8,
    r32_m16_xmm_imm8,
    mmx_r32_m16_imm8,
    xmm_r32_m16_imm8,
    r32_mmx,
    r32_xmm,
    mmx_imm8,
    xmm_imm8,
    mmx_mmxm32,
    xmm_xmm_m32,
    xmm_xmm_m32_imm8,
    xmm_rymy,
    ry_xmm_m32,
    xmm_m128_xmm,
    xmm_xmm,
    m64_xmm,
    xmm_m64,
    m128_xmm,
    xmm_m32,
    m32_xmm,
    xmm_xmm_m64_imm8,
    ry_xmm_m64,
    xmm_m128,
    rm32_xmm_imm8,
    r32_m8_xmm_imm8,
    rm64_xmm_imm8,
    xmm_r32_m8_imm8,
    xmm_rm32_imm8,
    xmm_rm64_imm8,
    xmm_xmm_m16,
    pub fn match(self: Rule, operands: []const encoding.Operand) bool{
        switch(self) {
            .axv_immv => {
                if(!(OperandRule{.ax = true, .eax = true, .rax = true}).match(operands[0])) return false;
                switch(operands[0].size()){
                    .byte => if(operands[1].size() != .byte) return false,
                    .word => if(operands[1].size() != .word) return false,
                    .qword, .dword => if(operands[1].size() != .dword) return false,
                    else => unreachable,
                }
                if(!(OperandRule{.imm16 = true, .imm32 = true, .imm64 = true}).match(operands[1])) return false;
            },
            .al_imm8 => {
                if(!(OperandRule{.al = true}).match(operands[0])) return false;
                if(!(OperandRule{.imm8 = true}).match(operands[1])) return false;
            },
            .rm8_r8 => {
                if(!(OperandRule{.gpr8 = true, .mem8 = true}).match(operands[0])) return false;
                if(!(OperandRule{.gpr8 = true}).match(operands[1])) return false;
            },
            .rmv_rv => {
                if(!(OperandRule{.mem16 = true, .mem32 = true, .mem64 = true, .gpr16 = true, .gpr32 = true, .gpr64 = true}).match(operands[0])) return false;
                if(operands[0].size() != operands[1].size()) return false;
                if(!(OperandRule{.gpr16 = true, .gpr32 = true, .gpr64 = true}).match(operands[1])) return false;
            },
            .rmv_immv => {
                if(!(OperandRule{.mem16 = true, .mem32 = true, .mem64 = true, .gpr16 = true, .gpr32 = true, .gpr64 = true}).match(operands[0])) return false;
                switch(operands[0].size()){
                    .byte => if(operands[1].size() != .byte) return false,
                    .word => if(operands[1].size() != .word) return false,
                    .qword, .dword => if(operands[1].size() != .dword) return false,
                    else => unreachable,
                }
                if(!(OperandRule{.imm16 = true, .imm32 = true, .imm64 = true}).match(operands[1])) return false;
            },
            .r8_rm8 => {
                if(!(OperandRule{.gpr8 = true}).match(operands[0])) return false;
                if(!(OperandRule{.gpr8 = true, .mem8 = true}).match(operands[1])) return false;
            },
            .rv_rmv => {
                if(!(OperandRule{.gpr16 = true, .gpr32 = true, .gpr64 = true}).match(operands[0])) return false;
                if(operands[0].size() != operands[1].size()) return false;
                if(!(OperandRule{.mem16 = true, .mem32 = true, .mem64 = true, .gpr16 = true, .gpr32 = true, .gpr64 = true}).match(operands[1])) return false;
            },
            .rm8_imm8 => {
                if(!(OperandRule{.gpr8 = true, .mem8 = true}).match(operands[0])) return false;
                if(!(OperandRule{.imm8 = true}).match(operands[1])) return false;
            },
            .rmv_imms8 => {
                if(!(OperandRule{.mem16 = true, .mem32 = true, .mem64 = true, .gpr16 = true, .gpr32 = true, .gpr64 = true}).match(operands[0])) return false;
                if(!(OperandRule{.imms8 = true}).match(operands[1])) return false;
            },
            .ax_imm16 => {
                if(!(OperandRule{.ax = true}).match(operands[0])) return false;
                if(!(OperandRule{.imm16 = true}).match(operands[1])) return false;
            },
            .rm16_imm16 => {
                if(!(OperandRule{.gpr16 = true, .mem16 = true}).match(operands[0])) return false;
                if(!(OperandRule{.imm16 = true}).match(operands[1])) return false;
            },
            .eax_imm32 => {
                if(!(OperandRule{.eax = true}).match(operands[0])) return false;
                if(!(OperandRule{.imm32 = true}).match(operands[1])) return false;
            },
            .rax_immu32 => {
                if(!(OperandRule{.rax = true}).match(operands[0])) return false;
                if(!(OperandRule{.immu32 = true}).match(operands[1])) return false;
            },
            .rax_imms32 => {
                if(!(OperandRule{.rax = true}).match(operands[0])) return false;
                if(!(OperandRule{.imms32 = true}).match(operands[1])) return false;
            },
            .rm32_imm32 => {
                if(!(OperandRule{.gpr32 = true, .mem32 = true}).match(operands[0])) return false;
                if(!(OperandRule{.imm32 = true}).match(operands[1])) return false;
            },
            .r64_immu32 => {
                if(!(OperandRule{.gpr64 = true}).match(operands[0])) return false;
                if(!(OperandRule{.immu32 = true}).match(operands[1])) return false;
            },
            .rm64_imms32 => {
                if(!(OperandRule{.gpr64 = true, .mem64 = true}).match(operands[0])) return false;
                if(!(OperandRule{.imms32 = true}).match(operands[1])) return false;
            },
            .rv => {
                if(!(OperandRule{.gpr16 = true, .gpr32 = true, .gpr64 = true}).match(operands[0])) return false;
            },
            .rmv_imm8 => {
                if(!(OperandRule{.mem16 = true, .mem32 = true, .mem64 = true, .gpr16 = true, .gpr32 = true, .gpr64 = true}).match(operands[0])) return false;
                if(!(OperandRule{.imm8 = true}).match(operands[1])) return false;
            },
            .rm64 => {
                if(!(OperandRule{.gpr64 = true, .mem64 = true}).match(operands[0])) return false;
            },
            .imm32 => {
                if(!(OperandRule{.imm32 = true}).match(operands[0])) return false;
            },
            .rm8 => {
                if(!(OperandRule{.gpr8 = true, .mem8 = true}).match(operands[0])) return false;
            },
            .rmv => {
                if(!(OperandRule{.mem16 = true, .mem32 = true, .mem64 = true, .gpr16 = true, .gpr32 = true, .gpr64 = true}).match(operands[0])) return false;
            },
            .imm16_imm8 => {
                if(!(OperandRule{.imm16 = true}).match(operands[0])) return false;
                if(!(OperandRule{.imm8 = true}).match(operands[1])) return false;
            },
            .rv_rmv_immv => {
                if(!(OperandRule{.gpr16 = true, .gpr32 = true, .gpr64 = true}).match(operands[0])) return false;
                if(operands[0].size() != operands[1].size()) return false;
                if(!(OperandRule{.mem16 = true, .mem32 = true, .mem64 = true, .gpr16 = true, .gpr32 = true, .gpr64 = true}).match(operands[1])) return false;
                switch(operands[1].size()){
                    .byte => if(operands[2].size() != .byte) return false,
                    .word => if(operands[2].size() != .word) return false,
                    .qword, .dword => if(operands[2].size() != .dword) return false,
                    else => unreachable,
                }
                if(!(OperandRule{.imm16 = true, .imm32 = true, .imm64 = true}).match(operands[2])) return false;
            },
            .rv_rmv_imms8 => {
                if(!(OperandRule{.gpr16 = true, .gpr32 = true, .gpr64 = true}).match(operands[0])) return false;
                if(operands[0].size() != operands[1].size()) return false;
                if(!(OperandRule{.mem16 = true, .mem32 = true, .mem64 = true, .gpr16 = true, .gpr32 = true, .gpr64 = true}).match(operands[1])) return false;
                if(!(OperandRule{.imms8 = true}).match(operands[2])) return false;
            },
            .imm8 => {
                if(!(OperandRule{.imm8 = true}).match(operands[0])) return false;
            },
            .r32_mem => {
                if(!(OperandRule{.gpr32 = true}).match(operands[0])) return false;
                if(!(OperandRule{.mem = true}).match(operands[1])) return false;
            },
            .r64_mem => {
                if(!(OperandRule{.gpr64 = true}).match(operands[0])) return false;
                if(!(OperandRule{.mem = true}).match(operands[1])) return false;
            },
            .r16_mem => {
                if(!(OperandRule{.gpr16 = true}).match(operands[0])) return false;
                if(!(OperandRule{.mem = true}).match(operands[1])) return false;
            },
            .al_moffs8 => {
                if(!(OperandRule{.al = true}).match(operands[0])) return false;
                if(!(OperandRule{.moffs8 = true}).match(operands[1])) return false;
            },
            .ax_moffs16 => {
                if(!(OperandRule{.ax = true}).match(operands[0])) return false;
                if(!(OperandRule{.moffs16 = true}).match(operands[1])) return false;
            },
            .eax_moffs32 => {
                if(!(OperandRule{.eax = true}).match(operands[0])) return false;
                if(!(OperandRule{.moffs32 = true}).match(operands[1])) return false;
            },
            .rax_moffs64 => {
                if(!(OperandRule{.rax = true}).match(operands[0])) return false;
                if(!(OperandRule{.moffs64 = true}).match(operands[1])) return false;
            },
            .moffs8_al => {
                if(!(OperandRule{.moffs8 = true}).match(operands[0])) return false;
                if(!(OperandRule{.al = true}).match(operands[1])) return false;
            },
            .moffs16_ax => {
                if(!(OperandRule{.moffs16 = true}).match(operands[0])) return false;
                if(!(OperandRule{.ax = true}).match(operands[1])) return false;
            },
            .moffs32_eax => {
                if(!(OperandRule{.moffs32 = true}).match(operands[0])) return false;
                if(!(OperandRule{.eax = true}).match(operands[1])) return false;
            },
            .moffs64_rax => {
                if(!(OperandRule{.moffs64 = true}).match(operands[0])) return false;
                if(!(OperandRule{.rax = true}).match(operands[1])) return false;
            },
            .r8_imm8 => {
                if(!(OperandRule{.gpr8 = true}).match(operands[0])) return false;
                if(!(OperandRule{.imm8 = true}).match(operands[1])) return false;
            },
            .rm16_sreg => {
                if(!(OperandRule{.gpr16 = true, .mem16 = true}).match(operands[0])) return false;
                if(!(OperandRule{.sreg = true}).match(operands[1])) return false;
            },
            .r32_m16_sreg => {
                if(!(OperandRule{.gpr32 = true, .mem16 = true}).match(operands[0])) return false;
                if(!(OperandRule{.sreg = true}).match(operands[1])) return false;
            },
            .r64_m16_sreg => {
                if(!(OperandRule{.gpr64 = true, .mem16 = true}).match(operands[0])) return false;
                if(!(OperandRule{.sreg = true}).match(operands[1])) return false;
            },
            .sreg_rm16 => {
                if(!(OperandRule{.sreg = true}).match(operands[0])) return false;
                if(!(OperandRule{.gpr16 = true, .mem16 = true}).match(operands[1])) return false;
            },
            .sreg_r32_m16 => {
                if(!(OperandRule{.sreg = true}).match(operands[0])) return false;
                if(!(OperandRule{.gpr32 = true, .mem16 = true}).match(operands[1])) return false;
            },
            .sreg_r64_m16 => {
                if(!(OperandRule{.sreg = true}).match(operands[0])) return false;
                if(!(OperandRule{.gpr64 = true, .mem16 = true}).match(operands[1])) return false;
            },
            .r16_imm16 => {
                if(!(OperandRule{.gpr16 = true}).match(operands[0])) return false;
                if(!(OperandRule{.imm16 = true}).match(operands[1])) return false;
            },
            .r32_imm32 => {
                if(!(OperandRule{.gpr32 = true}).match(operands[0])) return false;
                if(!(OperandRule{.imm32 = true}).match(operands[1])) return false;
            },
            .r64_imm64 => {
                if(!(OperandRule{.gpr64 = true}).match(operands[0])) return false;
                if(!(OperandRule{.imm64 = true}).match(operands[1])) return false;
            },
            .rv_rm8 => {
                if(!(OperandRule{.gpr16 = true, .gpr32 = true, .gpr64 = true}).match(operands[0])) return false;
                if(!(OperandRule{.gpr8 = true, .mem8 = true}).match(operands[1])) return false;
            },
            .ry_rm16 => {
                if(!(OperandRule{.gpr32 = true, .gpr64 = true}).match(operands[0])) return false;
                if(!(OperandRule{.gpr16 = true, .mem16 = true}).match(operands[1])) return false;
            },
            .r16_rm16 => {
                if(!(OperandRule{.gpr16 = true}).match(operands[0])) return false;
                if(!(OperandRule{.gpr16 = true, .mem16 = true}).match(operands[1])) return false;
            },
            .r32_rm32 => {
                if(!(OperandRule{.gpr32 = true}).match(operands[0])) return false;
                if(!(OperandRule{.gpr32 = true, .mem32 = true}).match(operands[1])) return false;
            },
            .r64_rm32 => {
                if(!(OperandRule{.gpr64 = true}).match(operands[0])) return false;
                if(!(OperandRule{.gpr32 = true, .mem32 = true}).match(operands[1])) return false;
            },
            .r32_rm16 => {
                if(!(OperandRule{.gpr32 = true}).match(operands[0])) return false;
                if(!(OperandRule{.gpr16 = true, .mem16 = true}).match(operands[1])) return false;
            },
            .r64_rm16 => {
                if(!(OperandRule{.gpr64 = true}).match(operands[0])) return false;
                if(!(OperandRule{.gpr16 = true, .mem16 = true}).match(operands[1])) return false;
            },
            .r16 => {
                if(!(OperandRule{.gpr16 = true}).match(operands[0])) return false;
            },
            .r64 => {
                if(!(OperandRule{.gpr64 = true}).match(operands[0])) return false;
            },
            .rm16 => {
                if(!(OperandRule{.gpr16 = true, .mem16 = true}).match(operands[0])) return false;
            },
            .fs => {
                if(!(OperandRule{.fs = true}).match(operands[0])) return false;
            },
            .gs => {
                if(!(OperandRule{.gs = true}).match(operands[0])) return false;
            },
            .imm16 => {
                if(!(OperandRule{.imm16 = true}).match(operands[0])) return false;
            },
            .imms32 => {
                if(!(OperandRule{.imms32 = true}).match(operands[0])) return false;
            },
            .rm8_cl => {
                if(!(OperandRule{.gpr8 = true, .mem8 = true}).match(operands[0])) return false;
                if(!(OperandRule{.cl = true}).match(operands[1])) return false;
            },
            .rmv_cl => {
                if(!(OperandRule{.mem16 = true, .mem32 = true, .mem64 = true, .gpr16 = true, .gpr32 = true, .gpr64 = true}).match(operands[0])) return false;
                if(!(OperandRule{.cl = true}).match(operands[1])) return false;
            },
            .rm8_one => {
                if(!(OperandRule{.gpr8 = true, .mem8 = true}).match(operands[0])) return false;
                if(!(OperandRule{.one = true}).match(operands[1])) return false;
            },
            .rmv_one => {
                if(!(OperandRule{.mem16 = true, .mem32 = true, .mem64 = true, .gpr16 = true, .gpr32 = true, .gpr64 = true}).match(operands[0])) return false;
                if(!(OperandRule{.one = true}).match(operands[1])) return false;
            },
            .immu16 => {
                if(!(OperandRule{.immu16 = true}).match(operands[0])) return false;
            },
            .rmv_rv_cl => {
                if(!(OperandRule{.mem16 = true, .mem32 = true, .mem64 = true, .gpr16 = true, .gpr32 = true, .gpr64 = true}).match(operands[0])) return false;
                if(operands[0].size() != operands[1].size()) return false;
                if(!(OperandRule{.gpr16 = true, .gpr32 = true, .gpr64 = true}).match(operands[1])) return false;
                if(!(OperandRule{.cl = true}).match(operands[2])) return false;
            },
            .rmv_rv_imm8 => {
                if(!(OperandRule{.mem16 = true, .mem32 = true, .mem64 = true, .gpr16 = true, .gpr32 = true, .gpr64 = true}).match(operands[0])) return false;
                if(operands[0].size() != operands[1].size()) return false;
                if(!(OperandRule{.gpr16 = true, .gpr32 = true, .gpr64 = true}).match(operands[1])) return false;
                if(!(OperandRule{.imm8 = true}).match(operands[2])) return false;
            },
            .ax_r16 => {
                if(!(OperandRule{.ax = true}).match(operands[0])) return false;
                if(!(OperandRule{.gpr16 = true}).match(operands[1])) return false;
            },
            .eax_r32 => {
                if(!(OperandRule{.eax = true}).match(operands[0])) return false;
                if(!(OperandRule{.gpr32 = true}).match(operands[1])) return false;
            },
            .rax_r64 => {
                if(!(OperandRule{.rax = true}).match(operands[0])) return false;
                if(!(OperandRule{.gpr64 = true}).match(operands[1])) return false;
            },
            .r16_ax => {
                if(!(OperandRule{.gpr16 = true}).match(operands[0])) return false;
                if(!(OperandRule{.ax = true}).match(operands[1])) return false;
            },
            .r32_eax => {
                if(!(OperandRule{.gpr32 = true}).match(operands[0])) return false;
                if(!(OperandRule{.eax = true}).match(operands[1])) return false;
            },
            .r64_rax => {
                if(!(OperandRule{.gpr64 = true}).match(operands[0])) return false;
                if(!(OperandRule{.rax = true}).match(operands[1])) return false;
            },
            .m64 => {
                if(!(OperandRule{.mem64 = true}).match(operands[0])) return false;
            },
            .m128 => {
                if(!(OperandRule{.mem128 = true}).match(operands[0])) return false;
            },
            .r32_rm8 => {
                if(!(OperandRule{.gpr32 = true}).match(operands[0])) return false;
                if(!(OperandRule{.gpr8 = true, .mem8 = true}).match(operands[1])) return false;
            },
            .r64_rm8 => {
                if(!(OperandRule{.gpr64 = true}).match(operands[0])) return false;
                if(!(OperandRule{.gpr8 = true, .mem8 = true}).match(operands[1])) return false;
            },
            .r64_rm64 => {
                if(!(OperandRule{.gpr64 = true}).match(operands[0])) return false;
                if(!(OperandRule{.gpr64 = true, .mem64 = true}).match(operands[1])) return false;
            },
            .mem => {
                if(!(OperandRule{.mem = true}).match(operands[0])) return false;
            },
            .my_ry => {
                if(!(OperandRule{.mem32 = true, .mem64 = true}).match(operands[0])) return false;
                if(operands[0].size() != operands[1].size()) return false;
                if(!(OperandRule{.gpr32 = true, .gpr64 = true}).match(operands[1])) return false;
            },
            .mmx_rm32 => {
                if(!(OperandRule{.mmx = true}).match(operands[0])) return false;
                if(!(OperandRule{.gpr32 = true, .mem32 = true}).match(operands[1])) return false;
            },
            .rm32_mmx => {
                if(!(OperandRule{.gpr32 = true, .mem32 = true}).match(operands[0])) return false;
                if(!(OperandRule{.mmx = true}).match(operands[1])) return false;
            },
            .rm32_xmm => {
                if(!(OperandRule{.gpr32 = true, .mem32 = true}).match(operands[0])) return false;
                if(!(OperandRule{.xmm = true}).match(operands[1])) return false;
            },
            .xmm_rm32 => {
                if(!(OperandRule{.xmm = true}).match(operands[0])) return false;
                if(!(OperandRule{.gpr32 = true, .mem32 = true}).match(operands[1])) return false;
            },
            .mmx_mmxm64 => {
                if(!(OperandRule{.mmx = true}).match(operands[0])) return false;
                if(!(OperandRule{.mmx = true, .mem64 = true}).match(operands[1])) return false;
            },
            .mmx_rm64 => {
                if(!(OperandRule{.mmx = true}).match(operands[0])) return false;
                if(!(OperandRule{.gpr64 = true, .mem64 = true}).match(operands[1])) return false;
            },
            .mmxm64_mmx => {
                if(!(OperandRule{.mmx = true, .mem64 = true}).match(operands[0])) return false;
                if(!(OperandRule{.mmx = true}).match(operands[1])) return false;
            },
            .rm64_mmx => {
                if(!(OperandRule{.gpr64 = true, .mem64 = true}).match(operands[0])) return false;
                if(!(OperandRule{.mmx = true}).match(operands[1])) return false;
            },
            .rm64_xmm => {
                if(!(OperandRule{.gpr64 = true, .mem64 = true}).match(operands[0])) return false;
                if(!(OperandRule{.xmm = true}).match(operands[1])) return false;
            },
            .xmm_rm64 => {
                if(!(OperandRule{.xmm = true}).match(operands[0])) return false;
                if(!(OperandRule{.gpr64 = true, .mem64 = true}).match(operands[1])) return false;
            },
            .xmm_xmm_m64 => {
                if(!(OperandRule{.xmm = true}).match(operands[0])) return false;
                if(!(OperandRule{.xmm = true, .mem64 = true}).match(operands[1])) return false;
            },
            .xmm_m64_xmm => {
                if(!(OperandRule{.xmm = true, .mem64 = true}).match(operands[0])) return false;
                if(!(OperandRule{.xmm = true}).match(operands[1])) return false;
            },
            .xmm_xmm_m128 => {
                if(!(OperandRule{.xmm = true}).match(operands[0])) return false;
                if(!(OperandRule{.xmm = true, .mem128 = true}).match(operands[1])) return false;
            },
            .mmx_mmxm64_imm8 => {
                if(!(OperandRule{.mmx = true}).match(operands[0])) return false;
                if(!(OperandRule{.mmx = true, .mem64 = true}).match(operands[1])) return false;
                if(!(OperandRule{.imm8 = true}).match(operands[2])) return false;
            },
            .xmm_xmm_m128_imm8 => {
                if(!(OperandRule{.xmm = true}).match(operands[0])) return false;
                if(!(OperandRule{.xmm = true, .mem128 = true}).match(operands[1])) return false;
                if(!(OperandRule{.imm8 = true}).match(operands[2])) return false;
            },
            .r32_mmx_imm8 => {
                if(!(OperandRule{.gpr32 = true}).match(operands[0])) return false;
                if(!(OperandRule{.mmx = true}).match(operands[1])) return false;
                if(!(OperandRule{.imm8 = true}).match(operands[2])) return false;
            },
            .r32_xmm_imm8 => {
                if(!(OperandRule{.gpr32 = true}).match(operands[0])) return false;
                if(!(OperandRule{.xmm = true}).match(operands[1])) return false;
                if(!(OperandRule{.imm8 = true}).match(operands[2])) return false;
            },
            .r32_m16_xmm_imm8 => {
                if(!(OperandRule{.gpr32 = true, .mem16 = true}).match(operands[0])) return false;
                if(!(OperandRule{.xmm = true}).match(operands[1])) return false;
                if(!(OperandRule{.imm8 = true}).match(operands[2])) return false;
            },
            .mmx_r32_m16_imm8 => {
                if(!(OperandRule{.mmx = true}).match(operands[0])) return false;
                if(!(OperandRule{.gpr32 = true, .mem16 = true}).match(operands[1])) return false;
                if(!(OperandRule{.imm8 = true}).match(operands[2])) return false;
            },
            .xmm_r32_m16_imm8 => {
                if(!(OperandRule{.xmm = true}).match(operands[0])) return false;
                if(!(OperandRule{.gpr32 = true, .mem16 = true}).match(operands[1])) return false;
                if(!(OperandRule{.imm8 = true}).match(operands[2])) return false;
            },
            .r32_mmx => {
                if(!(OperandRule{.gpr32 = true}).match(operands[0])) return false;
                if(!(OperandRule{.mmx = true}).match(operands[1])) return false;
            },
            .r32_xmm => {
                if(!(OperandRule{.gpr32 = true}).match(operands[0])) return false;
                if(!(OperandRule{.xmm = true}).match(operands[1])) return false;
            },
            .mmx_imm8 => {
                if(!(OperandRule{.mmx = true}).match(operands[0])) return false;
                if(!(OperandRule{.imm8 = true}).match(operands[1])) return false;
            },
            .xmm_imm8 => {
                if(!(OperandRule{.xmm = true}).match(operands[0])) return false;
                if(!(OperandRule{.imm8 = true}).match(operands[1])) return false;
            },
            .mmx_mmxm32 => {
                if(!(OperandRule{.mmx = true}).match(operands[0])) return false;
                if(!(OperandRule{.mmx = true, .mem32 = true}).match(operands[1])) return false;
            },
            .xmm_xmm_m32 => {
                if(!(OperandRule{.xmm = true}).match(operands[0])) return false;
                if(!(OperandRule{.xmm = true, .mem32 = true}).match(operands[1])) return false;
            },
            .xmm_xmm_m32_imm8 => {
                if(!(OperandRule{.xmm = true}).match(operands[0])) return false;
                if(!(OperandRule{.xmm = true, .mem32 = true}).match(operands[1])) return false;
                if(!(OperandRule{.imm8 = true}).match(operands[2])) return false;
            },
            .xmm_rymy => {
                if(!(OperandRule{.xmm = true}).match(operands[0])) return false;
                if(!(OperandRule{.gpr32 = true, .gpr64 = true, .mem32 = true, .mem64 = true}).match(operands[1])) return false;
            },
            .ry_xmm_m32 => {
                if(!(OperandRule{.gpr32 = true, .gpr64 = true}).match(operands[0])) return false;
                if(!(OperandRule{.xmm = true, .mem32 = true}).match(operands[1])) return false;
            },
            .xmm_m128_xmm => {
                if(!(OperandRule{.xmm = true, .mem128 = true}).match(operands[0])) return false;
                if(!(OperandRule{.xmm = true}).match(operands[1])) return false;
            },
            .xmm_xmm => {
                if(!(OperandRule{.xmm = true}).match(operands[0])) return false;
                if(!(OperandRule{.xmm = true}).match(operands[1])) return false;
            },
            .m64_xmm => {
                if(!(OperandRule{.mem64 = true}).match(operands[0])) return false;
                if(!(OperandRule{.xmm = true}).match(operands[1])) return false;
            },
            .xmm_m64 => {
                if(!(OperandRule{.xmm = true}).match(operands[0])) return false;
                if(!(OperandRule{.mem64 = true}).match(operands[1])) return false;
            },
            .m128_xmm => {
                if(!(OperandRule{.mem128 = true}).match(operands[0])) return false;
                if(!(OperandRule{.xmm = true}).match(operands[1])) return false;
            },
            .xmm_m32 => {
                if(!(OperandRule{.xmm = true}).match(operands[0])) return false;
                if(!(OperandRule{.mem32 = true}).match(operands[1])) return false;
            },
            .m32_xmm => {
                if(!(OperandRule{.mem32 = true}).match(operands[0])) return false;
                if(!(OperandRule{.xmm = true}).match(operands[1])) return false;
            },
            .xmm_xmm_m64_imm8 => {
                if(!(OperandRule{.xmm = true}).match(operands[0])) return false;
                if(!(OperandRule{.xmm = true, .mem64 = true}).match(operands[1])) return false;
                if(!(OperandRule{.imm8 = true}).match(operands[2])) return false;
            },
            .ry_xmm_m64 => {
                if(!(OperandRule{.gpr32 = true, .gpr64 = true}).match(operands[0])) return false;
                if(!(OperandRule{.xmm = true, .mem64 = true}).match(operands[1])) return false;
            },
            .xmm_m128 => {
                if(!(OperandRule{.xmm = true}).match(operands[0])) return false;
                if(!(OperandRule{.mem128 = true}).match(operands[1])) return false;
            },
            .rm32_xmm_imm8 => {
                if(!(OperandRule{.gpr32 = true, .mem32 = true}).match(operands[0])) return false;
                if(!(OperandRule{.xmm = true}).match(operands[1])) return false;
                if(!(OperandRule{.imm8 = true}).match(operands[2])) return false;
            },
            .r32_m8_xmm_imm8 => {
                if(!(OperandRule{.gpr32 = true, .mem8 = true}).match(operands[0])) return false;
                if(!(OperandRule{.xmm = true}).match(operands[1])) return false;
                if(!(OperandRule{.imm8 = true}).match(operands[2])) return false;
            },
            .rm64_xmm_imm8 => {
                if(!(OperandRule{.gpr64 = true, .mem64 = true}).match(operands[0])) return false;
                if(!(OperandRule{.xmm = true}).match(operands[1])) return false;
                if(!(OperandRule{.imm8 = true}).match(operands[2])) return false;
            },
            .xmm_r32_m8_imm8 => {
                if(!(OperandRule{.xmm = true}).match(operands[0])) return false;
                if(!(OperandRule{.gpr32 = true, .mem8 = true}).match(operands[1])) return false;
                if(!(OperandRule{.imm8 = true}).match(operands[2])) return false;
            },
            .xmm_rm32_imm8 => {
                if(!(OperandRule{.xmm = true}).match(operands[0])) return false;
                if(!(OperandRule{.gpr32 = true, .mem32 = true}).match(operands[1])) return false;
                if(!(OperandRule{.imm8 = true}).match(operands[2])) return false;
            },
            .xmm_rm64_imm8 => {
                if(!(OperandRule{.xmm = true}).match(operands[0])) return false;
                if(!(OperandRule{.gpr64 = true, .mem64 = true}).match(operands[1])) return false;
                if(!(OperandRule{.imm8 = true}).match(operands[2])) return false;
            },
            .xmm_xmm_m16 => {
                if(!(OperandRule{.xmm = true}).match(operands[0])) return false;
                if(!(OperandRule{.xmm = true, .mem16 = true}).match(operands[1])) return false;
            },
        }
        return true;
    }
    //END_ENUM_EAT
};

/// The number of operands required.
operands: []const u8,
/// The rules for matching an operand.
rules: []const ?Rule,
/// The encodings.
encodings: []const encoding.EncodingForm,

// The code in between these two points is generated by a script do not edit!
// zig fmt: off
//START_EAT
pub const adc: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
    },
    .rules = &.{
       .axv_immv,
       .al_imm8,
       .rm8_r8,
       .rmv_rv,
       .rmv_immv,
       .r8_rm8,
       .rv_rmv,
       .rm8_imm8,
       .rmv_imms8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0},}}
          },
          .opcode = &.{0x15},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x14},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x10},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x11},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x81},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x12},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x13},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x80},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}}},
          .options = .{
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x83},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
    },
};
pub const add: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
    },
    .rules = &.{
       .axv_immv,
       .al_imm8,
       .rm8_r8,
       .rmv_rv,
       .rmv_immv,
       .r8_rm8,
       .rv_rmv,
       .rm8_imm8,
       .rmv_imms8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0},}}
          },
          .opcode = &.{0x05},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x04},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x00},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x01},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x81},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x02},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x03},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x80},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}}},
          .options = .{
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x83},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
    },
};
pub const @"and": Instruction = .{
    .operands = &.{
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
    },
    .rules = &.{
       .al_imm8,
       .rm8_r8,
       .rmv_rv,
       .r8_rm8,
       .rv_rmv,
       .ax_imm16,
       .rm8_imm8,
       .rmv_imms8,
       .rm16_imm16,
       .eax_imm32,
       .rax_immu32,
       .rax_imms32,
       .rm32_imm32,
       .r64_immu32,
       .rm64_imms32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x24},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x20},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x21},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x22},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x23},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x25},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x80},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}}},
          .options = .{
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x83},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x81},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}}},
          .options = .{
             .operand_on_16 = .g,
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x25},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x25},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .w1,}}
          },
          .opcode = &.{0x25},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x81},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}}},
          .options = .{
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x81},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}}},
          .options = .{
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .w1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x81},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}}},
          .options = .{
             .lock = .explicit,
          }
       },
    },
};
pub const bsf: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .rv_rmv,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xBC},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const bsr: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .rv_rmv,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xBD},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const bswap: Instruction = .{
    .operands = &.{
       1,
    },
    .rules = &.{
       .rv,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0,}}
          },
          .opcode = &.{0x0F,0xC8},
          .operandEncoding = .{.opemm = 0},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const bt: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .rmv_rv,
       .rmv_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0xA3},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0xBA},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const btc: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .rmv_rv,
       .rmv_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0xBB},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0xBA},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
    },
};
pub const btr: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .rmv_rv,
       .rmv_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0xB3},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0xBA},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
    },
};
pub const bts: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .rmv_rv,
       .rmv_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0xAB},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0xBA},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
    },
};
pub const call: Instruction = .{
    .operands = &.{
       1,
       1,
    },
    .rules = &.{
       .rm64,
       .imm32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xFF},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}}},
          .options = .{
             .rep = true,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xE8},
          .options = .{
             .rep = true,
          }
       },
    },
};
pub const cbw: Instruction = .{
    .operands = &.{
       0,
    },
    .rules = &.{
       null,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x98},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const cdq: Instruction = .{
    .operands = &.{
       0,
    },
    .rules = &.{
       null,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x99},
       },
    },
};
pub const cdqe: Instruction = .{
    .operands = &.{
       0,
    },
    .rules = &.{
       null,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .w1,}}
          },
          .opcode = &.{0x98},
       },
    },
};
pub const clc: Instruction = .{
    .operands = &.{
       0,
    },
    .rules = &.{
       null,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xF8},
       },
    },
};
pub const cld: Instruction = .{
    .operands = &.{
       0,
    },
    .rules = &.{
       null,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xFC},
       },
    },
};
pub const cmc: Instruction = .{
    .operands = &.{
       0,
    },
    .rules = &.{
       null,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xF5},
       },
    },
};
pub const cmp: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
    },
    .rules = &.{
       .axv_immv,
       .rm8_r8,
       .rmv_rv,
       .r8_rm8,
       .rv_rmv,
       .al_imm8,
       .rmv_immv,
       .rm8_imm8,
       .rmv_imms8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0},}}
          },
          .opcode = &.{0x3D},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x38},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x39},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x3A},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x3B},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x3C},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x81},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x80},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x83},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const cwde: Instruction = .{
    .operands = &.{
       0,
    },
    .rules = &.{
       null,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x98},
       },
    },
};
pub const cqo: Instruction = .{
    .operands = &.{
       0,
    },
    .rules = &.{
       null,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .w1,}}
          },
          .opcode = &.{0x99},
       },
    },
};
pub const cwd: Instruction = .{
    .operands = &.{
       0,
    },
    .rules = &.{
       null,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x99},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const dec: Instruction = .{
    .operands = &.{
       1,
       1,
    },
    .rules = &.{
       .rm8,
       .rmv,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xFE},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}}},
          .options = .{
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0xFF},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
    },
};
pub const div: Instruction = .{
    .operands = &.{
       1,
       1,
    },
    .rules = &.{
       .rm8,
       .rmv,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xF6},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0xF7},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const enter: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .imm16_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xC8},
       },
    },
};
pub const idiv: Instruction = .{
    .operands = &.{
       1,
       1,
    },
    .rules = &.{
       .rm8,
       .rmv,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xF6},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0xF7},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const imul: Instruction = .{
    .operands = &.{
       1,
       1,
       3,
       2,
       3,
    },
    .rules = &.{
       .rm8,
       .rmv,
       .rv_rmv_immv,
       .rv_rmv,
       .rv_rmv_imms8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xF6},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0xF7},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x69},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xAF},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x6B},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const inc: Instruction = .{
    .operands = &.{
       1,
       1,
    },
    .rules = &.{
       .rm8,
       .rmv,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xFE},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}}},
          .options = .{
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0xFF},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
    },
};
pub const jb: Instruction = .{
    .operands = &.{
       1,
       1,
    },
    .rules = &.{
       .imm8,
       .imm32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x72},
          .options = .{
             .rep = true,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x0F,0x82},
          .options = .{
             .rep = true,
          }
       },
    },
};
pub const jbe: Instruction = .{
    .operands = &.{
       1,
       1,
    },
    .rules = &.{
       .imm8,
       .imm32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x76},
          .options = .{
             .rep = true,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x0F,0x86},
          .options = .{
             .rep = true,
          }
       },
    },
};
pub const jl: Instruction = .{
    .operands = &.{
       1,
       1,
    },
    .rules = &.{
       .imm8,
       .imm32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x7C},
          .options = .{
             .rep = true,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x0F,0x8C},
          .options = .{
             .rep = true,
          }
       },
    },
};
pub const jle: Instruction = .{
    .operands = &.{
       1,
       1,
    },
    .rules = &.{
       .imm8,
       .imm32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x7E},
          .options = .{
             .rep = true,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x0F,0x8E},
          .options = .{
             .rep = true,
          }
       },
    },
};
pub const jno: Instruction = .{
    .operands = &.{
       1,
       1,
    },
    .rules = &.{
       .imm8,
       .imm32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x71},
          .options = .{
             .rep = true,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x0F,0x81},
          .options = .{
             .rep = true,
          }
       },
    },
};
pub const jnp: Instruction = .{
    .operands = &.{
       1,
       1,
    },
    .rules = &.{
       .imm8,
       .imm32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x7B},
          .options = .{
             .rep = true,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x0F,0x8B},
          .options = .{
             .rep = true,
          }
       },
    },
};
pub const jns: Instruction = .{
    .operands = &.{
       1,
       1,
    },
    .rules = &.{
       .imm8,
       .imm32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x79},
          .options = .{
             .rep = true,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x0F,0x89},
          .options = .{
             .rep = true,
          }
       },
    },
};
pub const jnz: Instruction = .{
    .operands = &.{
       1,
       1,
    },
    .rules = &.{
       .imm8,
       .imm32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x75},
          .options = .{
             .rep = true,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x0F,0x85},
          .options = .{
             .rep = true,
          }
       },
    },
};
pub const jo: Instruction = .{
    .operands = &.{
       1,
       1,
    },
    .rules = &.{
       .imm8,
       .imm32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x70},
          .options = .{
             .rep = true,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x0F,0x80},
          .options = .{
             .rep = true,
          }
       },
    },
};
pub const jp: Instruction = .{
    .operands = &.{
       1,
       1,
    },
    .rules = &.{
       .imm8,
       .imm32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x7A},
          .options = .{
             .rep = true,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x0F,0x8A},
          .options = .{
             .rep = true,
          }
       },
    },
};
pub const js: Instruction = .{
    .operands = &.{
       1,
       1,
    },
    .rules = &.{
       .imm8,
       .imm32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x78},
          .options = .{
             .rep = true,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x0F,0x88},
          .options = .{
             .rep = true,
          }
       },
    },
};
pub const jz: Instruction = .{
    .operands = &.{
       1,
       1,
    },
    .rules = &.{
       .imm8,
       .imm32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x74},
          .options = .{
             .rep = true,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x0F,0x84},
          .options = .{
             .rep = true,
          }
       },
    },
};
pub const jecxz: Instruction = .{
    .operands = &.{
       1,
       1,
    },
    .rules = &.{
       .imm8,
       .imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xE3},
          .options = .{
             .rep = true,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x67,0xE3},
          .options = .{
             .rep = true,
          }
       },
    },
};
pub const jmp: Instruction = .{
    .operands = &.{
       1,
       1,
       1,
    },
    .rules = &.{
       .imm8,
       .rm64,
       .imm32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xEB},
          .options = .{
             .rep = true,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xFF},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}}},
          .options = .{
             .rep = true,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xE9},
          .options = .{
             .rep = true,
          }
       },
    },
};
pub const lea: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
    },
    .rules = &.{
       .r32_mem,
       .r64_mem,
       .r16_mem,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x8D},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .w1, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x8D},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x67,0x8D},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const leave: Instruction = .{
    .operands = &.{
       0,
    },
    .rules = &.{
       null,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xC9},
       },
    },
};
pub const loop: Instruction = .{
    .operands = &.{
       1,
       1,
    },
    .rules = &.{
       .imm8,
       .imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xE2},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x67,0xE2},
       },
    },
};
pub const loope: Instruction = .{
    .operands = &.{
       1,
       1,
    },
    .rules = &.{
       .imm8,
       .imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xE1},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x67,0xE1},
       },
    },
};
pub const loopne: Instruction = .{
    .operands = &.{
       1,
       1,
    },
    .rules = &.{
       .imm8,
       .imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xE0},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x67,0xE0},
       },
    },
};
pub const mov: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
    },
    .rules = &.{
       .al_moffs8,
       .ax_moffs16,
       .eax_moffs32,
       .rax_moffs64,
       .moffs8_al,
       .moffs16_ax,
       .moffs32_eax,
       .moffs64_rax,
       .rm8_r8,
       .rmv_rv,
       .rmv_immv,
       .r8_rm8,
       .rv_rmv,
       .r8_imm8,
       .rm16_sreg,
       .r32_m16_sreg,
       .r64_m16_sreg,
       .sreg_rm16,
       .sreg_r32_m16,
       .sreg_r64_m16,
       .rm8_imm8,
       .r16_imm16,
       .r32_imm32,
       .r64_imm64,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xA0},
          .operandEncoding = .{.moffs = 1},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xA1},
          .operandEncoding = .{.moffs = 1},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xA1},
          .operandEncoding = .{.moffs = 1},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .w1,}}
          },
          .opcode = &.{0xA1},
          .operandEncoding = .{.moffs = 1},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xA2},
          .operandEncoding = .{.moffs = 0},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xA3},
          .operandEncoding = .{.moffs = 0},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xA3},
          .operandEncoding = .{.moffs = 0},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .w1,}}
          },
          .opcode = &.{0xA3},
          .operandEncoding = .{.moffs = 0},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x88},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x89},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0xC7},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x8A},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x8B},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0,}}
          },
          .opcode = &.{0xB0},
          .operandEncoding = .{.opemm = 0},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x8C},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x8C},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x8C},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x8E},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 1}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x8E},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 1},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 1}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x8E},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 1},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xC6},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0,}}
          },
          .opcode = &.{0xB8},
          .operandEncoding = .{.opemm = 0},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0,}}
          },
          .opcode = &.{0xB8},
          .operandEncoding = .{.opemm = 0},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .w1, .b = 0,}}
          },
          .opcode = &.{0xB8},
          .operandEncoding = .{.opemm = 0},
       },
    },
};
pub const movabs: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
    },
    .rules = &.{
       .al_moffs8,
       .ax_moffs16,
       .eax_moffs32,
       .rax_moffs64,
       .moffs8_al,
       .moffs16_ax,
       .moffs32_eax,
       .moffs64_rax,
       .r64_imm64,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xA0},
          .operandEncoding = .{.moffs = 1},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xA1},
          .operandEncoding = .{.moffs = 1},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xA1},
          .operandEncoding = .{.moffs = 1},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .w1,}}
          },
          .opcode = &.{0xA1},
          .operandEncoding = .{.moffs = 1},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xA2},
          .operandEncoding = .{.moffs = 0},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xA3},
          .operandEncoding = .{.moffs = 0},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xA3},
          .operandEncoding = .{.moffs = 0},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .w1,}}
          },
          .opcode = &.{0xA3},
          .operandEncoding = .{.moffs = 0},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .w1, .b = 0,}}
          },
          .opcode = &.{0xB8},
          .operandEncoding = .{.opemm = 0},
       },
    },
};
pub const movsx: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .rv_rm8,
       .ry_rm16,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xBE},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xBF},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const movsxd: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
    },
    .rules = &.{
       .r16_rm16,
       .r32_rm32,
       .r64_rm32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x63},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x63},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .w1, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x63},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const movzx: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
    },
    .rules = &.{
       .rv_rm8,
       .r32_rm16,
       .r64_rm16,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xB6},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xB7},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .w1, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xB7},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const mul: Instruction = .{
    .operands = &.{
       1,
       1,
    },
    .rules = &.{
       .rm8,
       .rmv,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xF6},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0xF7},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const neg: Instruction = .{
    .operands = &.{
       1,
       1,
    },
    .rules = &.{
       .rm8,
       .rmv,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xF6},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}}},
          .options = .{
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0xF7},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
    },
};
pub const nop: Instruction = .{
    .operands = &.{
       0,
       1,
       2,
    },
    .rules = &.{
       null,
       .rmv,
       .rmv_rv,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x90},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x1F},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x1F},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const not: Instruction = .{
    .operands = &.{
       1,
       1,
    },
    .rules = &.{
       .rm8,
       .rmv,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xF6},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}}},
          .options = .{
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0xF7},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
    },
};
pub const @"or": Instruction = .{
    .operands = &.{
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
    },
    .rules = &.{
       .axv_immv,
       .al_imm8,
       .rm8_r8,
       .rmv_rv,
       .rmv_immv,
       .r8_rm8,
       .rv_rmv,
       .rm8_imm8,
       .rmv_imms8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0},}}
          },
          .opcode = &.{0x0D},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x0C},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x08},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x09},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x81},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0A},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0B},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x80},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}}},
          .options = .{
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x83},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
    },
};
pub const pop: Instruction = .{
    .operands = &.{
       1,
       1,
       1,
       1,
       1,
       1,
    },
    .rules = &.{
       .r16,
       .r64,
       .rm16,
       .rm64,
       .fs,
       .gs,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0,}}
          },
          .opcode = &.{0x58},
          .operandEncoding = .{.opemm = 0},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0,}}
          },
          .opcode = &.{0x58},
          .operandEncoding = .{.opemm = 0},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x8F},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x8F},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x0F,0xA1},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x0F,0xA9},
       },
    },
};
pub const popfq: Instruction = .{
    .operands = &.{
       0,
    },
    .rules = &.{
       null,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x9D},
       },
    },
};
pub const push: Instruction = .{
    .operands = &.{
       1,
       1,
       1,
       1,
       1,
       1,
       1,
       1,
       1,
    },
    .rules = &.{
       .r16,
       .r64,
       .rm16,
       .rm64,
       .fs,
       .gs,
       .imm8,
       .imm16,
       .imms32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0,}}
          },
          .opcode = &.{0x50},
          .operandEncoding = .{.opemm = 0},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0,}}
          },
          .opcode = &.{0x50},
          .operandEncoding = .{.opemm = 0},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xFF},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xFF},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x0F,0xA0},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x0F,0xA8},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x6A},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x68},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x68},
       },
    },
};
pub const pushfq: Instruction = .{
    .operands = &.{
       0,
    },
    .rules = &.{
       null,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x9C},
       },
    },
};
pub const rcl: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
       2,
       2,
       2,
    },
    .rules = &.{
       .rm8_cl,
       .rmv_cl,
       .rm8_one,
       .rmv_one,
       .rm8_imm8,
       .rmv_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xD2},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0xD3},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xD0},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0xD1},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xC0},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0xC1},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const rcr: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
       2,
       2,
       2,
    },
    .rules = &.{
       .rm8_cl,
       .rmv_cl,
       .rm8_one,
       .rmv_one,
       .rm8_imm8,
       .rmv_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xD2},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0xD3},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xD0},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0xD1},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xC0},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0xC1},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const ret: Instruction = .{
    .operands = &.{
       0,
       1,
    },
    .rules = &.{
       null,
       .immu16,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xC3},
          .options = .{
             .rep = true,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xC2},
          .options = .{
             .rep = true,
          }
       },
    },
};
pub const rol: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
       2,
       2,
       2,
    },
    .rules = &.{
       .rm8_cl,
       .rmv_cl,
       .rm8_one,
       .rmv_one,
       .rm8_imm8,
       .rmv_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xD2},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0xD3},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xD0},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0xD1},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xC0},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0xC1},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const ror: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
       2,
       2,
       2,
    },
    .rules = &.{
       .rm8_cl,
       .rmv_cl,
       .rm8_one,
       .rmv_one,
       .rm8_imm8,
       .rmv_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xD2},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0xD3},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xD0},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0xD1},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xC0},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0xC1},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const sar: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
       2,
       2,
       2,
    },
    .rules = &.{
       .rm8_cl,
       .rmv_cl,
       .rm8_one,
       .rmv_one,
       .rm8_imm8,
       .rmv_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xD2},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0xD3},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xD0},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0xD1},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xC0},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0xC1},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const sbb: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
    },
    .rules = &.{
       .axv_immv,
       .al_imm8,
       .rm8_r8,
       .rmv_rv,
       .rmv_immv,
       .r8_rm8,
       .rv_rmv,
       .rm8_imm8,
       .rmv_imms8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0},}}
          },
          .opcode = &.{0x1D},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x1C},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x18},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x19},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x81},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x1A},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x1B},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x80},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}}},
          .options = .{
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x83},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
    },
};
pub const setb: Instruction = .{
    .operands = &.{
       1,
    },
    .rules = &.{
       .rm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x92},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}}},
       },
    },
};
pub const setbe: Instruction = .{
    .operands = &.{
       1,
    },
    .rules = &.{
       .rm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x96},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}}},
       },
    },
};
pub const setl: Instruction = .{
    .operands = &.{
       1,
    },
    .rules = &.{
       .rm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x9C},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}}},
       },
    },
};
pub const setle: Instruction = .{
    .operands = &.{
       1,
    },
    .rules = &.{
       .rm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x9E},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}}},
       },
    },
};
pub const setno: Instruction = .{
    .operands = &.{
       1,
    },
    .rules = &.{
       .rm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x91},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}}},
       },
    },
};
pub const setnp: Instruction = .{
    .operands = &.{
       1,
    },
    .rules = &.{
       .rm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x9B},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}}},
       },
    },
};
pub const setns: Instruction = .{
    .operands = &.{
       1,
    },
    .rules = &.{
       .rm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x99},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}}},
       },
    },
};
pub const setnz: Instruction = .{
    .operands = &.{
       1,
    },
    .rules = &.{
       .rm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x95},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}}},
       },
    },
};
pub const seto: Instruction = .{
    .operands = &.{
       1,
    },
    .rules = &.{
       .rm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x90},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}}},
       },
    },
};
pub const setp: Instruction = .{
    .operands = &.{
       1,
    },
    .rules = &.{
       .rm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x9A},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}}},
       },
    },
};
pub const sets: Instruction = .{
    .operands = &.{
       1,
    },
    .rules = &.{
       .rm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x98},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}}},
       },
    },
};
pub const setz: Instruction = .{
    .operands = &.{
       1,
    },
    .rules = &.{
       .rm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x94},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}}},
       },
    },
};
pub const shl: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
       2,
       2,
       2,
    },
    .rules = &.{
       .rm8_cl,
       .rmv_cl,
       .rm8_one,
       .rmv_one,
       .rm8_imm8,
       .rmv_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xD2},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0xD3},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xD0},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0xD1},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xC0},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0xC1},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const shld: Instruction = .{
    .operands = &.{
       3,
       3,
    },
    .rules = &.{
       .rmv_rv_cl,
       .rmv_rv_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0xA5},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0xA4},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const shr: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
       2,
       2,
       2,
    },
    .rules = &.{
       .rm8_cl,
       .rmv_cl,
       .rm8_one,
       .rmv_one,
       .rm8_imm8,
       .rmv_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xD2},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0xD3},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xD0},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0xD1},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xC0},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0xC1},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const shrd: Instruction = .{
    .operands = &.{
       3,
       3,
    },
    .rules = &.{
       .rmv_rv_cl,
       .rmv_rv_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0xAD},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0xAC},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const stc: Instruction = .{
    .operands = &.{
       0,
    },
    .rules = &.{
       null,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xF9},
       },
    },
};
pub const std: Instruction = .{
    .operands = &.{
       0,
    },
    .rules = &.{
       null,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xFD},
       },
    },
};
pub const sub: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
    },
    .rules = &.{
       .axv_immv,
       .al_imm8,
       .rm8_r8,
       .rmv_rv,
       .rmv_immv,
       .r8_rm8,
       .rv_rmv,
       .rm8_imm8,
       .rmv_imms8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0},}}
          },
          .opcode = &.{0x2D},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x2C},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x28},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x29},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x81},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x2A},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x2B},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x80},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}}},
          .options = .{
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x83},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
    },
};
pub const @"test": Instruction = .{
    .operands = &.{
       2,
       2,
       2,
       2,
       2,
       2,
    },
    .rules = &.{
       .axv_immv,
       .rm8_r8,
       .rmv_rv,
       .al_imm8,
       .rmv_immv,
       .rm8_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0},}}
          },
          .opcode = &.{0xA9},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x84},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x85},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xA8},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0xF7},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0xF6},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}}},
       },
    },
};
pub const ud2: Instruction = .{
    .operands = &.{
       0,
    },
    .rules = &.{
       null,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x0F,0x0B},
       },
    },
};
pub const xchg: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
    },
    .rules = &.{
       .ax_r16,
       .eax_r32,
       .rax_r64,
       .r16_ax,
       .r32_eax,
       .r64_rax,
       .rm8_r8,
       .rmv_rv,
       .r8_rm8,
       .rv_rmv,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 1,}}
          },
          .opcode = &.{0x90},
          .operandEncoding = .{.opemm = 1},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 1,}}
          },
          .opcode = &.{0x90},
          .operandEncoding = .{.opemm = 1},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .w1, .b = 1,}}
          },
          .opcode = &.{0x90},
          .operandEncoding = .{.opemm = 1},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0,}}
          },
          .opcode = &.{0x90},
          .operandEncoding = .{.opemm = 0},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0,}}
          },
          .opcode = &.{0x90},
          .operandEncoding = .{.opemm = 0},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .w1, .b = 0,}}
          },
          .opcode = &.{0x90},
          .operandEncoding = .{.opemm = 0},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x86},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .lock = .implicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x87},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .implicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x86},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .lock = .implicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x87},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .implicit,
          }
       },
    },
};
pub const xor: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
    },
    .rules = &.{
       .axv_immv,
       .al_imm8,
       .rm8_r8,
       .rmv_rv,
       .rmv_immv,
       .r8_rm8,
       .rv_rmv,
       .rm8_imm8,
       .rmv_imms8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0},}}
          },
          .opcode = &.{0x35},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x34},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x30},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x31},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x81},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x32},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x33},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x80},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}}},
          .options = .{
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x83},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
    },
};
pub const cpuid: Instruction = .{
    .operands = &.{
       0,
    },
    .rules = &.{
       null,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x0F,0xA2},
       },
    },
};
pub const cmpxchg: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .rm8_r8,
       .rmv_rv,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0xB0},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0xB1},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
    },
};
pub const xadd: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .rm8_r8,
       .rmv_rv,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0xC0},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .lock = .explicit,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0xC1},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
             .lock = .explicit,
          }
       },
    },
};
pub const cmpxchg8b: Instruction = .{
    .operands = &.{
       1,
    },
    .rules = &.{
       .m64,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0xC7},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}}},
          .options = .{
             .lock = .explicit,
          }
       },
    },
};
pub const cmpxchg16b: Instruction = .{
    .operands = &.{
       1,
    },
    .rules = &.{
       .m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .w1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0xC7},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}}},
          .options = .{
             .lock = .explicit,
          }
       },
    },
};
pub const cmovb: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .rv_rmv,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x42},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const cmovbe: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .rv_rmv,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x46},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const cmovl: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .rv_rmv,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x4C},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const cmovle: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .rv_rmv,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x4E},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const cmovno: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .rv_rmv,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x41},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const cmovnp: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .rv_rmv,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x4B},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const cmovns: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .rv_rmv,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x49},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const cmovnz: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .rv_rmv,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x45},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const cmovo: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .rv_rmv,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x40},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const cmovp: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .rv_rmv,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x4A},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const cmovs: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .rv_rmv,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x48},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const cmovz: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .rv_rmv,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x44},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const crc32: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
       2,
       2,
    },
    .rules = &.{
       .r32_rm8,
       .r32_rm16,
       .r32_rm32,
       .r64_rm8,
       .r64_rm64,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF2,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0xF0},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .mprefix = .pF2,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0xF1},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .mprefix = .pF2,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0xF1},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .mprefix = .pF2,
             .prefix = .{.rex = .{.w = .w1, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0xF0},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .mprefix = .pF2,
             .prefix = .{.rex = .{.w = .w1, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0xF1},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const lahf: Instruction = .{
    .operands = &.{
       0,
    },
    .rules = &.{
       null,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x9F},
       },
    },
};
pub const sahf: Instruction = .{
    .operands = &.{
       0,
    },
    .rules = &.{
       null,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x9E},
       },
    },
};
pub const tzcnt: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .rv_rmv,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF3,
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xBC},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const lzcnt: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .rv_rmv,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF3,
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xBD},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const popcnt: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .rv_rmv,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF3,
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xB8},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const clflush: Instruction = .{
    .operands = &.{
       1,
    },
    .rules = &.{
       .mem,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0xAE},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}}},
       },
    },
};
pub const movnti: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .my_ry,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0xC3},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
       },
    },
};
pub const lfence: Instruction = .{
    .operands = &.{
       0,
    },
    .rules = &.{
       null,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x0F,0xAE,0xE8},
       },
    },
};
pub const mfence: Instruction = .{
    .operands = &.{
       0,
    },
    .rules = &.{
       null,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x0F,0xAE,0xF0},
       },
    },
};
pub const sfence: Instruction = .{
    .operands = &.{
       0,
    },
    .rules = &.{
       null,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x0F,0xAE,0xF8},
       },
    },
};
pub const prefetchnta: Instruction = .{
    .operands = &.{
       1,
    },
    .rules = &.{
       .mem,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x18},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}}},
       },
    },
};
pub const prefetcht0: Instruction = .{
    .operands = &.{
       1,
    },
    .rules = &.{
       .mem,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x18},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}}},
       },
    },
};
pub const prefetcht1: Instruction = .{
    .operands = &.{
       1,
    },
    .rules = &.{
       .mem,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x18},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}}},
       },
    },
};
pub const prefetcht2: Instruction = .{
    .operands = &.{
       1,
    },
    .rules = &.{
       .mem,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x18},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}}},
       },
    },
};
pub const rdtsc: Instruction = .{
    .operands = &.{
       0,
    },
    .rules = &.{
       null,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x0F,0x31},
       },
    },
};
pub const rdtscp: Instruction = .{
    .operands = &.{
       0,
    },
    .rules = &.{
       null,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x0F,0x01,0xF9},
       },
    },
};
pub const int: Instruction = .{
    .operands = &.{
       1,
    },
    .rules = &.{
       .imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xCD},
       },
    },
};
pub const int3: Instruction = .{
    .operands = &.{
       0,
    },
    .rules = &.{
       null,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xCC},
       },
    },
};
pub const pause: Instruction = .{
    .operands = &.{
       0,
    },
    .rules = &.{
       null,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF3,
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x90},
       },
    },
};
pub const syscall: Instruction = .{
    .operands = &.{
       0,
    },
    .rules = &.{
       null,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x0F,0x05},
       },
    },
};
pub const hlt: Instruction = .{
    .operands = &.{
       0,
    },
    .rules = &.{
       null,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0xF4},
       },
    },
};
pub const sysret: Instruction = .{
    .operands = &.{
       0,
    },
    .rules = &.{
       null,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{}}
          },
          .opcode = &.{0x0F,0x07},
       },
    },
};
pub const movd: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
       2,
    },
    .rules = &.{
       .mmx_rm32,
       .rm32_mmx,
       .rm32_xmm,
       .xmm_rm32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x6E},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x7E},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x7E},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x6E},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const movq: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
       2,
       2,
       2,
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .mmx_rm64,
       .mmxm64_mmx,
       .rm64_mmx,
       .rm64_xmm,
       .xmm_rm64,
       .xmm_xmm_m64,
       .xmm_m64_xmm,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x6F},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .w1, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x6E},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x7F},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .w1, .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x7E},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .w1, .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x7E},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .w1, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x6E},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .mprefix = .pF3,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x7E},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0xD6},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const packssdw: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x6B},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x6B},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const packsswb: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x63},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x63},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const packuswb: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x67},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x67},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pabsb: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x1C},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x1C},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pabsd: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x1E},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x1E},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pabsw: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x1D},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x1D},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const paddb: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xFC},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xFC},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const paddd: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xFE},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xFE},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const paddq: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xD4},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xD4},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const paddsb: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xEC},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xEC},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const paddsw: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xED},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xED},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const paddusb: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xDC},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xDC},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const paddusw: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xDD},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xDD},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const paddw: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xFD},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xFD},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const palignr: Instruction = .{
    .operands = &.{
       3,
       3,
    },
    .rules = &.{
       .mmx_mmxm64_imm8,
       .xmm_xmm_m128_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x3A,0x0F},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x3A,0x0F},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pand: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xDB},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xDB},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pandn: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xDF},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xDF},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pavgb: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xE0},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xE0},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pavgw: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xE3},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xE3},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pcmpeqb: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x74},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x74},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pcmpeqd: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x76},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x76},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pcmpeqw: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x75},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x75},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pcmpgtb: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x64},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x64},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pcmpgtd: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x66},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x66},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pcmpgtw: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x65},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x65},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pextrw: Instruction = .{
    .operands = &.{
       3,
       3,
       3,
    },
    .rules = &.{
       .r32_mmx_imm8,
       .r32_xmm_imm8,
       .r32_m16_xmm_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xC5},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xC5},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x3A,0x15},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .{.op = 0},
          }
       },
    },
};
pub const phaddd: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x02},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x02},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const phaddsw: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x03},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x03},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const phaddw: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x01},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x01},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const phsubd: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x06},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x06},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const phsubsw: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x07},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x07},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const phsubw: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x05},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x05},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pinsrw: Instruction = .{
    .operands = &.{
       3,
       3,
    },
    .rules = &.{
       .mmx_r32_m16_imm8,
       .xmm_r32_m16_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 1}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xC4},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 1},
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .{.op = 1}, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xC4},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .{.op = 1},
          }
       },
    },
};
pub const pmaddubsw: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x04},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x04},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pmaddwd: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xF5},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xF5},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pmaxsw: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xEE},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xEE},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pmaxub: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xDE},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xDE},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pminsw: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xEA},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xEA},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pminub: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xDA},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xDA},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pmovmskb: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .r32_mmx,
       .r32_xmm,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xD7},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xD7},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pmulhrsw: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x0B},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x0B},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pmulhuw: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xE4},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xE4},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pmulhw: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xE5},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xE5},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pmullw: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xD5},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xD5},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pmuludq: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xF4},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xF4},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const por: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xEB},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xEB},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const psadbw: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xF6},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xF6},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pshufb: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x00},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x00},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const psignb: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x08},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x08},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const psignd: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x0A},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x0A},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const psignw: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x09},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x09},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pslld: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
       .mmx_imm8,
       .xmm_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xF2},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xF2},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x72},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x72},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const psllq: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
       .mmx_imm8,
       .xmm_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xF3},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xF3},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x73},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x73},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const psllw: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
       .mmx_imm8,
       .xmm_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xF1},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xF1},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x71},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x71},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const psrad: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
       .mmx_imm8,
       .xmm_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xE2},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xE2},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x72},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x72},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const psraw: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
       .mmx_imm8,
       .xmm_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xE1},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xE1},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x71},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x71},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const psrld: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
       .mmx_imm8,
       .xmm_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xD2},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xD2},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x72},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x72},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const psrlq: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
       .mmx_imm8,
       .xmm_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xD3},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xD3},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x73},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x73},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const psrlw: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
       .mmx_imm8,
       .xmm_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xD1},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xD1},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x71},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x71},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const psubb: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xF8},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xF8},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const psubd: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xFA},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xFA},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const psubq: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xFB},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xFB},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const psubsb: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xE8},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xE8},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const psubsw: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xE9},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xE9},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const psubusb: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xD8},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xD8},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const psubusw: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xD9},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xD9},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const psubw: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xF9},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xF9},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const punpckhbw: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x68},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x68},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const punpckhdq: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x6A},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x6A},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const punpckhwd: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x69},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x69},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const punpcklbw: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm32,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x60},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x60},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const punpckldq: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm32,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x62},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x62},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const punpcklwd: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm32,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x61},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x61},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pxor: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .mmx_mmxm64,
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xEF},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xEF},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const addps: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x58},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const addss: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF3,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x58},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const andnps: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x55},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const andps: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x54},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const cmpps: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .xmm_xmm_m128_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xC2},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const cmpss: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .xmm_xmm_m32_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF3,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xC2},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const comiss: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x2F},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const cvtsi2ss: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_rymy,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF3,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x2A},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const cvtss2si: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .ry_xmm_m32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF3,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x2D},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const cvttss2si: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .ry_xmm_m32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF3,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x2C},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const divps: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x5E},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const divss: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF3,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x5E},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const maxps: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x5F},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const maxss: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF3,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x5F},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const minps: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x5D},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const minss: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF3,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x5D},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const movaps: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
       .xmm_m128_xmm,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x28},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x29},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
       },
    },
};
pub const movhlps: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x12},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const movhps: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .m64_xmm,
       .xmm_m64,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x17},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x16},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const movlhps: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x16},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const movlps: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .m64_xmm,
       .xmm_m64,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x13},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x12},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const movmskps: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .r32_xmm,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x50},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const movntps: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .m128_xmm,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x2B},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
       },
    },
};
pub const movss: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
    },
    .rules = &.{
       .xmm_xmm,
       .xmm_m32,
       .m32_xmm,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF3,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x10},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .mprefix = .pF3,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x10},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .mprefix = .pF3,
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x11},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
       },
    },
};
pub const movups: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
       .xmm_m128_xmm,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x10},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x11},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
       },
    },
};
pub const mulps: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x59},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const mulss: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF3,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x59},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const orps: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x56},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const rcpps: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x53},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const rcpss: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF3,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x53},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const rsqrtps: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x52},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const rsqrtss: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF3,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x52},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const shufps: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .xmm_xmm_m128_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xC6},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const sqrtps: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x51},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const sqrtss: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF3,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x51},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const subps: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x5C},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const subss: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF3,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x5C},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const ucomiss: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x2E},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const unpckhps: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x15},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const unpcklps: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x14},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const xorps: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x57},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const addpd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x58},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const addsd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m64,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF2,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x58},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const andnpd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x55},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const andpd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x54},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const cmppd: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .xmm_xmm_m128_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xC2},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const cmpsd: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .xmm_xmm_m64_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF2,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xC2},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const comisd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m64,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x2F},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const cvtdq2pd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m64,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF3,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xE6},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const cvtdq2ps: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x5B},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const cvtpd2dq: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF2,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xE6},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const cvtpd2ps: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x5A},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const cvtps2dq: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x5B},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const cvtps2pd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m64,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x5A},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const cvtsd2si: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .ry_xmm_m64,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF2,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x2D},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const cvtsd2ss: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m64,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF2,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x5A},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const cvtsi2sd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_rymy,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF2,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x2A},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const cvtss2sd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF3,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x5A},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const cvttpd2dq: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xE6},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const cvttps2dq: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF3,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x5B},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const cvttsd2si: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .ry_xmm_m64,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF2,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x2C},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const divpd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x5E},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const divsd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m64,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF2,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x5E},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const maxpd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x5F},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const maxsd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m64,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF2,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x5F},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const minpd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x5D},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const minsd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m64,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF2,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x5D},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const movapd: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
       .xmm_m128_xmm,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x28},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x29},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const movdqa: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
       .xmm_m128_xmm,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x6F},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x7F},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const movdqu: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
       .xmm_m128_xmm,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF3,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x6F},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .mprefix = .pF3,
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x7F},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
       },
    },
};
pub const movhpd: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .m64_xmm,
       .xmm_m64,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x17},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x16},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const movlpd: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .m64_xmm,
       .xmm_m64,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x13},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x12},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const movmskpd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .r32_xmm,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x50},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const movntdq: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .m128_xmm,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0xE7},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const movntpd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .m128_xmm,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x2B},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const movsd: Instruction = .{
    .operands = &.{
       2,
       2,
       2,
    },
    .rules = &.{
       .xmm_xmm,
       .xmm_m64,
       .m64_xmm,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF2,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x10},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .mprefix = .pF2,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x10},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
       .{
          .prefix = .{
             .mprefix = .pF2,
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x11},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
       },
    },
};
pub const movupd: Instruction = .{
    .operands = &.{
       2,
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
       .xmm_m128_xmm,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x10},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x11},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const mulpd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x59},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const mulsd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m64,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF2,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x59},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const orpd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x56},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pshufd: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .xmm_xmm_m128_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x70},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pshufhw: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .xmm_xmm_m128_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF3,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x70},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const pshuflw: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .xmm_xmm_m128_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF2,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x70},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const pslldq: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x73},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const psrldq: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x73},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const punpckhqdq: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x6D},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const punpcklqdq: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x6C},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const shufpd: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .xmm_xmm_m128_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xC6},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const sqrtpd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x51},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const sqrtsd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m64,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF2,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x51},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const subpd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x5C},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const subsd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m64,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF2,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x5C},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const ucomisd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m64,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x2E},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const unpckhpd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x15},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const unpcklpd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x14},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const xorpd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x57},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const addsubpd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xD0},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const addsubps: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF2,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xD0},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const haddpd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x7C},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const haddps: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF2,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x7C},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const hsubpd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x7D},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const hsubps: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF2,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x7D},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const lddqu: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF2,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0xF0},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const movddup: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m64,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF2,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x12},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const movshdup: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF3,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x16},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const movsldup: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .mprefix = .pF3,
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x12},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
       },
    },
};
pub const blendpd: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .xmm_xmm_m128_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x3A,0x0D},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const blendps: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .xmm_xmm_m128_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x3A,0x0C},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const blendvpd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x15},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const blendvps: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x14},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const dppd: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .xmm_xmm_m128_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x3A,0x41},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const dpps: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .xmm_xmm_m128_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x3A,0x40},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const extractps: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .rm32_xmm_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x3A,0x17},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const insertps: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .xmm_xmm_m32_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x3A,0x21},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const movntdqa: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x2A},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const packusdw: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x2B},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pblendvb: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x10},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pblendw: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .xmm_xmm_m128_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x3A,0x0E},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pcmpeqq: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x29},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pextrb: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .r32_m8_xmm_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x3A,0x14},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pextrd: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .rm32_xmm_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x3A,0x16},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pextrq: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .rm64_xmm_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .w1, .r = 1, .b = 0, .x = 0,}}
          },
          .opcode = &.{0x0F,0x3A,0x16},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const phminposuw: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x41},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pinsrb: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .xmm_r32_m8_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x3A,0x20},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pinsrd: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .xmm_rm32_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x3A,0x22},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pinsrq: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .xmm_rm64_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{.w = .w1, .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x3A,0x22},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pmaxsb: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x3C},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pmaxsd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x3D},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pmaxud: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x3F},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pmaxuw: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x3E},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pminsb: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x38},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pminsd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x39},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pminud: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x3B},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pminuw: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x3A},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pmovsxbd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x21},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pmovsxbq: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m16,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x22},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pmovsxbw: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m64,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x20},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pmovsxdq: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m64,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x25},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pmovsxwd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m64,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x23},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pmovsxwq: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x24},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pmovzxbd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x31},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pmovzxbq: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m16,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x32},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pmovzxbw: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m64,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x30},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pmovzxdq: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m64,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x35},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pmovzxwd: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m64,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x33},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pmovzxwq: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m32,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x34},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pmuldq: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x28},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pmulld: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x40},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const ptest: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x17},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const roundpd: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .xmm_xmm_m128_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x3A,0x09},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const roundps: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .xmm_xmm_m128_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x3A,0x08},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const roundsd: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .xmm_xmm_m64_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x3A,0x0B},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const roundss: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .xmm_xmm_m32_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x3A,0x0A},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pcmpestri: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .xmm_xmm_m128_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x3A,0x61},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pcmpestrm: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .xmm_xmm_m128_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x3A,0x60},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pcmpgtq: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0x37},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pcmpistri: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .xmm_xmm_m128_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x3A,0x63},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pcmpistrm: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .xmm_xmm_m128_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x3A,0x62},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const aesdec: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0xDE},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const aesdeclast: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0xDF},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const aesenc: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0xDC},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const aesenclast: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0xDD},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const aesimc: Instruction = .{
    .operands = &.{
       2,
    },
    .rules = &.{
       .xmm_xmm_m128,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x38,0xDB},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const aeskeygenassist: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .xmm_xmm_m128_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x3A,0xDF},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
pub const pclmulqdq: Instruction = .{
    .operands = &.{
       3,
    },
    .rules = &.{
       .xmm_xmm_m128_imm8,
    },
    .encodings = &.{
       .{
          .prefix = .{
             .prefix = .{.rex = .{ .r = 0, .b = 1, .x = 1,}}
          },
          .opcode = &.{0x0F,0x3A,0x44},
          .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}}},
          .options = .{
             .operand_on_16 = .g,
          }
       },
    },
};
//END_EAT
// zig fmt: on
