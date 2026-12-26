//! This module provides meta data around encodings to group encodings into one instruction.
//!
//! NOTE: do not create your own instructions instance, use the ones provided.
const root = @import("root");
const encoding = @import("encoding.zig");
const stdlib = @import("std");
const Register = @import("register.zig").Register;

const Instruction = @This();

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

    sti: bool = false,
    sreg: bool = false,
    creg: bool = false,
    dreg: bool = false,
    mm: bool = false,
    xmm: bool = false,
    ymm: bool = false,
    // special register matching
    axv: bool = false,
    al: bool = false,
    ax: bool = false,
    eax: bool = false,
    rax: bool = false,

    st0: bool = false,
    fs: bool = false,
    gs: bool = false,
    dx: bool = false,
    cl: bool = false,
    one: bool = false,

    m8_rdi: bool = false,
    m16_rdi: bool = false,
    m32_rdi: bool = false,
    m64_rdi: bool = false,

    m8_rsi: bool = false,
    m16_rsi: bool = false,
    m32_rsi: bool = false,
    m64_rsi: bool = false,

    vmx: bool = false,
    vmy: bool = false,

    fn match(self: OperandRule, operand: encoding.Operand) bool {
        switch (operand) {
            .register => |r| {
                return switch (r.class) {
                    .x87 => blk: {
                        if (self.st0) return r.encoding == Register.st0.encoding;
                        break :blk self.sti;
                    },
                    .sreg => blk: {
                        if (self.fs)
                            return r.encoding == Register.fs.encoding;
                        if (self.gs)
                            return r.encoding == Register.gs.encoding;

                        break :blk self.sreg;
                    },
                    .mmx => self.mm,
                    .xmm => self.xmm,
                    .ymm => self.ymm,
                    .dreg => self.dreg,
                    .creg => self.creg,
                    .gpr => blk: {
                        if (self.axv)
                            return r.encoding == Register.rax.encoding;

                        if (self.al) return r.encoding == Register.al.encoding and r.size == .byte;
                        if (self.ax) return r.encoding == Register.ax.encoding and r.size == .word;
                        if (self.eax) return r.encoding == Register.eax.encoding and r.size == .dword;
                        if (self.rax) return r.encoding == Register.rax.encoding and r.size == .qword;

                        if (self.cl) return r.encoding == Register.cl.encoding and r.size == .byte;
                        if (self.dx) return r.encoding == Register.dx.encoding and r.size == .word;

                        break :blk if (r.size == .qword and self.gpr64 == true) true else if (r.size == .dword and self.gpr32 == true) true else if (r.size == .word and self.gpr16 == true) true else if (r.size == .byte and self.gpr8 == true) true else false;
                    },
                };
            },
            .memory => |m| {
                if (m.index) |i| {
                    if (i.class == .ymm or i.class == .xmm) {
                        if (self.vmx) return i.class == .xmm;
                        if (self.vmy) return i.class == .ymm;
                        return false;
                    }
                }
                if (self.mem) return true;
                if (m.ismoffs() and (self.moffs8 or self.moffs16 or self.moffs32 or self.moffs64)) {
                    if (self.moffs8) return m.size == .byte;
                    if (self.moffs16) return m.size == .word;
                    if (self.moffs32) return m.size == .dword;
                    if (self.moffs64) return m.size == .qword;
                    unreachable;
                }
                if (self.m8_rdi) return m.size == .byte and m.isbaseonly() and m.base.?.encoding == Register.rdi.encoding and (m.segement == null or m.segement == .es);
                if (self.m16_rdi) return m.size == .word and m.isbaseonly() and m.base.?.encoding == Register.rdi.encoding and (m.segement == null or m.segement == .es);
                if (self.m32_rdi) return m.size == .dword and m.isbaseonly() and m.base.?.encoding == Register.rdi.encoding and (m.segement == null or m.segement == .es);
                if (self.m64_rdi) return m.size == .qword and m.isbaseonly() and m.base.?.encoding == Register.rdi.encoding and (m.segement == null or m.segement == .es);

                if (self.m8_rsi) return m.size == .byte and m.isbaseonly() and m.base.?.encoding == Register.rsi.encoding;
                if (self.m16_rsi) return m.size == .word and m.isbaseonly() and m.base.?.encoding == Register.rsi.encoding;
                if (self.m32_rsi) return m.size == .dword and m.isbaseonly() and m.base.?.encoding == Register.rsi.encoding;
                if (self.m64_rsi) return m.size == .qword and m.isbaseonly() and m.base.?.encoding == Register.rsi.encoding;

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
                if (self.one and imm.int == 1) return true;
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

const Rule = union(enum) {
    // The code in between these two points is generated by a script do not edit!
    //START_ENUM_EAT
    al_imm8,
    r8_m8_r8,
    rv_mv_rv,
    r8_r8_m8,
    rv_rv_mv,
    r8_m8_imm8,
    rv_mv_imms8,
    axv_immv,
    rv_mv_immv,
    ax_imm16,
    eax_imm32,
    rax_immu32,
    r16_m16_imm16,
    rax_imms32,
    r32_m32_imm32,
    r64_immu32,
    r64_m64_imms32,
    rv,
    rv_mv_imm8,
    r64_m64,
    rel32,
    m8_ds_zsi_m8_es_zdi,
    m32_ds_zsi_m32_es_zdi,
    m16_ds_zsi_m16_es_zdi,
    m64_ds_zsi_m64_es_zdi,
    r8_m8,
    rv_mv,
    imm16_imm8,
    rv_rv_mv_imms8,
    rv_rv_mv_immv,
    rel8,
    m16_32,
    m16_16,
    m16_64,
    r32_m,
    r16_m,
    r64_m,
    al_m8_ds_zsi,
    eax_m32_ds_zsi,
    ax_m16_ds_zsi,
    rax_m64_ds_zsi,
    r8_imm8,
    r32_m16_sreg,
    r64_m16_sreg,
    sreg_r32_m16,
    sreg_r64_m16,
    r16_m16_sreg,
    sreg_r16_m16,
    r64_creg,
    creg_r64,
    r64_dreg,
    dreg_r64,
    r16_imm16,
    r32_imm32,
    al_m8_abs,
    eax_m32_abs,
    m8_abs_al,
    m32_abs_eax,
    r64_imm64,
    ax_m16_abs,
    rax_m64_abs,
    m16_abs_ax,
    m64_abs_rax,
    m8_es_zdi_m8_ds_zsi,
    m32_es_zdi_m32_ds_zsi,
    m16_es_zdi_m16_ds_zsi,
    m64_es_zdi_m64_ds_zsi,
    rv_r8_m8,
    ry_r16_m16,
    r32_r32_m32,
    r16_r16_m16,
    r64_r32_m32,
    r32_r16_m16,
    r64_r16_m16,
    r64,
    r16,
    fs,
    gs,
    r16_m16,
    imm8,
    imm16,
    imms32,
    r8_m8_cl,
    rv_mv_cl,
    r8_m8_1,
    rv_mv_1,
    immu16,
    al_m8_es_zdi,
    eax_m32_es_zdi,
    ax_m16_es_zdi,
    rax_m64_es_zdi,
    rv_mv_rv_cl,
    rv_mv_rv_imm8,
    m8_es_zdi_al,
    m32_es_zdi_eax,
    m16_es_zdi_ax,
    m64_es_zdi_rax,
    eax_r32,
    r32_eax,
    ax_r16,
    rax_r64,
    r16_ax,
    r64_rax,
    m64,
    m128,
    r32_r8_m8,
    r64_r8_m8,
    r64_r64_m64,
    ry_ry_my,
    ry_ry_ry_my,
    ry_ry_my_ry,
    ry_ry_my_imm8,
    mv_rv,
    m,
    my_ry,
    ry,
    r32_r32_m16,
    r32_m16_32,
    r16_m16_16,
    r64_m16_64,
    r64_r32_m16,
    r32_m16,
    r64_m16,
    al_dx,
    eax_dx,
    eax_imm8,
    ax_dx,
    ax_imm8,
    m8_es_zdi_dx,
    m32_es_zdi_dx,
    m16_es_zdi_dx,
    dx_al,
    dx_eax,
    imm8_al,
    imm8_eax,
    dx_ax,
    imm8_ax,
    dx_m8_ds_zsi,
    dx_m32_ds_zsi,
    dx_m16_ds_zsi,
    r64_m128,
    m32_fp,
    m64_fp,
    st0_sti,
    sti_st0,
    sti,
    m80_dec,
    m80_bcd,
    m16_int,
    m32_int,
    m64_int,
    m80_fp,
    m16,
    ax,
    mm_xmm_m128,
    xmm_mm_m64,
    mm_xmm_m64,
    mm_mm,
    mm_r32_m32,
    r32_m32_mm,
    r32_m32_xmm,
    xmm_r32_m32,
    mm_xmm,
    m64_mm,
    mm_mm_m64,
    mm_m64_mm,
    mm_r64_m64,
    r64_m64_mm,
    xmm_xmm_m64,
    xmm_m64_xmm,
    r64_m64_xmm,
    xmm_r64_m64,
    xmm_mm,
    xmm_xmm_m128,
    mm_mm_m64_imm8,
    xmm_xmm_m128_imm8,
    r32_mm_imm8,
    r32_xmm_imm8,
    r32_m16_xmm_imm8,
    mm_r32_m16_imm8,
    xmm_r32_m16_imm8,
    r32_mm,
    r32_xmm,
    mm_imm8,
    xmm_imm8,
    mm_mm_m32,
    m32,
    xmm_xmm_m32,
    xmm_xmm_m32_imm8,
    xmm_ry_my,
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
    r32_m32_xmm_imm8,
    r32_m8_xmm_imm8,
    r64_m64_xmm_imm8,
    xmm_r32_m8_imm8,
    xmm_r32_m32_imm8,
    xmm_r64_m64_imm8,
    xmm_xmm_m16,
    xy_xy_xy_mxy,
    xmm_xmm_xmm_m64,
    xmm_xmm_xmm_m32,
    xy_xy_xy_mxy_imm8,
    ymm_m128,
    ymm_m64,
    ymm_xmm,
    xy_m32,
    xmm_xmm_xmm_m64_imm8,
    xmm_xmm_xmm_m32_imm8,
    ymm_xmm_m128,
    ymm_ymm_m256,
    xmm_ymm_m256,
    xmm_xmm_ry_my,
    xmm_xmm_xmm_m128,
    ymm_ymm_ymm_m256,
    xmm_xmm_xmm_m128_imm8,
    xmm_m128_ymm_imm8,
    ymm_ymm_xmm_m128_imm8,
    xy_mxy,
    mxy_xy_xy,
    xy_xy_mxy,
    xy_mxy_xy,
    xmm_xmm_xmm,
    r32_ymm,
    mxy_xy,
    ymm_m256,
    ymm_ymm_ymm_m256_imm8,
    ymm_ymm_m256_imm8,
    xmm_xmm_r32_m8_imm8,
    xmm_xmm_r32_m32_imm8,
    xmm_xmm_r64_m64_imm8,
    xmm_xmm_r32_m16_imm8,
    ymm_xmm_m64,
    ymm_xmm_m32,
    ymm_ymm_xmm_m128,
    xmm_xmm_imm8,
    ymm_ymm_imm8,
    xy_xy_mxy_imm8,
    xmm_vm32x_xmm,
    ymm_vm32x_ymm,
    ymm_vm32y_ymm,
    xmm_vm64x_xmm,
    ymm_vm64y_ymm,
    xmm_vm64y_xmm,
    xmm_xmm_m8,
    ymm_xmm_m8,
    ymm_xmm_m16,
    m128_xmm_xmm,
    m256_ymm_ymm,
    xmm_m64_xmm_imm8,
    ymm_ymm,
    ymm_ymm_xmm,
    pub fn match(self: Rule, operands: []const encoding.Operand) bool {
        switch (self) {
            .al_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .al = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .imm8 = true }).match(operands[1])) return false;
            },
            .r8_m8_r8 => {
                if (operands.len > 0 and !(OperandRule{ .gpr8 = true, .mem8 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr8 = true }).match(operands[1])) return false;
            },
            .rv_mv_rv => {
                if (operands.len > 0 and !(OperandRule{ .gpr16 = true, .gpr32 = true, .gpr64 = true, .mem16 = true, .mem32 = true, .mem64 = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr16 = true, .gpr32 = true, .gpr64 = true }).match(operands[1])) return false;
                if (operands[1].size() != operands[0].size()) return false;
            },
            .r8_r8_m8 => {
                if (operands.len > 0 and !(OperandRule{ .gpr8 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr8 = true, .mem8 = true }).match(operands[1])) return false;
            },
            .rv_rv_mv => {
                if (operands.len > 0 and !(OperandRule{ .gpr16 = true, .gpr32 = true, .gpr64 = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr16 = true, .gpr32 = true, .gpr64 = true, .mem16 = true, .mem32 = true, .mem64 = true }).match(operands[1])) return false;
                if (operands[1].size() != operands[0].size()) return false;
            },
            .r8_m8_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .gpr8 = true, .mem8 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .imm8 = true }).match(operands[1])) return false;
            },
            .rv_mv_imms8 => {
                if (operands.len > 0 and !(OperandRule{ .gpr16 = true, .gpr32 = true, .gpr64 = true, .mem16 = true, .mem32 = true, .mem64 = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .imms8 = true }).match(operands[1])) return false;
            },
            .axv_immv => {
                if (operands.len > 0 and !(OperandRule{ .axv = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .imm16 = true, .imm32 = true }).match(operands[1])) return false;
                switch (operands[1].size()) {
                    .byte => if (operands[0].size() != .byte) return false,
                    .word => if (operands[0].size() != .word) return false,
                    .qword, .dword => if (operands[0].size() != .dword) return false,
                    else => unreachable,
                }
            },
            .rv_mv_immv => {
                if (operands.len > 0 and !(OperandRule{ .gpr16 = true, .gpr32 = true, .gpr64 = true, .mem16 = true, .mem32 = true, .mem64 = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .imm16 = true, .imm32 = true }).match(operands[1])) return false;
                switch (operands[1].size()) {
                    .byte => if (operands[0].size() != .byte) return false,
                    .word => if (operands[0].size() != .word) return false,
                    .qword, .dword => if (operands[0].size() != .dword) return false,
                    else => unreachable,
                }
            },
            .ax_imm16 => {
                if (operands.len > 0 and !(OperandRule{ .ax = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .imm16 = true }).match(operands[1])) return false;
            },
            .eax_imm32 => {
                if (operands.len > 0 and !(OperandRule{ .eax = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .imm32 = true }).match(operands[1])) return false;
            },
            .rax_immu32 => {
                if (operands.len > 0 and !(OperandRule{ .rax = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .immu32 = true }).match(operands[1])) return false;
            },
            .r16_m16_imm16 => {
                if (operands.len > 0 and !(OperandRule{ .gpr16 = true, .mem16 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .imm16 = true }).match(operands[1])) return false;
            },
            .rax_imms32 => {
                if (operands.len > 0 and !(OperandRule{ .rax = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .imms32 = true }).match(operands[1])) return false;
            },
            .r32_m32_imm32 => {
                if (operands.len > 0 and !(OperandRule{ .gpr32 = true, .mem32 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .imm32 = true }).match(operands[1])) return false;
            },
            .r64_immu32 => {
                if (operands.len > 0 and !(OperandRule{ .gpr64 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .immu32 = true }).match(operands[1])) return false;
            },
            .r64_m64_imms32 => {
                if (operands.len > 0 and !(OperandRule{ .gpr64 = true, .mem64 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .imms32 = true }).match(operands[1])) return false;
            },
            .rv => {
                if (operands.len > 0 and !(OperandRule{ .gpr16 = true, .gpr32 = true, .gpr64 = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
            },
            .rv_mv_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .gpr16 = true, .gpr32 = true, .gpr64 = true, .mem16 = true, .mem32 = true, .mem64 = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .imm8 = true }).match(operands[1])) return false;
            },
            .r64_m64 => {
                if (operands.len > 0 and !(OperandRule{ .gpr64 = true, .mem64 = true }).match(operands[0])) return false;
            },
            .rel32 => {
                if (operands.len > 0 and !(OperandRule{ .imms32 = true }).match(operands[0])) return false;
            },
            .m8_ds_zsi_m8_es_zdi => {
                if (operands.len > 0 and !(OperandRule{ .m8_rsi = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .m8_rdi = true }).match(operands[1])) return false;
            },
            .m32_ds_zsi_m32_es_zdi => {
                if (operands.len > 0 and !(OperandRule{ .m32_rsi = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .m32_rdi = true }).match(operands[1])) return false;
            },
            .m16_ds_zsi_m16_es_zdi => {
                if (operands.len > 0 and !(OperandRule{ .m16_rsi = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .m16_rdi = true }).match(operands[1])) return false;
            },
            .m64_ds_zsi_m64_es_zdi => {
                if (operands.len > 0 and !(OperandRule{ .m64_rsi = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .m64_rdi = true }).match(operands[1])) return false;
            },
            .r8_m8 => {
                if (operands.len > 0 and !(OperandRule{ .gpr8 = true, .mem8 = true }).match(operands[0])) return false;
            },
            .rv_mv => {
                if (operands.len > 0 and !(OperandRule{ .gpr16 = true, .gpr32 = true, .gpr64 = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .mem16 = true, .mem32 = true, .mem64 = true }).match(operands[1])) return false;
                if (operands[1].size() != operands[0].size()) return false;
            },
            .imm16_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .imm16 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .imm8 = true }).match(operands[1])) return false;
            },
            .rv_rv_mv_imms8 => {
                if (operands.len > 0 and !(OperandRule{ .gpr16 = true, .gpr32 = true, .gpr64 = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr16 = true, .gpr32 = true, .gpr64 = true, .mem16 = true, .mem32 = true, .mem64 = true }).match(operands[1])) return false;
                if (operands[1].size() != operands[0].size()) return false;
                if (operands.len > 2 and !(OperandRule{ .imms8 = true }).match(operands[2])) return false;
            },
            .rv_rv_mv_immv => {
                if (operands.len > 0 and !(OperandRule{ .gpr16 = true, .gpr32 = true, .gpr64 = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr16 = true, .gpr32 = true, .gpr64 = true, .mem16 = true, .mem32 = true, .mem64 = true }).match(operands[1])) return false;
                if (operands[1].size() != operands[0].size()) return false;
                if (operands.len > 2 and !(OperandRule{ .imm16 = true, .imm32 = true }).match(operands[2])) return false;
                switch (operands[2].size()) {
                    .byte => if (operands[0].size() != .byte) return false,
                    .word => if (operands[0].size() != .word) return false,
                    .qword, .dword => if (operands[0].size() != .dword) return false,
                    else => unreachable,
                }
            },
            .rel8 => {
                if (operands.len > 0 and !(OperandRule{ .imms8 = true }).match(operands[0])) return false;
            },
            .m16_32 => {
                if (operands.len > 0 and !(OperandRule{ .mem32 = true }).match(operands[0])) return false;
            },
            .m16_16 => {
                if (operands.len > 0 and !(OperandRule{ .mem16 = true }).match(operands[0])) return false;
            },
            .m16_64 => {
                if (operands.len > 0 and !(OperandRule{ .mem64 = true }).match(operands[0])) return false;
            },
            .r32_m => {
                if (operands.len > 0 and !(OperandRule{ .gpr32 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .mem = true }).match(operands[1])) return false;
            },
            .r16_m => {
                if (operands.len > 0 and !(OperandRule{ .gpr16 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .mem = true }).match(operands[1])) return false;
            },
            .r64_m => {
                if (operands.len > 0 and !(OperandRule{ .gpr64 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .mem = true }).match(operands[1])) return false;
            },
            .al_m8_ds_zsi => {
                if (operands.len > 0 and !(OperandRule{ .al = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .m8_rsi = true }).match(operands[1])) return false;
            },
            .eax_m32_ds_zsi => {
                if (operands.len > 0 and !(OperandRule{ .eax = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .m32_rsi = true }).match(operands[1])) return false;
            },
            .ax_m16_ds_zsi => {
                if (operands.len > 0 and !(OperandRule{ .ax = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .m16_rsi = true }).match(operands[1])) return false;
            },
            .rax_m64_ds_zsi => {
                if (operands.len > 0 and !(OperandRule{ .rax = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .m64_rsi = true }).match(operands[1])) return false;
            },
            .r8_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .gpr8 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .imm8 = true }).match(operands[1])) return false;
            },
            .r32_m16_sreg => {
                if (operands.len > 0 and !(OperandRule{ .gpr32 = true, .mem16 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .sreg = true }).match(operands[1])) return false;
            },
            .r64_m16_sreg => {
                if (operands.len > 0 and !(OperandRule{ .gpr64 = true, .mem16 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .sreg = true }).match(operands[1])) return false;
            },
            .sreg_r32_m16 => {
                if (operands.len > 0 and !(OperandRule{ .sreg = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr32 = true, .mem16 = true }).match(operands[1])) return false;
            },
            .sreg_r64_m16 => {
                if (operands.len > 0 and !(OperandRule{ .sreg = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr64 = true, .mem16 = true }).match(operands[1])) return false;
            },
            .r16_m16_sreg => {
                if (operands.len > 0 and !(OperandRule{ .gpr16 = true, .mem16 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .sreg = true }).match(operands[1])) return false;
            },
            .sreg_r16_m16 => {
                if (operands.len > 0 and !(OperandRule{ .sreg = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr16 = true, .mem16 = true }).match(operands[1])) return false;
            },
            .r64_creg => {
                if (operands.len > 0 and !(OperandRule{ .gpr64 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .creg = true }).match(operands[1])) return false;
            },
            .creg_r64 => {
                if (operands.len > 0 and !(OperandRule{ .creg = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr64 = true }).match(operands[1])) return false;
            },
            .r64_dreg => {
                if (operands.len > 0 and !(OperandRule{ .gpr64 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .dreg = true }).match(operands[1])) return false;
            },
            .dreg_r64 => {
                if (operands.len > 0 and !(OperandRule{ .dreg = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr64 = true }).match(operands[1])) return false;
            },
            .r16_imm16 => {
                if (operands.len > 0 and !(OperandRule{ .gpr16 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .imm16 = true }).match(operands[1])) return false;
            },
            .r32_imm32 => {
                if (operands.len > 0 and !(OperandRule{ .gpr32 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .imm32 = true }).match(operands[1])) return false;
            },
            .al_m8_abs => {
                if (operands.len > 0 and !(OperandRule{ .al = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .moffs8 = true }).match(operands[1])) return false;
            },
            .eax_m32_abs => {
                if (operands.len > 0 and !(OperandRule{ .eax = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .moffs32 = true }).match(operands[1])) return false;
            },
            .m8_abs_al => {
                if (operands.len > 0 and !(OperandRule{ .moffs8 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .al = true }).match(operands[1])) return false;
            },
            .m32_abs_eax => {
                if (operands.len > 0 and !(OperandRule{ .moffs32 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .eax = true }).match(operands[1])) return false;
            },
            .r64_imm64 => {
                if (operands.len > 0 and !(OperandRule{ .gpr64 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .imm64 = true }).match(operands[1])) return false;
            },
            .ax_m16_abs => {
                if (operands.len > 0 and !(OperandRule{ .ax = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .moffs16 = true }).match(operands[1])) return false;
            },
            .rax_m64_abs => {
                if (operands.len > 0 and !(OperandRule{ .rax = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .moffs64 = true }).match(operands[1])) return false;
            },
            .m16_abs_ax => {
                if (operands.len > 0 and !(OperandRule{ .moffs16 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .ax = true }).match(operands[1])) return false;
            },
            .m64_abs_rax => {
                if (operands.len > 0 and !(OperandRule{ .moffs64 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .rax = true }).match(operands[1])) return false;
            },
            .m8_es_zdi_m8_ds_zsi => {
                if (operands.len > 0 and !(OperandRule{ .m8_rdi = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .m8_rsi = true }).match(operands[1])) return false;
            },
            .m32_es_zdi_m32_ds_zsi => {
                if (operands.len > 0 and !(OperandRule{ .m32_rdi = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .m32_rsi = true }).match(operands[1])) return false;
            },
            .m16_es_zdi_m16_ds_zsi => {
                if (operands.len > 0 and !(OperandRule{ .m16_rdi = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .m16_rsi = true }).match(operands[1])) return false;
            },
            .m64_es_zdi_m64_ds_zsi => {
                if (operands.len > 0 and !(OperandRule{ .m64_rdi = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .m64_rsi = true }).match(operands[1])) return false;
            },
            .rv_r8_m8 => {
                if (operands.len > 0 and !(OperandRule{ .gpr16 = true, .gpr32 = true, .gpr64 = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr8 = true, .mem8 = true }).match(operands[1])) return false;
            },
            .ry_r16_m16 => {
                if (operands.len > 0 and !(OperandRule{ .gpr32 = true, .gpr64 = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr16 = true, .mem16 = true }).match(operands[1])) return false;
            },
            .r32_r32_m32 => {
                if (operands.len > 0 and !(OperandRule{ .gpr32 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr32 = true, .mem32 = true }).match(operands[1])) return false;
            },
            .r16_r16_m16 => {
                if (operands.len > 0 and !(OperandRule{ .gpr16 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr16 = true, .mem16 = true }).match(operands[1])) return false;
            },
            .r64_r32_m32 => {
                if (operands.len > 0 and !(OperandRule{ .gpr64 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr32 = true, .mem32 = true }).match(operands[1])) return false;
            },
            .r32_r16_m16 => {
                if (operands.len > 0 and !(OperandRule{ .gpr32 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr16 = true, .mem16 = true }).match(operands[1])) return false;
            },
            .r64_r16_m16 => {
                if (operands.len > 0 and !(OperandRule{ .gpr64 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr16 = true, .mem16 = true }).match(operands[1])) return false;
            },
            .r64 => {
                if (operands.len > 0 and !(OperandRule{ .gpr64 = true }).match(operands[0])) return false;
            },
            .r16 => {
                if (operands.len > 0 and !(OperandRule{ .gpr16 = true }).match(operands[0])) return false;
            },
            .fs => {
                if (operands.len > 0 and !(OperandRule{ .fs = true }).match(operands[0])) return false;
            },
            .gs => {
                if (operands.len > 0 and !(OperandRule{ .gs = true }).match(operands[0])) return false;
            },
            .r16_m16 => {
                if (operands.len > 0 and !(OperandRule{ .gpr16 = true, .mem16 = true }).match(operands[0])) return false;
            },
            .imm8 => {
                if (operands.len > 0 and !(OperandRule{ .imm8 = true }).match(operands[0])) return false;
            },
            .imm16 => {
                if (operands.len > 0 and !(OperandRule{ .imm16 = true }).match(operands[0])) return false;
            },
            .imms32 => {
                if (operands.len > 0 and !(OperandRule{ .imms32 = true }).match(operands[0])) return false;
            },
            .r8_m8_cl => {
                if (operands.len > 0 and !(OperandRule{ .gpr8 = true, .mem8 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .cl = true }).match(operands[1])) return false;
            },
            .rv_mv_cl => {
                if (operands.len > 0 and !(OperandRule{ .gpr16 = true, .gpr32 = true, .gpr64 = true, .mem16 = true, .mem32 = true, .mem64 = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .cl = true }).match(operands[1])) return false;
            },
            .r8_m8_1 => {
                if (operands.len > 0 and !(OperandRule{ .gpr8 = true, .mem8 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .one = true }).match(operands[1])) return false;
            },
            .rv_mv_1 => {
                if (operands.len > 0 and !(OperandRule{ .gpr16 = true, .gpr32 = true, .gpr64 = true, .mem16 = true, .mem32 = true, .mem64 = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .one = true }).match(operands[1])) return false;
            },
            .immu16 => {
                if (operands.len > 0 and !(OperandRule{ .immu16 = true }).match(operands[0])) return false;
            },
            .al_m8_es_zdi => {
                if (operands.len > 0 and !(OperandRule{ .al = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .m8_rdi = true }).match(operands[1])) return false;
            },
            .eax_m32_es_zdi => {
                if (operands.len > 0 and !(OperandRule{ .eax = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .m32_rdi = true }).match(operands[1])) return false;
            },
            .ax_m16_es_zdi => {
                if (operands.len > 0 and !(OperandRule{ .ax = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .m16_rdi = true }).match(operands[1])) return false;
            },
            .rax_m64_es_zdi => {
                if (operands.len > 0 and !(OperandRule{ .rax = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .m64_rdi = true }).match(operands[1])) return false;
            },
            .rv_mv_rv_cl => {
                if (operands.len > 0 and !(OperandRule{ .gpr16 = true, .gpr32 = true, .gpr64 = true, .mem16 = true, .mem32 = true, .mem64 = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr16 = true, .gpr32 = true, .gpr64 = true }).match(operands[1])) return false;
                if (operands[1].size() != operands[0].size()) return false;
                if (operands.len > 2 and !(OperandRule{ .cl = true }).match(operands[2])) return false;
            },
            .rv_mv_rv_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .gpr16 = true, .gpr32 = true, .gpr64 = true, .mem16 = true, .mem32 = true, .mem64 = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr16 = true, .gpr32 = true, .gpr64 = true }).match(operands[1])) return false;
                if (operands[1].size() != operands[0].size()) return false;
                if (operands.len > 2 and !(OperandRule{ .imm8 = true }).match(operands[2])) return false;
            },
            .m8_es_zdi_al => {
                if (operands.len > 0 and !(OperandRule{ .m8_rdi = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .al = true }).match(operands[1])) return false;
            },
            .m32_es_zdi_eax => {
                if (operands.len > 0 and !(OperandRule{ .m32_rdi = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .eax = true }).match(operands[1])) return false;
            },
            .m16_es_zdi_ax => {
                if (operands.len > 0 and !(OperandRule{ .m16_rdi = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .ax = true }).match(operands[1])) return false;
            },
            .m64_es_zdi_rax => {
                if (operands.len > 0 and !(OperandRule{ .m64_rdi = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .rax = true }).match(operands[1])) return false;
            },
            .eax_r32 => {
                if (operands.len > 0 and !(OperandRule{ .eax = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr32 = true }).match(operands[1])) return false;
            },
            .r32_eax => {
                if (operands.len > 0 and !(OperandRule{ .gpr32 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .eax = true }).match(operands[1])) return false;
            },
            .ax_r16 => {
                if (operands.len > 0 and !(OperandRule{ .ax = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr16 = true }).match(operands[1])) return false;
            },
            .rax_r64 => {
                if (operands.len > 0 and !(OperandRule{ .rax = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr64 = true }).match(operands[1])) return false;
            },
            .r16_ax => {
                if (operands.len > 0 and !(OperandRule{ .gpr16 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .ax = true }).match(operands[1])) return false;
            },
            .r64_rax => {
                if (operands.len > 0 and !(OperandRule{ .gpr64 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .rax = true }).match(operands[1])) return false;
            },
            .m64 => {
                if (operands.len > 0 and !(OperandRule{ .mem64 = true }).match(operands[0])) return false;
            },
            .m128 => {
                if (operands.len > 0 and !(OperandRule{ .mem128 = true }).match(operands[0])) return false;
            },
            .r32_r8_m8 => {
                if (operands.len > 0 and !(OperandRule{ .gpr32 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr8 = true, .mem8 = true }).match(operands[1])) return false;
            },
            .r64_r8_m8 => {
                if (operands.len > 0 and !(OperandRule{ .gpr64 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr8 = true, .mem8 = true }).match(operands[1])) return false;
            },
            .r64_r64_m64 => {
                if (operands.len > 0 and !(OperandRule{ .gpr64 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr64 = true, .mem64 = true }).match(operands[1])) return false;
            },
            .ry_ry_my => {
                if (operands.len > 0 and !(OperandRule{ .gpr32 = true, .gpr64 = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr32 = true, .gpr64 = true, .mem32 = true, .mem64 = true }).match(operands[1])) return false;
                if (operands[1].size() != operands[0].size()) return false;
            },
            .ry_ry_ry_my => {
                if (operands.len > 0 and !(OperandRule{ .gpr32 = true, .gpr64 = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr32 = true, .gpr64 = true }).match(operands[1])) return false;
                if (operands[1].size() != operands[0].size()) return false;
                if (operands.len > 2 and !(OperandRule{ .gpr32 = true, .gpr64 = true, .mem32 = true, .mem64 = true }).match(operands[2])) return false;
                if (operands[2].size() != operands[0].size()) return false;
            },
            .ry_ry_my_ry => {
                if (operands.len > 0 and !(OperandRule{ .gpr32 = true, .gpr64 = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr32 = true, .gpr64 = true, .mem32 = true, .mem64 = true }).match(operands[1])) return false;
                if (operands[1].size() != operands[0].size()) return false;
                if (operands.len > 2 and !(OperandRule{ .gpr32 = true, .gpr64 = true }).match(operands[2])) return false;
                if (operands[2].size() != operands[0].size()) return false;
            },
            .ry_ry_my_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .gpr32 = true, .gpr64 = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr32 = true, .gpr64 = true, .mem32 = true, .mem64 = true }).match(operands[1])) return false;
                if (operands[1].size() != operands[0].size()) return false;
                if (operands.len > 2 and !(OperandRule{ .imm8 = true }).match(operands[2])) return false;
            },
            .mv_rv => {
                if (operands.len > 0 and !(OperandRule{ .mem16 = true, .mem32 = true, .mem64 = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr16 = true, .gpr32 = true, .gpr64 = true }).match(operands[1])) return false;
                if (operands[1].size() != operands[0].size()) return false;
            },
            .m => {
                if (operands.len > 0 and !(OperandRule{ .mem = true }).match(operands[0])) return false;
            },
            .my_ry => {
                if (operands.len > 0 and !(OperandRule{ .mem32 = true, .mem64 = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr32 = true, .gpr64 = true }).match(operands[1])) return false;
                if (operands[1].size() != operands[0].size()) return false;
            },
            .ry => {
                if (operands.len > 0 and !(OperandRule{ .gpr32 = true, .gpr64 = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
            },
            .r32_r32_m16 => {
                if (operands.len > 0 and !(OperandRule{ .gpr32 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr32 = true, .mem16 = true }).match(operands[1])) return false;
            },
            .r32_m16_32 => {
                if (operands.len > 0 and !(OperandRule{ .gpr32 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .mem32 = true }).match(operands[1])) return false;
            },
            .r16_m16_16 => {
                if (operands.len > 0 and !(OperandRule{ .gpr16 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .mem16 = true }).match(operands[1])) return false;
            },
            .r64_m16_64 => {
                if (operands.len > 0 and !(OperandRule{ .gpr64 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .mem64 = true }).match(operands[1])) return false;
            },
            .r64_r32_m16 => {
                if (operands.len > 0 and !(OperandRule{ .gpr64 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr32 = true, .mem16 = true }).match(operands[1])) return false;
            },
            .r32_m16 => {
                if (operands.len > 0 and !(OperandRule{ .gpr32 = true, .mem16 = true }).match(operands[0])) return false;
            },
            .r64_m16 => {
                if (operands.len > 0 and !(OperandRule{ .gpr64 = true, .mem16 = true }).match(operands[0])) return false;
            },
            .al_dx => {
                if (operands.len > 0 and !(OperandRule{ .al = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .dx = true }).match(operands[1])) return false;
            },
            .eax_dx => {
                if (operands.len > 0 and !(OperandRule{ .eax = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .dx = true }).match(operands[1])) return false;
            },
            .eax_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .eax = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .imm8 = true }).match(operands[1])) return false;
            },
            .ax_dx => {
                if (operands.len > 0 and !(OperandRule{ .ax = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .dx = true }).match(operands[1])) return false;
            },
            .ax_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .ax = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .imm8 = true }).match(operands[1])) return false;
            },
            .m8_es_zdi_dx => {
                if (operands.len > 0 and !(OperandRule{ .m8_rdi = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .dx = true }).match(operands[1])) return false;
            },
            .m32_es_zdi_dx => {
                if (operands.len > 0 and !(OperandRule{ .m32_rdi = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .dx = true }).match(operands[1])) return false;
            },
            .m16_es_zdi_dx => {
                if (operands.len > 0 and !(OperandRule{ .m16_rdi = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .dx = true }).match(operands[1])) return false;
            },
            .dx_al => {
                if (operands.len > 0 and !(OperandRule{ .dx = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .al = true }).match(operands[1])) return false;
            },
            .dx_eax => {
                if (operands.len > 0 and !(OperandRule{ .dx = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .eax = true }).match(operands[1])) return false;
            },
            .imm8_al => {
                if (operands.len > 0 and !(OperandRule{ .imm8 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .al = true }).match(operands[1])) return false;
            },
            .imm8_eax => {
                if (operands.len > 0 and !(OperandRule{ .imm8 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .eax = true }).match(operands[1])) return false;
            },
            .dx_ax => {
                if (operands.len > 0 and !(OperandRule{ .dx = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .ax = true }).match(operands[1])) return false;
            },
            .imm8_ax => {
                if (operands.len > 0 and !(OperandRule{ .imm8 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .ax = true }).match(operands[1])) return false;
            },
            .dx_m8_ds_zsi => {
                if (operands.len > 0 and !(OperandRule{ .dx = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .m8_rsi = true }).match(operands[1])) return false;
            },
            .dx_m32_ds_zsi => {
                if (operands.len > 0 and !(OperandRule{ .dx = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .m32_rsi = true }).match(operands[1])) return false;
            },
            .dx_m16_ds_zsi => {
                if (operands.len > 0 and !(OperandRule{ .dx = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .m16_rsi = true }).match(operands[1])) return false;
            },
            .r64_m128 => {
                if (operands.len > 0 and !(OperandRule{ .gpr64 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .mem128 = true }).match(operands[1])) return false;
            },
            .m32_fp => {
                if (operands.len > 0 and !(OperandRule{ .mem32 = true }).match(operands[0])) return false;
            },
            .m64_fp => {
                if (operands.len > 0 and !(OperandRule{ .mem64 = true }).match(operands[0])) return false;
            },
            .st0_sti => {
                if (operands.len > 0 and !(OperandRule{ .st0 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .sti = true }).match(operands[1])) return false;
            },
            .sti_st0 => {
                if (operands.len > 0 and !(OperandRule{ .sti = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .st0 = true }).match(operands[1])) return false;
            },
            .sti => {
                if (operands.len > 0 and !(OperandRule{ .sti = true }).match(operands[0])) return false;
            },
            .m80_dec => {
                if (operands.len > 0 and !(OperandRule{ .mem80 = true }).match(operands[0])) return false;
            },
            .m80_bcd => {
                if (operands.len > 0 and !(OperandRule{ .mem80 = true }).match(operands[0])) return false;
            },
            .m16_int => {
                if (operands.len > 0 and !(OperandRule{ .mem16 = true }).match(operands[0])) return false;
            },
            .m32_int => {
                if (operands.len > 0 and !(OperandRule{ .mem32 = true }).match(operands[0])) return false;
            },
            .m64_int => {
                if (operands.len > 0 and !(OperandRule{ .mem64 = true }).match(operands[0])) return false;
            },
            .m80_fp => {
                if (operands.len > 0 and !(OperandRule{ .mem80 = true }).match(operands[0])) return false;
            },
            .m16 => {
                if (operands.len > 0 and !(OperandRule{ .mem16 = true }).match(operands[0])) return false;
            },
            .ax => {
                if (operands.len > 0 and !(OperandRule{ .ax = true }).match(operands[0])) return false;
            },
            .mm_xmm_m128 => {
                if (operands.len > 0 and !(OperandRule{ .mm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true, .mem128 = true }).match(operands[1])) return false;
            },
            .xmm_mm_m64 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .mm = true, .mem64 = true }).match(operands[1])) return false;
            },
            .mm_xmm_m64 => {
                if (operands.len > 0 and !(OperandRule{ .mm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true, .mem64 = true }).match(operands[1])) return false;
            },
            .mm_mm => {
                if (operands.len > 0 and !(OperandRule{ .mm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .mm = true }).match(operands[1])) return false;
            },
            .mm_r32_m32 => {
                if (operands.len > 0 and !(OperandRule{ .mm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr32 = true, .mem32 = true }).match(operands[1])) return false;
            },
            .r32_m32_mm => {
                if (operands.len > 0 and !(OperandRule{ .gpr32 = true, .mem32 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .mm = true }).match(operands[1])) return false;
            },
            .r32_m32_xmm => {
                if (operands.len > 0 and !(OperandRule{ .gpr32 = true, .mem32 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
            },
            .xmm_r32_m32 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr32 = true, .mem32 = true }).match(operands[1])) return false;
            },
            .mm_xmm => {
                if (operands.len > 0 and !(OperandRule{ .mm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
            },
            .m64_mm => {
                if (operands.len > 0 and !(OperandRule{ .mem64 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .mm = true }).match(operands[1])) return false;
            },
            .mm_mm_m64 => {
                if (operands.len > 0 and !(OperandRule{ .mm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .mm = true, .mem64 = true }).match(operands[1])) return false;
            },
            .mm_m64_mm => {
                if (operands.len > 0 and !(OperandRule{ .mm = true, .mem64 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .mm = true }).match(operands[1])) return false;
            },
            .mm_r64_m64 => {
                if (operands.len > 0 and !(OperandRule{ .mm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr64 = true, .mem64 = true }).match(operands[1])) return false;
            },
            .r64_m64_mm => {
                if (operands.len > 0 and !(OperandRule{ .gpr64 = true, .mem64 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .mm = true }).match(operands[1])) return false;
            },
            .xmm_xmm_m64 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true, .mem64 = true }).match(operands[1])) return false;
            },
            .xmm_m64_xmm => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true, .mem64 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
            },
            .r64_m64_xmm => {
                if (operands.len > 0 and !(OperandRule{ .gpr64 = true, .mem64 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
            },
            .xmm_r64_m64 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr64 = true, .mem64 = true }).match(operands[1])) return false;
            },
            .xmm_mm => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .mm = true }).match(operands[1])) return false;
            },
            .xmm_xmm_m128 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .mem128 = true }).match(operands[2])) return false;
            },
            .mm_mm_m64_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .mm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .mm = true, .mem64 = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .imm8 = true }).match(operands[2])) return false;
            },
            .xmm_xmm_m128_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true, .mem128 = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .imm8 = true }).match(operands[2])) return false;
            },
            .r32_mm_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .gpr32 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .mm = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .imm8 = true }).match(operands[2])) return false;
            },
            .r32_xmm_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .gpr32 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .imm8 = true }).match(operands[2])) return false;
            },
            .r32_m16_xmm_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .gpr32 = true, .mem16 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .imm8 = true }).match(operands[2])) return false;
            },
            .mm_r32_m16_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .mm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr32 = true, .mem16 = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .imm8 = true }).match(operands[2])) return false;
            },
            .xmm_r32_m16_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr32 = true, .mem16 = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .imm8 = true }).match(operands[2])) return false;
            },
            .r32_mm => {
                if (operands.len > 0 and !(OperandRule{ .gpr32 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .mm = true }).match(operands[1])) return false;
            },
            .r32_xmm => {
                if (operands.len > 0 and !(OperandRule{ .gpr32 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
            },
            .mm_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .mm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .imm8 = true }).match(operands[1])) return false;
            },
            .xmm_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .imm8 = true }).match(operands[1])) return false;
            },
            .mm_mm_m32 => {
                if (operands.len > 0 and !(OperandRule{ .mm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .mm = true, .mem32 = true }).match(operands[1])) return false;
            },
            .m32 => {
                if (operands.len > 0 and !(OperandRule{ .mem32 = true }).match(operands[0])) return false;
            },
            .xmm_xmm_m32 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true, .mem32 = true }).match(operands[1])) return false;
            },
            .xmm_xmm_m32_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true, .mem32 = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .imm8 = true }).match(operands[2])) return false;
            },
            .xmm_ry_my => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr32 = true, .gpr64 = true, .mem32 = true, .mem64 = true }).match(operands[1])) return false;
                if (operands[1].size() != operands[1].size()) return false;
            },
            .ry_xmm_m32 => {
                if (operands.len > 0 and !(OperandRule{ .gpr32 = true, .gpr64 = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true, .mem32 = true }).match(operands[1])) return false;
            },
            .xmm_m128_xmm => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true, .mem128 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
            },
            .xmm_xmm => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
            },
            .m64_xmm => {
                if (operands.len > 0 and !(OperandRule{ .mem64 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
            },
            .xmm_m64 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .mem64 = true }).match(operands[1])) return false;
            },
            .m128_xmm => {
                if (operands.len > 0 and !(OperandRule{ .mem128 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
            },
            .xmm_m32 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .mem32 = true }).match(operands[1])) return false;
            },
            .m32_xmm => {
                if (operands.len > 0 and !(OperandRule{ .mem32 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
            },
            .xmm_xmm_m64_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true, .mem64 = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .imm8 = true }).match(operands[2])) return false;
            },
            .ry_xmm_m64 => {
                if (operands.len > 0 and !(OperandRule{ .gpr32 = true, .gpr64 = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true, .mem64 = true }).match(operands[1])) return false;
            },
            .xmm_m128 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .mem128 = true }).match(operands[1])) return false;
            },
            .r32_m32_xmm_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .gpr32 = true, .mem32 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .imm8 = true }).match(operands[2])) return false;
            },
            .r32_m8_xmm_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .gpr32 = true, .mem8 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .imm8 = true }).match(operands[2])) return false;
            },
            .r64_m64_xmm_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .gpr64 = true, .mem64 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .imm8 = true }).match(operands[2])) return false;
            },
            .xmm_r32_m8_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr32 = true, .mem8 = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .imm8 = true }).match(operands[2])) return false;
            },
            .xmm_r32_m32_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr32 = true, .mem32 = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .imm8 = true }).match(operands[2])) return false;
            },
            .xmm_r64_m64_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .gpr64 = true, .mem64 = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .imm8 = true }).match(operands[2])) return false;
            },
            .xmm_xmm_m16 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true, .mem16 = true }).match(operands[1])) return false;
            },
            .xy_xy_xy_mxy => {
                if (operands.len > 0 and !(OperandRule{ .ymm = true, .xmm = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .ymm = true, .xmm = true }).match(operands[1])) return false;
                if (operands[1].size() != operands[0].size()) return false;
                if (operands.len > 2 and !(OperandRule{ .ymm = true, .xmm = true, .mem128 = true, .mem256 = true }).match(operands[2])) return false;
                if (operands[2].size() != operands[0].size()) return false;
            },
            .xmm_xmm_xmm_m64 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .xmm = true, .mem64 = true }).match(operands[2])) return false;
            },
            .xmm_xmm_xmm_m32 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .xmm = true, .mem32 = true }).match(operands[2])) return false;
            },
            .xy_xy_xy_mxy_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .ymm = true, .xmm = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .ymm = true, .xmm = true }).match(operands[1])) return false;
                if (operands[1].size() != operands[0].size()) return false;
                if (operands.len > 2 and !(OperandRule{ .ymm = true, .xmm = true, .mem128 = true, .mem256 = true }).match(operands[2])) return false;
                if (operands[2].size() != operands[0].size()) return false;
                if (operands.len > 3 and !(OperandRule{ .imm8 = true }).match(operands[3])) return false;
            },
            .ymm_m128 => {
                if (operands.len > 0 and !(OperandRule{ .ymm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .mem128 = true }).match(operands[1])) return false;
            },
            .ymm_m64 => {
                if (operands.len > 0 and !(OperandRule{ .ymm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .mem64 = true }).match(operands[1])) return false;
            },
            .ymm_xmm => {
                if (operands.len > 0 and !(OperandRule{ .ymm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
            },
            .xy_m32 => {
                if (operands.len > 0 and !(OperandRule{ .ymm = true, .xmm = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .mem32 = true }).match(operands[1])) return false;
            },
            .xmm_xmm_xmm_m64_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .xmm = true, .mem64 = true }).match(operands[2])) return false;
                if (operands.len > 3 and !(OperandRule{ .imm8 = true }).match(operands[3])) return false;
            },
            .xmm_xmm_xmm_m32_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .xmm = true, .mem32 = true }).match(operands[2])) return false;
                if (operands.len > 3 and !(OperandRule{ .imm8 = true }).match(operands[3])) return false;
            },
            .ymm_xmm_m128 => {
                if (operands.len > 0 and !(OperandRule{ .ymm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true, .mem128 = true }).match(operands[1])) return false;
            },
            .ymm_ymm_m256 => {
                if (operands.len > 0 and !(OperandRule{ .ymm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .ymm = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .mem256 = true }).match(operands[2])) return false;
            },
            .xmm_ymm_m256 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .ymm = true, .mem256 = true }).match(operands[1])) return false;
            },
            .xmm_xmm_ry_my => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .gpr32 = true, .gpr64 = true, .mem32 = true, .mem64 = true }).match(operands[2])) return false;
                if (operands[2].size() != operands[2].size()) return false;
            },
            .xmm_xmm_xmm_m128 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .xmm = true, .mem128 = true }).match(operands[2])) return false;
            },
            .ymm_ymm_ymm_m256 => {
                if (operands.len > 0 and !(OperandRule{ .ymm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .ymm = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .ymm = true, .mem256 = true }).match(operands[2])) return false;
            },
            .xmm_xmm_xmm_m128_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .xmm = true, .mem128 = true }).match(operands[2])) return false;
                if (operands.len > 3 and !(OperandRule{ .imm8 = true }).match(operands[3])) return false;
            },
            .xmm_m128_ymm_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true, .mem128 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .ymm = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .imm8 = true }).match(operands[2])) return false;
            },
            .ymm_ymm_xmm_m128_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .ymm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .ymm = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .xmm = true, .mem128 = true }).match(operands[2])) return false;
                if (operands.len > 3 and !(OperandRule{ .imm8 = true }).match(operands[3])) return false;
            },
            .xy_mxy => {
                if (operands.len > 0 and !(OperandRule{ .ymm = true, .xmm = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .mem128 = true, .mem256 = true }).match(operands[1])) return false;
                if (operands[1].size() != operands[0].size()) return false;
            },
            .mxy_xy_xy => {
                if (operands.len > 0 and !(OperandRule{ .mem128 = true, .mem256 = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .ymm = true, .xmm = true }).match(operands[1])) return false;
                if (operands[1].size() != operands[0].size()) return false;
                if (operands.len > 2 and !(OperandRule{ .ymm = true, .xmm = true }).match(operands[2])) return false;
                if (operands[2].size() != operands[0].size()) return false;
            },
            .xy_xy_mxy => {
                if (operands.len > 0 and !(OperandRule{ .ymm = true, .xmm = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .ymm = true, .xmm = true, .mem128 = true, .mem256 = true }).match(operands[1])) return false;
                if (operands[1].size() != operands[0].size()) return false;
            },
            .xy_mxy_xy => {
                if (operands.len > 0 and !(OperandRule{ .ymm = true, .xmm = true, .mem128 = true, .mem256 = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .ymm = true, .xmm = true }).match(operands[1])) return false;
                if (operands[1].size() != operands[0].size()) return false;
            },
            .xmm_xmm_xmm => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .xmm = true }).match(operands[2])) return false;
            },
            .r32_ymm => {
                if (operands.len > 0 and !(OperandRule{ .gpr32 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .ymm = true }).match(operands[1])) return false;
            },
            .mxy_xy => {
                if (operands.len > 0 and !(OperandRule{ .mem128 = true, .mem256 = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .ymm = true, .xmm = true }).match(operands[1])) return false;
                if (operands[1].size() != operands[0].size()) return false;
            },
            .ymm_m256 => {
                if (operands.len > 0 and !(OperandRule{ .ymm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .mem256 = true }).match(operands[1])) return false;
            },
            .ymm_ymm_ymm_m256_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .ymm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .ymm = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .ymm = true, .mem256 = true }).match(operands[2])) return false;
                if (operands.len > 3 and !(OperandRule{ .imm8 = true }).match(operands[3])) return false;
            },
            .ymm_ymm_m256_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .ymm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .ymm = true, .mem256 = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .imm8 = true }).match(operands[2])) return false;
            },
            .xmm_xmm_r32_m8_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .gpr32 = true, .mem8 = true }).match(operands[2])) return false;
                if (operands.len > 3 and !(OperandRule{ .imm8 = true }).match(operands[3])) return false;
            },
            .xmm_xmm_r32_m32_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .gpr32 = true, .mem32 = true }).match(operands[2])) return false;
                if (operands.len > 3 and !(OperandRule{ .imm8 = true }).match(operands[3])) return false;
            },
            .xmm_xmm_r64_m64_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .gpr64 = true, .mem64 = true }).match(operands[2])) return false;
                if (operands.len > 3 and !(OperandRule{ .imm8 = true }).match(operands[3])) return false;
            },
            .xmm_xmm_r32_m16_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .gpr32 = true, .mem16 = true }).match(operands[2])) return false;
                if (operands.len > 3 and !(OperandRule{ .imm8 = true }).match(operands[3])) return false;
            },
            .ymm_xmm_m64 => {
                if (operands.len > 0 and !(OperandRule{ .ymm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true, .mem64 = true }).match(operands[1])) return false;
            },
            .ymm_xmm_m32 => {
                if (operands.len > 0 and !(OperandRule{ .ymm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true, .mem32 = true }).match(operands[1])) return false;
            },
            .ymm_ymm_xmm_m128 => {
                if (operands.len > 0 and !(OperandRule{ .ymm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .ymm = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .xmm = true, .mem128 = true }).match(operands[2])) return false;
            },
            .xmm_xmm_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .imm8 = true }).match(operands[2])) return false;
            },
            .ymm_ymm_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .ymm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .ymm = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .imm8 = true }).match(operands[2])) return false;
            },
            .xy_xy_mxy_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .ymm = true, .xmm = true }).match(operands[0])) return false;
                if (operands[0].size() != operands[0].size()) return false;
                if (operands.len > 1 and !(OperandRule{ .ymm = true, .xmm = true, .mem128 = true, .mem256 = true }).match(operands[1])) return false;
                if (operands[1].size() != operands[0].size()) return false;
                if (operands.len > 2 and !(OperandRule{ .imm8 = true }).match(operands[2])) return false;
            },
            .xmm_vm32x_xmm => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .vmx = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .xmm = true }).match(operands[2])) return false;
            },
            .ymm_vm32x_ymm => {
                if (operands.len > 0 and !(OperandRule{ .ymm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .vmx = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .ymm = true }).match(operands[2])) return false;
            },
            .ymm_vm32y_ymm => {
                if (operands.len > 0 and !(OperandRule{ .ymm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .vmy = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .ymm = true }).match(operands[2])) return false;
            },
            .xmm_vm64x_xmm => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .vmx = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .xmm = true }).match(operands[2])) return false;
            },
            .ymm_vm64y_ymm => {
                if (operands.len > 0 and !(OperandRule{ .ymm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .vmy = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .ymm = true }).match(operands[2])) return false;
            },
            .xmm_vm64y_xmm => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .vmy = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .xmm = true }).match(operands[2])) return false;
            },
            .xmm_xmm_m8 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true, .mem8 = true }).match(operands[1])) return false;
            },
            .ymm_xmm_m8 => {
                if (operands.len > 0 and !(OperandRule{ .ymm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true, .mem8 = true }).match(operands[1])) return false;
            },
            .ymm_xmm_m16 => {
                if (operands.len > 0 and !(OperandRule{ .ymm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true, .mem16 = true }).match(operands[1])) return false;
            },
            .m128_xmm_xmm => {
                if (operands.len > 0 and !(OperandRule{ .mem128 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .xmm = true }).match(operands[2])) return false;
            },
            .m256_ymm_ymm => {
                if (operands.len > 0 and !(OperandRule{ .mem256 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .ymm = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .ymm = true }).match(operands[2])) return false;
            },
            .xmm_m64_xmm_imm8 => {
                if (operands.len > 0 and !(OperandRule{ .xmm = true, .mem64 = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .xmm = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .imm8 = true }).match(operands[2])) return false;
            },
            .ymm_ymm => {
                if (operands.len > 0 and !(OperandRule{ .ymm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .ymm = true }).match(operands[1])) return false;
            },
            .ymm_ymm_xmm => {
                if (operands.len > 0 and !(OperandRule{ .ymm = true }).match(operands[0])) return false;
                if (operands.len > 1 and !(OperandRule{ .ymm = true }).match(operands[1])) return false;
                if (operands.len > 2 and !(OperandRule{ .xmm = true }).match(operands[2])) return false;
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
        .al_imm8,
        .r8_m8_r8,
        .rv_mv_rv,
        .r8_r8_m8,
        .rv_rv_mv,
        .r8_m8_imm8,
        .rv_mv_imms8,
        .axv_immv,
        .rv_mv_immv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x14},    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{0x10},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x11},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x12},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x13},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x80},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
            .imm1 = 1,    
            .options = .{    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x83},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x15},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, }},    
            },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x81},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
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
        .al_imm8,
        .r8_m8_r8,
        .rv_mv_rv,
        .r8_r8_m8,
        .rv_rv_mv,
        .r8_m8_imm8,
        .rv_mv_imms8,
        .axv_immv,
        .rv_mv_immv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x04},    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{0x00},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x01},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x02},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x03},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x80},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
            .imm1 = 1,    
            .options = .{    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x83},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x05},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, }},    
            },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x81},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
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
        .r8_m8_r8,
        .rv_mv_rv,
        .r8_r8_m8,
        .rv_rv_mv,
        .r8_m8_imm8,
        .rv_mv_imms8,
        .ax_imm16,
        .eax_imm32,
        .rax_immu32,
        .r16_m16_imm16,
        .rax_imms32,
        .r32_m32_imm32,
        .r64_immu32,
        .r64_m64_imms32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x24},    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{0x20},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x21},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x22},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x23},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x80},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
            .imm1 = 1,    
            .options = .{    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x83},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
            },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
        .{    
            .opcode = &.{0x25},    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{0x25},    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .g,    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x25},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, }},    
            },    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{0x81},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
            .imm1 = 1,    
            .options = .{    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x81},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
            .imm1 = 1,    
            .options = .{    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x81},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
            .imm1 = 1,    
            .options = .{    
                .lock = .explicit,    
            },    
        },
    },
};
pub const bsf: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .rv_rv_mv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xBC},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const bsr: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .rv_rv_mv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xBD},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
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
            .opcode = &.{0x0F,0xC8},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .b = 0, }},    
            },    
            .operandEncoding = .{.opemm = 0},    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const bt: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .rv_mv_rv,
        .rv_mv_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xA3},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x0F,0xBA},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const btc: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .rv_mv_rv,
        .rv_mv_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xBB},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x0F,0xBA},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}} },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
        },
    },
};
pub const btr: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .rv_mv_rv,
        .rv_mv_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xB3},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x0F,0xBA},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}} },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
        },
    },
};
pub const bts: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .rv_mv_rv,
        .rv_mv_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xAB},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x0F,0xBA},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}} },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
        },
    },
};
pub const call: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .r64_m64,
        .rel32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xFF},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0xE8},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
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
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
            },    
            .options = .{    
                .operand_on_16 = .g,    
            },    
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
            .opcode = &.{0x98},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, }},    
            },    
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
        .r8_m8_r8,
        .rv_mv_rv,
        .r8_r8_m8,
        .rv_rv_mv,
        .al_imm8,
        .r8_m8_imm8,
        .rv_mv_imms8,
        .axv_immv,
        .rv_mv_immv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x38},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
        .{    
            .opcode = &.{0x39},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x3A},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x3B},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x3C},    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{0x80},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}} },    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{0x83},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}} },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x3D},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, }},    
            },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x81},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}} },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const cmps: Instruction = .{
    .operands = &.{
        2,
        2,
        2,
        2,
    },
    .rules = &.{
        .m8_ds_zsi_m8_es_zdi,
        .m32_ds_zsi_m32_es_zdi,
        .m16_ds_zsi_m16_es_zdi,
        .m64_ds_zsi_m64_es_zdi,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xA6},    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0xA7},    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
            },    
            .options = .{    
                .operand_on_16 = .g,    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0xA7},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, }},    
            },    
            .options = .{    
                .rep = true,    
            },    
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
            .opcode = &.{0x99},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, }},    
            },    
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
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
            },    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
    },
};
pub const dec: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .r8_m8,
        .rv_mv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xFE},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}} },    
            .options = .{    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0xFF},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
        },
    },
};
pub const div: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .r8_m8,
        .rv_mv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xF6},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}} },    
        },
        .{    
            .opcode = &.{0xF7},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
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
            .opcode = &.{0xC8},    
            .imm1 = 0,    
            .imm2 = 1,    
        },
    },
};
pub const idiv: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .r8_m8,
        .rv_mv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xF6},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}} },    
        },
        .{    
            .opcode = &.{0xF7},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const imul: Instruction = .{
    .operands = &.{
        1,
        1,
        2,
        3,
        3,
    },
    .rules = &.{
        .r8_m8,
        .rv_mv,
        .rv_rv_mv,
        .rv_rv_mv_imms8,
        .rv_rv_mv_immv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xF6},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}} },    
        },
        .{    
            .opcode = &.{0xF7},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x0F,0xAF},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x6B},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x69},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const inc: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .r8_m8,
        .rv_mv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xFE},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
            .options = .{    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0xFF},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
        },
    },
};
pub const iret: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
            },    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
    },
};
pub const iretd: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xCF},    
        },
    },
};
pub const iretq: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xCF},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, }},    
            },    
        },
    },
};
pub const jb: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .rel8,
        .rel32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x72},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0x0F,0x82},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
    },
};
pub const jbe: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .rel8,
        .rel32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x76},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0x0F,0x86},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
    },
};
pub const jl: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .rel8,
        .rel32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x7C},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0x0F,0x8C},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
    },
};
pub const jle: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .rel8,
        .rel32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x7E},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0x0F,0x8E},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
    },
};
pub const jnb: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .rel8,
        .rel32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x73},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0x0F,0x83},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
    },
};
pub const jnbe: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .rel8,
        .rel32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x77},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0x0F,0x87},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
    },
};
pub const jnl: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .rel8,
        .rel32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x7D},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0x0F,0x8D},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
    },
};
pub const jnle: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .rel8,
        .rel32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x7F},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0x0F,0x8F},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
    },
};
pub const jno: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .rel8,
        .rel32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x71},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0x0F,0x81},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
    },
};
pub const jnp: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .rel8,
        .rel32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x7B},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0x0F,0x8B},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
    },
};
pub const jns: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .rel8,
        .rel32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x79},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0x0F,0x89},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
    },
};
pub const jnz: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .rel8,
        .rel32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x75},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0x0F,0x85},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
    },
};
pub const jo: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .rel8,
        .rel32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x70},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0x0F,0x80},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
    },
};
pub const jp: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .rel8,
        .rel32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x7A},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0x0F,0x8A},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
    },
};
pub const js: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .rel8,
        .rel32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x78},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0x0F,0x88},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
    },
};
pub const jz: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .rel8,
        .rel32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x74},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0x0F,0x84},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
    },
};
pub const jecxz: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .rel8,
        .rel8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xE3},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0x67,0xE3},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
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
        .rel8,
        .r64_m64,
        .rel32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xEB},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0xFF},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0xE9},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
    },
};
pub const lcall: Instruction = .{
    .operands = &.{
        1,
        1,
        1,
    },
    .rules = &.{
        .m16_32,
        .m16_16,
        .m16_64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xFF},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}} },    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}} },    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
        .{    
            .opcode = &.{0xFF},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}} },    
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
        .r32_m,
        .r16_m,
        .r64_m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x8D},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x67,0x8D},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x8D},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0xC9},    
        },
    },
};
pub const ljmp: Instruction = .{
    .operands = &.{
        1,
        1,
        1,
    },
    .rules = &.{
        .m16_32,
        .m16_16,
        .m16_64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xFF},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}} },    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}} },    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
        .{    
            .opcode = &.{0xFF},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}} },    
        },
    },
};
pub const lods: Instruction = .{
    .operands = &.{
        2,
        2,
        2,
        2,
    },
    .rules = &.{
        .al_m8_ds_zsi,
        .eax_m32_ds_zsi,
        .ax_m16_ds_zsi,
        .rax_m64_ds_zsi,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xAC},    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0xAD},    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
            },    
            .options = .{    
                .operand_on_16 = .g,    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0xAD},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, }},    
            },    
            .options = .{    
                .rep = true,    
            },    
        },
    },
};
pub const loop: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .rel8,
        .rel8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xE2},    
            .imm1 = 0,    
        },
        .{    
            .opcode = &.{0x67,0xE2},    
            .imm1 = 0,    
        },
    },
};
pub const loope: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .rel8,
        .rel8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xE1},    
            .imm1 = 0,    
        },
        .{    
            .opcode = &.{0x67,0xE1},    
            .imm1 = 0,    
        },
    },
};
pub const loopne: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .rel8,
        .rel8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xE0},    
            .imm1 = 0,    
        },
        .{    
            .opcode = &.{0x67,0xE0},    
            .imm1 = 0,    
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
        2,
        2,
        2,
        2,
    },
    .rules = &.{
        .r8_m8_r8,
        .rv_mv_rv,
        .r8_r8_m8,
        .rv_rv_mv,
        .r8_imm8,
        .r32_m16_sreg,
        .r64_m16_sreg,
        .sreg_r32_m16,
        .sreg_r64_m16,
        .r8_m8_imm8,
        .r16_m16_sreg,
        .sreg_r16_m16,
        .r64_creg,
        .creg_r64,
        .r64_dreg,
        .dreg_r64,
        .r16_imm16,
        .r32_imm32,
        .rv_mv_immv,
        .al_m8_abs,
        .eax_m32_abs,
        .m8_abs_al,
        .m32_abs_eax,
        .r64_imm64,
        .ax_m16_abs,
        .rax_m64_abs,
        .m16_abs_ax,
        .m64_abs_rax,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x88},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
        .{    
            .opcode = &.{0x89},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x8A},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x8B},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0xB0},    
            .prefix = .{    
                .prefix = .{.rex = .{.b = 0, }},    
            },    
            .operandEncoding = .{.opemm = 0},    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{0x8C},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x8C},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x8E},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 1}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 1},    
            },    
        },
        .{    
            .opcode = &.{0x8E},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 1}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 1},    
            },    
        },
        .{    
            .opcode = &.{0xC6},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
        .{    
            .opcode = &.{0x0F,0x20},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
        .{    
            .opcode = &.{0x0F,0x22},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x21},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
        .{    
            .opcode = &.{0x0F,0x23},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.b = 0, }},    
            },    
            .operandEncoding = .{.opemm = 0},    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
        .{    
            .opcode = &.{0xB8},    
            .prefix = .{    
                .prefix = .{.rex = .{.b = 0, }},    
            },    
            .operandEncoding = .{.opemm = 0},    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{0xC7},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0xA0},    
            .operandEncoding = .{.moffs = 1},    
        },
        .{    
            .opcode = &.{0xA1},    
            .operandEncoding = .{.moffs = 1},    
        },
        .{    
            .opcode = &.{0xA2},    
            .operandEncoding = .{.moffs = 0},    
        },
        .{    
            .opcode = &.{0xA3},    
            .operandEncoding = .{.moffs = 0},    
        },
        .{    
            .opcode = &.{0xB8},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, .b = 0, }},    
            },    
            .operandEncoding = .{.opemm = 0},    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
            },    
            .operandEncoding = .{.moffs = 1},    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
        .{    
            .opcode = &.{0xA1},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, }},    
            },    
            .operandEncoding = .{.moffs = 1},    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
            },    
            .operandEncoding = .{.moffs = 0},    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
        .{    
            .opcode = &.{0xA3},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, }},    
            },    
            .operandEncoding = .{.moffs = 0},    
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
        .al_m8_abs,
        .eax_m32_abs,
        .m8_abs_al,
        .m32_abs_eax,
        .r64_imm64,
        .ax_m16_abs,
        .rax_m64_abs,
        .m16_abs_ax,
        .m64_abs_rax,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xA0},    
            .operandEncoding = .{.moffs = 1},    
        },
        .{    
            .opcode = &.{0xA1},    
            .operandEncoding = .{.moffs = 1},    
        },
        .{    
            .opcode = &.{0xA2},    
            .operandEncoding = .{.moffs = 0},    
        },
        .{    
            .opcode = &.{0xA3},    
            .operandEncoding = .{.moffs = 0},    
        },
        .{    
            .opcode = &.{0xB8},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, .b = 0, }},    
            },    
            .operandEncoding = .{.opemm = 0},    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
            },    
            .operandEncoding = .{.moffs = 1},    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
        .{    
            .opcode = &.{0xA1},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, }},    
            },    
            .operandEncoding = .{.moffs = 1},    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
            },    
            .operandEncoding = .{.moffs = 0},    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
        .{    
            .opcode = &.{0xA3},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, }},    
            },    
            .operandEncoding = .{.moffs = 0},    
        },
    },
};
pub const movs: Instruction = .{
    .operands = &.{
        2,
        2,
        2,
        2,
    },
    .rules = &.{
        .m8_es_zdi_m8_ds_zsi,
        .m32_es_zdi_m32_ds_zsi,
        .m16_es_zdi_m16_ds_zsi,
        .m64_es_zdi_m64_ds_zsi,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xA4},    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0xA5},    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
            },    
            .options = .{    
                .operand_on_16 = .g,    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0xA5},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, }},    
            },    
            .options = .{    
                .rep = true,    
            },    
        },
    },
};
pub const movsx: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .rv_r8_m8,
        .ry_r16_m16,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xBE},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x0F,0xBF},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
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
        .r32_r32_m32,
        .r16_r16_m16,
        .r64_r32_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x63},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
        .{    
            .opcode = &.{0x63},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
        .rv_r8_m8,
        .r32_r16_m16,
        .r64_r16_m16,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xB6},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x0F,0xB7},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xB7},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const mul: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .r8_m8,
        .rv_mv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xF6},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
        },
        .{    
            .opcode = &.{0xF7},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const neg: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .r8_m8,
        .rv_mv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xF6},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}} },    
            .options = .{    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0xF7},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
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
        .rv_mv,
        .rv_mv_rv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x90},    
        },
        .{    
            .opcode = &.{0x0F,0x1F},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x0F,0x1F},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const not: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .r8_m8,
        .rv_mv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xF6},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
            .options = .{    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0xF7},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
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
        .al_imm8,
        .r8_m8_r8,
        .rv_mv_rv,
        .r8_r8_m8,
        .rv_rv_mv,
        .r8_m8_imm8,
        .rv_mv_imms8,
        .axv_immv,
        .rv_mv_immv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0C},    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{0x08},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x09},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x0A},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0B},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x80},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}} },    
            .imm1 = 1,    
            .options = .{    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x83},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}} },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x0D},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, }},    
            },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x81},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}} },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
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
        .r64,
        .r64_m64,
        .r16,
        .fs,
        .gs,
        .r16_m16,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x58},    
            .prefix = .{    
                .prefix = .{.rex = .{.b = 0, }},    
            },    
            .operandEncoding = .{.opemm = 0},    
        },
        .{    
            .opcode = &.{0x8F},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.b = 0, }},    
            },    
            .operandEncoding = .{.opemm = 0},    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
        .{    
            .opcode = &.{0x0F,0xA1},    
        },
        .{    
            .opcode = &.{0x0F,0xA9},    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
    },
};
pub const popf: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
            },    
            .options = .{    
                .operand_on_16 = .g,    
            },    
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
        .r64,
        .r64_m64,
        .r16,
        .fs,
        .gs,
        .imm8,
        .r16_m16,
        .imm16,
        .imms32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x50},    
            .prefix = .{    
                .prefix = .{.rex = .{.b = 0, }},    
            },    
            .operandEncoding = .{.opemm = 0},    
        },
        .{    
            .opcode = &.{0xFF},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}} },    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.b = 0, }},    
            },    
            .operandEncoding = .{.opemm = 0},    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
        .{    
            .opcode = &.{0x0F,0xA0},    
        },
        .{    
            .opcode = &.{0x0F,0xA8},    
        },
        .{    
            .opcode = &.{0x6A},    
            .imm1 = 0,    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}} },    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
            },    
            .imm1 = 0,    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
        .{    
            .opcode = &.{0x68},    
            .imm1 = 0,    
        },
    },
};
pub const pushf: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
            },    
            .options = .{    
                .operand_on_16 = .g,    
            },    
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
            .opcode = &.{0x9C},    
        },
    },
};
pub const pushw: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .imm16,
    },
    .encodings = &.{
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
            },    
            .imm1 = 0,    
            .options = .{    
                .operand_on_16 = .g,    
            },    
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
        .r8_m8_cl,
        .rv_mv_cl,
        .r8_m8_1,
        .rv_mv_1,
        .r8_m8_imm8,
        .rv_mv_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD2},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
        },
        .{    
            .opcode = &.{0xD3},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0xD0},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
        },
        .{    
            .opcode = &.{0xD1},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0xC0},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{0xC1},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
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
        .r8_m8_cl,
        .rv_mv_cl,
        .r8_m8_1,
        .rv_mv_1,
        .r8_m8_imm8,
        .rv_mv_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD2},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}} },    
        },
        .{    
            .opcode = &.{0xD3},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0xD0},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}} },    
        },
        .{    
            .opcode = &.{0xD1},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0xC0},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}} },    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{0xC1},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}} },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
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
            .opcode = &.{0xC3},    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0xC2},    
            .imm1 = 0,    
            .options = .{    
                .rep = true,    
            },    
        },
    },
};
pub const retf: Instruction = .{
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
            .opcode = &.{0xCB},    
        },
        .{    
            .opcode = &.{0xCA},    
            .imm1 = 0,    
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
        .r8_m8_cl,
        .rv_mv_cl,
        .r8_m8_1,
        .rv_mv_1,
        .r8_m8_imm8,
        .rv_mv_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD2},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
        },
        .{    
            .opcode = &.{0xD3},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0xD0},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
        },
        .{    
            .opcode = &.{0xD1},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0xC0},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{0xC1},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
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
        .r8_m8_cl,
        .rv_mv_cl,
        .r8_m8_1,
        .rv_mv_1,
        .r8_m8_imm8,
        .rv_mv_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD2},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}} },    
        },
        .{    
            .opcode = &.{0xD3},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0xD0},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}} },    
        },
        .{    
            .opcode = &.{0xD1},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0xC0},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}} },    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{0xC1},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}} },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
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
        .r8_m8_cl,
        .rv_mv_cl,
        .r8_m8_1,
        .rv_mv_1,
        .r8_m8_imm8,
        .rv_mv_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD2},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}} },    
        },
        .{    
            .opcode = &.{0xD3},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0xD0},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}} },    
        },
        .{    
            .opcode = &.{0xD1},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0xC0},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}} },    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{0xC1},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}} },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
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
        .al_imm8,
        .r8_m8_r8,
        .rv_mv_rv,
        .r8_r8_m8,
        .rv_rv_mv,
        .r8_m8_imm8,
        .rv_mv_imms8,
        .axv_immv,
        .rv_mv_immv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x1C},    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{0x18},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x19},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x1A},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x1B},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x80},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}} },    
            .imm1 = 1,    
            .options = .{    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x83},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}} },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x1D},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, }},    
            },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x81},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}} },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
        },
    },
};
pub const scas: Instruction = .{
    .operands = &.{
        2,
        2,
        2,
        2,
    },
    .rules = &.{
        .al_m8_es_zdi,
        .eax_m32_es_zdi,
        .ax_m16_es_zdi,
        .rax_m64_es_zdi,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xAE},    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0xAF},    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
            },    
            .options = .{    
                .operand_on_16 = .g,    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0xAF},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, }},    
            },    
            .options = .{    
                .rep = true,    
            },    
        },
    },
};
pub const setb: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .r8_m8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x92},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
        },
    },
};
pub const setbe: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .r8_m8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x96},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
        },
    },
};
pub const setl: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .r8_m8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x9C},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
        },
    },
};
pub const setle: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .r8_m8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x9E},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
        },
    },
};
pub const setnb: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .r8_m8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x93},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
        },
    },
};
pub const setnbe: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .r8_m8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x97},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
        },
    },
};
pub const setnl: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .r8_m8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x9D},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
        },
    },
};
pub const setnle: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .r8_m8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x9F},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
        },
    },
};
pub const setno: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .r8_m8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x91},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
        },
    },
};
pub const setnp: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .r8_m8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x9B},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
        },
    },
};
pub const setns: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .r8_m8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x99},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
        },
    },
};
pub const setnz: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .r8_m8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x95},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
        },
    },
};
pub const seto: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .r8_m8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x90},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
        },
    },
};
pub const setp: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .r8_m8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x9A},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
        },
    },
};
pub const sets: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .r8_m8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x98},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
        },
    },
};
pub const setz: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .r8_m8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x94},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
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
        .r8_m8_cl,
        .rv_mv_cl,
        .r8_m8_1,
        .rv_mv_1,
        .r8_m8_imm8,
        .rv_mv_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD2},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
        },
        .{    
            .opcode = &.{0xD3},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0xD0},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
        },
        .{    
            .opcode = &.{0xD1},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0xC0},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{0xC1},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const shld: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .rv_mv_rv_cl,
        .rv_mv_rv_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xA5},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x0F,0xA4},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .imm1 = 2,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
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
        .r8_m8_cl,
        .rv_mv_cl,
        .r8_m8_1,
        .rv_mv_1,
        .r8_m8_imm8,
        .rv_mv_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD2},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}} },    
        },
        .{    
            .opcode = &.{0xD3},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0xD0},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}} },    
        },
        .{    
            .opcode = &.{0xD1},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0xC0},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}} },    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{0xC1},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}} },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const shrd: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .rv_mv_rv_cl,
        .rv_mv_rv_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xAD},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0xAC},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .imm1 = 2,    
            .options = .{    
                .operand_on_16 = .g,    
            },    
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
            .opcode = &.{0xFD},    
        },
    },
};
pub const stos: Instruction = .{
    .operands = &.{
        2,
        2,
        2,
        2,
    },
    .rules = &.{
        .m8_es_zdi_al,
        .m32_es_zdi_eax,
        .m16_es_zdi_ax,
        .m64_es_zdi_rax,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xAA},    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0xAB},    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
            },    
            .options = .{    
                .operand_on_16 = .g,    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0xAB},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, }},    
            },    
            .options = .{    
                .rep = true,    
            },    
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
        .al_imm8,
        .r8_m8_r8,
        .rv_mv_rv,
        .r8_r8_m8,
        .rv_rv_mv,
        .r8_m8_imm8,
        .rv_mv_imms8,
        .axv_immv,
        .rv_mv_immv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x2C},    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{0x28},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x29},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x2A},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x2B},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x80},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}} },    
            .imm1 = 1,    
            .options = .{    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x83},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}} },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x2D},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, }},    
            },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x81},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}} },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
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
        .r8_m8_r8,
        .rv_mv_rv,
        .al_imm8,
        .r8_m8_imm8,
        .axv_immv,
        .rv_mv_immv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x84},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
        .{    
            .opcode = &.{0x85},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0xA8},    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{0xF6},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{0xA9},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, }},    
            },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0xF7},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const ud0: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .r32_r32_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xFF},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const ud1: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .r32_r32_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xB9},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
        .eax_r32,
        .r32_eax,
        .ax_r16,
        .rax_r64,
        .r16_ax,
        .r64_rax,
        .r8_m8_r8,
        .rv_mv_rv,
        .r8_r8_m8,
        .rv_rv_mv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x90},    
            .prefix = .{    
                .prefix = .{.rex = .{.b = 1, }},    
            },    
            .operandEncoding = .{.opemm = 1},    
        },
        .{    
            .opcode = &.{0x90},    
            .prefix = .{    
                .prefix = .{.rex = .{.b = 0, }},    
            },    
            .operandEncoding = .{.opemm = 0},    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.b = 1, }},    
            },    
            .operandEncoding = .{.opemm = 1},    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
        .{    
            .opcode = &.{0x90},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, .b = 1, }},    
            },    
            .operandEncoding = .{.opemm = 1},    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.b = 0, }},    
            },    
            .operandEncoding = .{.opemm = 0},    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
        .{    
            .opcode = &.{0x90},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, .b = 0, }},    
            },    
            .operandEncoding = .{.opemm = 0},    
        },
        .{    
            .opcode = &.{0x86},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .lock = .implicit,    
            },    
        },
        .{    
            .opcode = &.{0x87},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .implicit,    
            },    
        },
        .{    
            .opcode = &.{0x86},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .lock = .implicit,    
            },    
        },
        .{    
            .opcode = &.{0x87},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .implicit,    
            },    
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
        .al_imm8,
        .r8_m8_r8,
        .rv_mv_rv,
        .r8_r8_m8,
        .rv_rv_mv,
        .r8_m8_imm8,
        .rv_mv_imms8,
        .axv_immv,
        .rv_mv_immv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x34},    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{0x30},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x31},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x32},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x33},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x80},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}} },    
            .imm1 = 1,    
            .options = .{    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x83},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}} },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x35},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, }},    
            },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x81},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}} },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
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
        .r8_m8_r8,
        .rv_mv_rv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xB0},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x0F,0xB1},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
        },
    },
};
pub const xadd: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .r8_m8_r8,
        .rv_mv_rv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xC0},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .lock = .explicit,    
            },    
        },
        .{    
            .opcode = &.{0x0F,0xC1},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
                .lock = .explicit,    
            },    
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
            .opcode = &.{0x0F,0xC7},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}} },    
            .options = .{    
                .lock = .explicit,    
            },    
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
            .opcode = &.{0x0F,0xC7},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}} },    
            .options = .{    
                .lock = .explicit,    
            },    
        },
    },
};
pub const cmovb: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .rv_rv_mv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x42},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const cmovbe: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .rv_rv_mv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x46},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const cmovl: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .rv_rv_mv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x4C},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const cmovle: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .rv_rv_mv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x4E},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const cmovnb: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .rv_rv_mv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x43},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const cmovnbe: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .rv_rv_mv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x47},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const cmovnl: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .rv_rv_mv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x4D},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const cmovnle: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .rv_rv_mv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x4F},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const cmovno: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .rv_rv_mv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x41},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const cmovnp: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .rv_rv_mv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x4B},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const cmovns: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .rv_rv_mv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x49},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const cmovnz: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .rv_rv_mv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x45},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const cmovo: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .rv_rv_mv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x40},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const cmovp: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .rv_rv_mv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x4A},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const cmovs: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .rv_rv_mv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x48},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const cmovz: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .rv_rv_mv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x44},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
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
        .r32_r8_m8,
        .r32_r32_m32,
        .r32_r16_m16,
        .r64_r8_m8,
        .r64_r64_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x38,0xF0},    
            .prefix = .{    
                .mprefix = .pF2,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x38,0xF1},    
            .prefix = .{    
                .mprefix = .pF2,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x38,0xF1},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
        .{    
            .opcode = &.{0x0F,0x38,0xF0},    
            .prefix = .{    
                .mprefix = .pF2,    
                .prefix = .{.rex = .{.w = .w1, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x38,0xF1},    
            .prefix = .{    
                .mprefix = .pF2,    
                .prefix = .{.rex = .{.w = .w1, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x9E},    
        },
    },
};
pub const adcx: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .ry_ry_my,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x38,0xF6},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
    },
};
pub const adox: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .ry_ry_my,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x38,0xF6},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const andn: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .ry_ry_ry_my,
    },
    .encodings = &.{
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .pF2,    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .map = .map_0F_38,    
                    .w = .{.op = 0},    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const bextr: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .ry_ry_my_ry,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xF7},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 2,    
                    .l = .l0,    
                    .map = .map_0F_38,    
                    .w = .{.op = 0},    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const blsi: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .ry_ry_my,
    },
    .encodings = &.{
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.vex = .{    
                    .vvvv = 0,    
                    .l = .l0,    
                    .map = .map_0F_38,    
                    .w = .{.op = 0},    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.fixed = 3}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const blsmsk: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .ry_ry_my,
    },
    .encodings = &.{
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.vex = .{    
                    .vvvv = 0,    
                    .l = .l0,    
                    .map = .map_0F_38,    
                    .w = .{.op = 0},    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.fixed = 2}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const blsr: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .ry_ry_my,
    },
    .encodings = &.{
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.vex = .{    
                    .vvvv = 0,    
                    .l = .l0,    
                    .map = .map_0F_38,    
                    .w = .{.op = 0},    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.fixed = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const tzcnt: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .rv_rv_mv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xBC},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const bzhi: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .ry_ry_my_ry,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xF5},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 2,    
                    .l = .l0,    
                    .map = .map_0F_38,    
                    .w = .{.op = 0},    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const mulx: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .ry_ry_ry_my,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xF6},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .pF2,    
                    .map = .map_0F_38,    
                    .w = .{.op = 0},    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const pdep: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .ry_ry_ry_my,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xF5},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .pF2,    
                    .map = .map_0F_38,    
                    .w = .{.op = 0},    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const pext: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .ry_ry_ry_my,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xF5},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .pF3,    
                    .map = .map_0F_38,    
                    .w = .{.op = 0},    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const rorx: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .ry_ry_my_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xF0},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .pF2,    
                    .map = .map_0F_3A,    
                    .w = .{.op = 0},    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const sarx: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .ry_ry_my_ry,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xF7},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 2,    
                    .l = .l0,    
                    .pp = .pF3,    
                    .map = .map_0F_38,    
                    .w = .{.op = 0},    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const shlx: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .ry_ry_my_ry,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xF7},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 2,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .{.op = 0},    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const shrx: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .ry_ry_my_ry,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xF7},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 2,    
                    .l = .l0,    
                    .pp = .pF2,    
                    .map = .map_0F_38,    
                    .w = .{.op = 0},    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const lzcnt: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .rv_rv_mv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xBD},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const popcnt: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .rv_rv_mv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xB8},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const movbe: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .rv_mv,
        .mv_rv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x38,0xF0},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x0F,0x38,0xF1},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const cldemote: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x1C},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
        },
    },
};
pub const clflush: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xAE},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}} },    
        },
    },
};
pub const clflushopt: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xAE},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}} },    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
    },
};
pub const clwb: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xAE},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}} },    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
    },
};
pub const clzero: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x01,0xFC},    
        },
    },
};
pub const endbr32: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x1E,0xFB},    
            .prefix = .{    
                .mprefix = .pF3,    
            },    
        },
    },
};
pub const endbr64: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x1E,0xFA},    
            .prefix = .{    
                .mprefix = .pF3,    
            },    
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
            .opcode = &.{0x0F,0xC3},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const movdiri: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .my_ry,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x38,0xF9},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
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
            .opcode = &.{0x0F,0xAE,0xF8},    
        },
    },
};
pub const prefetchnta: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x18},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
        },
    },
};
pub const prefetcht0: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x18},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}} },    
        },
    },
};
pub const prefetcht1: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x18},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
        },
    },
};
pub const prefetcht2: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x18},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}} },    
        },
    },
};
pub const prefetchw: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x0D},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}} },    
        },
    },
};
pub const rdrand: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .rv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xC7},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const rdseed: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .rv,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xC7},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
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
            .opcode = &.{0x0F,0x01,0xF9},    
        },
    },
};
pub const rdfsbase: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .ry,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xAE},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const rdgsbase: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .ry,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xAE},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const wrfsbase: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .ry,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xAE},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const wrgsbase: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .ry,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xAE},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
    },
};
pub const fxrstor: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xAE},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}} },    
        },
    },
};
pub const fxrstor64: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xAE},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}} },    
        },
    },
};
pub const fxsave: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xAE},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
        },
    },
};
pub const fxsave64: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xAE},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
        },
    },
};
pub const serialize: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x01,0xE8},    
        },
    },
};
pub const monitorx: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x01,0xFA},    
        },
    },
};
pub const mwaitx: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x01,0xFB},    
        },
    },
};
pub const rdpid: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .r64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xC7},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}} },    
        },
    },
};
pub const rdpkru: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x01,0xEE},    
        },
    },
};
pub const rdpru: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x01,0xFD},    
        },
    },
};
pub const xgetbv: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x01,0xD0},    
        },
    },
};
pub const xrstor: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xAE},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}} },    
        },
    },
};
pub const xrstor64: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xAE},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}} },    
        },
    },
};
pub const xrstors: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xC7},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}} },    
        },
    },
};
pub const xrstors64: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xC7},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}} },    
        },
    },
};
pub const xsave: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xAE},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
        },
    },
};
pub const xsave64: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xAE},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
        },
    },
};
pub const xsavec: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xC7},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
        },
    },
};
pub const xsavec64: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xC7},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
        },
    },
};
pub const xsaveopt: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xAE},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}} },    
        },
    },
};
pub const xsaveopt64: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xAE},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}} },    
        },
    },
};
pub const xsaves: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xC7},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}} },    
        },
    },
};
pub const xsaves64: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xC7},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}} },    
        },
    },
};
pub const xsetbv: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x01,0xD1},    
        },
    },
};
pub const cli: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xFA},    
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
            .opcode = &.{0xCD},    
            .imm1 = 0,    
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
            .opcode = &.{0xCC},    
        },
    },
};
pub const lar: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .r32_r32_m16,
        .r16_r16_m16,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x02},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 1}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 1},    
            },    
        },
        .{    
            .opcode = &.{0x02},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
    },
};
pub const lfs: Instruction = .{
    .operands = &.{
        2,
        2,
        2,
    },
    .rules = &.{
        .r32_m16_32,
        .r16_m16_16,
        .r64_m16_64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xB4},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xB4},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
        .{    
            .opcode = &.{0x0F,0xB4},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const lgs: Instruction = .{
    .operands = &.{
        2,
        2,
        2,
    },
    .rules = &.{
        .r32_m16_32,
        .r16_m16_16,
        .r64_m16_64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xB5},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xB5},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
        .{    
            .opcode = &.{0x0F,0xB5},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const lsl: Instruction = .{
    .operands = &.{
        2,
        2,
        2,
    },
    .rules = &.{
        .r32_r32_m16,
        .r64_r32_m16,
        .r16_r16_m16,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x03},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 1}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 1},    
            },    
        },
        .{    
            .opcode = &.{0x0F,0x03},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 1}, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 1},    
            },    
        },
        .{    
            .opcode = &.{0x03},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
    },
};
pub const lss: Instruction = .{
    .operands = &.{
        2,
        2,
        2,
    },
    .rules = &.{
        .r32_m16_32,
        .r16_m16_16,
        .r64_m16_64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xB2},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xB2},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
        .{    
            .opcode = &.{0x0F,0xB2},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x90},    
            .prefix = .{    
                .mprefix = .pF3,    
            },    
        },
    },
};
pub const sgdt: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x01},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
        },
    },
};
pub const sidt: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x01},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}} },    
        },
    },
};
pub const sldt: Instruction = .{
    .operands = &.{
        1,
        1,
        1,
    },
    .rules = &.{
        .r32_m16,
        .r64_m16,
        .r16_m16,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x00},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x0F,0x00},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x00},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
    },
};
pub const smsw: Instruction = .{
    .operands = &.{
        1,
        1,
        1,
    },
    .rules = &.{
        .r32_m16,
        .r64_m16,
        .r16_m16,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x01},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x0F,0x01},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x01},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
    },
};
pub const sti: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xFB},    
        },
    },
};
pub const str: Instruction = .{
    .operands = &.{
        1,
        1,
        1,
    },
    .rules = &.{
        .r32_m16,
        .r64_m16,
        .r16_m16,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x00},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x0F,0x00},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .{.op = 0}, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}} },    
            .options = .{    
                .operand_on_16 = .{.op = 0},    
            },    
        },
        .{    
            .opcode = &.{0x00},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}} },    
            .options = .{    
                .operand_on_16 = .g,    
            },    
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
            .opcode = &.{0x0F,0x05},    
        },
    },
};
pub const sysenter: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x34},    
        },
    },
};
pub const verr: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .r16_m16,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x00},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
        },
    },
};
pub const verw: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .r16_m16,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x00},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}} },    
        },
    },
};
pub const xlatb: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD7},    
        },
    },
};
pub const clts: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x06},    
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
            .opcode = &.{0xF4},    
        },
    },
};
pub const in: Instruction = .{
    .operands = &.{
        2,
        2,
        2,
        2,
        2,
        2,
    },
    .rules = &.{
        .al_dx,
        .eax_dx,
        .al_imm8,
        .eax_imm8,
        .ax_dx,
        .ax_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xEC},    
        },
        .{    
            .opcode = &.{0xED},    
        },
        .{    
            .opcode = &.{0xE4},    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{0xE5},    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
            },    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
            },    
            .imm1 = 1,    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
    },
};
pub const ins: Instruction = .{
    .operands = &.{
        2,
        2,
        2,
    },
    .rules = &.{
        .m8_es_zdi_dx,
        .m32_es_zdi_dx,
        .m16_es_zdi_dx,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x6C},    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0x6D},    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
            },    
            .options = .{    
                .operand_on_16 = .g,    
                .rep = true,    
            },    
        },
    },
};
pub const lgdt: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x01},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
        },
    },
};
pub const lidt: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x01},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}} },    
        },
    },
};
pub const lldt: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .r16_m16,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x00},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
        },
    },
};
pub const lmsw: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .r16_m16,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x01},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}} },    
        },
    },
};
pub const ltr: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .r16_m16,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x00},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}} },    
        },
    },
};
pub const out: Instruction = .{
    .operands = &.{
        2,
        2,
        2,
        2,
        2,
        2,
    },
    .rules = &.{
        .dx_al,
        .dx_eax,
        .imm8_al,
        .imm8_eax,
        .dx_ax,
        .imm8_ax,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xEE},    
        },
        .{    
            .opcode = &.{0xEF},    
        },
        .{    
            .opcode = &.{0xE6},    
            .imm1 = 0,    
        },
        .{    
            .opcode = &.{0xE7},    
            .imm1 = 0,    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
            },    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
            },    
            .imm1 = 0,    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
    },
};
pub const outs: Instruction = .{
    .operands = &.{
        2,
        2,
        2,
    },
    .rules = &.{
        .dx_m8_ds_zsi,
        .dx_m32_ds_zsi,
        .dx_m16_ds_zsi,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x6E},    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{0x6F},    
            .options = .{    
                .rep = true,    
            },    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
            },    
            .options = .{    
                .operand_on_16 = .g,    
                .rep = true,    
            },    
        },
    },
};
pub const rdpmc: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x33},    
        },
    },
};
pub const swapgs: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x01,0xF8},    
        },
    },
};
pub const sysexit: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x35},    
        },
    },
};
pub const sysexitq: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x35},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, }},    
            },    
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
            .opcode = &.{0x0F,0x07},    
        },
    },
};
pub const sysretq: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x07},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, }},    
            },    
        },
    },
};
pub const invd: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x08},    
        },
    },
};
pub const invlpg: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x01},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}} },    
        },
    },
};
pub const invpcid: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .r64_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x38,0x82},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .options = .{    
                .operand_on_16 = .g,    
            },    
        },
    },
};
pub const wbinvd: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x09},    
        },
    },
};
pub const f2xm1: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9,0xF0},    
        },
    },
};
pub const fabs: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9,0xE1},    
        },
    },
};
pub const fadd: Instruction = .{
    .operands = &.{
        1,
        1,
        2,
        2,
    },
    .rules = &.{
        .m32_fp,
        .m64_fp,
        .st0_sti,
        .sti_st0,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD8},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
        },
        .{    
            .opcode = &.{0xDC},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
        },
        .{    
            .opcode = &.{0xD8,0xC0},    
            .operandEncoding = .{.opemm = 1},    
        },
        .{    
            .opcode = &.{0xDC,0xC0},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const faddp: Instruction = .{
    .operands = &.{
        0,
        1,
    },
    .rules = &.{
        null,
        .sti,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDE,0xC1},    
        },
        .{    
            .opcode = &.{0xDE,0xC0},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const fbld: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m80_dec,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDF},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
        },
    },
};
pub const fbstp: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m80_bcd,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDF},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}} },    
        },
    },
};
pub const fchs: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9,0xE0},    
        },
    },
};
pub const fclex: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x9B,0xDB,0xE2},    
        },
    },
};
pub const fcmovb: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .sti,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDA,0xC0},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const fcmovbe: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .sti,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDA,0xD0},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const fcmove: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .sti,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDA,0xC8},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const fcmovnb: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .sti,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDB,0xC0},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const fcmovnbe: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .sti,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDB,0xD0},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const fcmovne: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .sti,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDB,0xC8},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const fcmovnu: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .sti,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDB,0xD8},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const fcmovu: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .sti,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDA,0xD8},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const fcom: Instruction = .{
    .operands = &.{
        0,
        1,
        1,
        1,
    },
    .rules = &.{
        null,
        .m32_fp,
        .m64_fp,
        .sti,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD8,0xD1},    
        },
        .{    
            .opcode = &.{0xD8},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
        },
        .{    
            .opcode = &.{0xDC},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
        },
        .{    
            .opcode = &.{0xD8,0xD0},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const fcomi: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .sti,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDB,0xF0},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const fcomip: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .sti,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDF,0xF0},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const fcomp: Instruction = .{
    .operands = &.{
        0,
        1,
        1,
        1,
    },
    .rules = &.{
        null,
        .m32_fp,
        .m64_fp,
        .sti,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD8,0xD9},    
        },
        .{    
            .opcode = &.{0xD8},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}} },    
        },
        .{    
            .opcode = &.{0xDC},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}} },    
        },
        .{    
            .opcode = &.{0xD8,0xD8},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const fcompp: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDE,0xD9},    
        },
    },
};
pub const fcos: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9,0xFF},    
        },
    },
};
pub const fdecstp: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9,0xF6},    
        },
    },
};
pub const fdiv: Instruction = .{
    .operands = &.{
        1,
        1,
        2,
        2,
    },
    .rules = &.{
        .m32_fp,
        .m64_fp,
        .st0_sti,
        .sti_st0,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD8},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}} },    
        },
        .{    
            .opcode = &.{0xDC},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}} },    
        },
        .{    
            .opcode = &.{0xD8,0xF0},    
            .operandEncoding = .{.opemm = 1},    
        },
        .{    
            .opcode = &.{0xDC,0xF8},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const fdivp: Instruction = .{
    .operands = &.{
        0,
        1,
    },
    .rules = &.{
        null,
        .sti,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDE,0xF9},    
        },
        .{    
            .opcode = &.{0xDE,0xF8},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const fdivr: Instruction = .{
    .operands = &.{
        1,
        1,
        2,
        2,
    },
    .rules = &.{
        .m32_fp,
        .m64_fp,
        .st0_sti,
        .sti_st0,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD8},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}} },    
        },
        .{    
            .opcode = &.{0xDC},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}} },    
        },
        .{    
            .opcode = &.{0xD8,0xF8},    
            .operandEncoding = .{.opemm = 1},    
        },
        .{    
            .opcode = &.{0xDC,0xF0},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const fdivrp: Instruction = .{
    .operands = &.{
        0,
        1,
    },
    .rules = &.{
        null,
        .sti,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDE,0xF1},    
        },
        .{    
            .opcode = &.{0xDE,0xF0},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const ffree: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .sti,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDD,0xC0},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const fiadd: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .m16_int,
        .m32_int,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDE},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
        },
        .{    
            .opcode = &.{0xDA},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
        },
    },
};
pub const ficom: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .m16_int,
        .m32_int,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDE},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
        },
        .{    
            .opcode = &.{0xDA},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
        },
    },
};
pub const ficomp: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .m16_int,
        .m32_int,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDE},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}} },    
        },
        .{    
            .opcode = &.{0xDA},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}} },    
        },
    },
};
pub const fidiv: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .m16_int,
        .m32_int,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDE},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}} },    
        },
        .{    
            .opcode = &.{0xDA},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}} },    
        },
    },
};
pub const fidivr: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .m16_int,
        .m32_int,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDE},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}} },    
        },
        .{    
            .opcode = &.{0xDA},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}} },    
        },
    },
};
pub const fild: Instruction = .{
    .operands = &.{
        1,
        1,
        1,
    },
    .rules = &.{
        .m16_int,
        .m32_int,
        .m64_int,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDF},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
        },
        .{    
            .opcode = &.{0xDB},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
        },
        .{    
            .opcode = &.{0xDF},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}} },    
        },
    },
};
pub const fimul: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .m16_int,
        .m32_int,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDE},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}} },    
        },
        .{    
            .opcode = &.{0xDA},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}} },    
        },
    },
};
pub const fincstp: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9,0xF7},    
        },
    },
};
pub const finit: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x9B,0xDB,0xE3},    
        },
    },
};
pub const fist: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .m16_int,
        .m32_int,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDF},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
        },
        .{    
            .opcode = &.{0xDB},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
        },
    },
};
pub const fistp: Instruction = .{
    .operands = &.{
        1,
        1,
        1,
    },
    .rules = &.{
        .m16_int,
        .m32_int,
        .m64_int,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDF},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}} },    
        },
        .{    
            .opcode = &.{0xDB},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}} },    
        },
        .{    
            .opcode = &.{0xDF},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}} },    
        },
    },
};
pub const fisttp: Instruction = .{
    .operands = &.{
        1,
        1,
        1,
    },
    .rules = &.{
        .m16_int,
        .m32_int,
        .m64_int,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDF},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}} },    
        },
        .{    
            .opcode = &.{0xDB},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}} },    
        },
        .{    
            .opcode = &.{0xDD},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}} },    
        },
    },
};
pub const fisub: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .m16_int,
        .m32_int,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDE},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
        },
        .{    
            .opcode = &.{0xDA},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
        },
    },
};
pub const fisubr: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .m16_int,
        .m32_int,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDE},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}} },    
        },
        .{    
            .opcode = &.{0xDA},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}} },    
        },
    },
};
pub const fld: Instruction = .{
    .operands = &.{
        1,
        1,
        1,
        1,
    },
    .rules = &.{
        .m32_fp,
        .m64_fp,
        .m80_fp,
        .sti,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
        },
        .{    
            .opcode = &.{0xDD},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 0}} },    
        },
        .{    
            .opcode = &.{0xDB},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}} },    
        },
        .{    
            .opcode = &.{0xD9,0xC0},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const fld1: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9,0xE8},    
        },
    },
};
pub const fldcw: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m16,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}} },    
        },
    },
};
pub const fldenv: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
        },
    },
};
pub const fldl2e: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9,0xEA},    
        },
    },
};
pub const fldl2t: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9,0xE9},    
        },
    },
};
pub const fldlg2: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9,0xEC},    
        },
    },
};
pub const fldln2: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9,0xED},    
        },
    },
};
pub const fldpi: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9,0xEB},    
        },
    },
};
pub const fldz: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9,0xEE},    
        },
    },
};
pub const fmul: Instruction = .{
    .operands = &.{
        1,
        1,
        2,
        2,
    },
    .rules = &.{
        .m32_fp,
        .m64_fp,
        .st0_sti,
        .sti_st0,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD8},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}} },    
        },
        .{    
            .opcode = &.{0xDC},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 1}} },    
        },
        .{    
            .opcode = &.{0xD8,0xC8},    
            .operandEncoding = .{.opemm = 1},    
        },
        .{    
            .opcode = &.{0xDC,0xC8},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const fmulp: Instruction = .{
    .operands = &.{
        0,
        1,
    },
    .rules = &.{
        null,
        .sti,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDE,0xC9},    
        },
        .{    
            .opcode = &.{0xDE,0xC8},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const fnclex: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDB,0xE2},    
        },
    },
};
pub const fninit: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDB,0xE3},    
        },
    },
};
pub const fnop: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9,0xD0},    
        },
    },
};
pub const fnsave: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDD},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}} },    
        },
    },
};
pub const fnstcw: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m16,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}} },    
        },
    },
};
pub const fnstenv: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}} },    
        },
    },
};
pub const fnstsw: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .ax,
        .m16,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDF,0xE0},    
        },
        .{    
            .opcode = &.{0xDD},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}} },    
        },
    },
};
pub const fpatan: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9,0xF3},    
        },
    },
};
pub const fprem: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9,0xF8},    
        },
    },
};
pub const fprem1: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9,0xF5},    
        },
    },
};
pub const fptan: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9,0xF2},    
        },
    },
};
pub const frndint: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9,0xFC},    
        },
    },
};
pub const frstor: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDD},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
        },
    },
};
pub const fsave: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x9B,0xDD},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}} },    
        },
    },
};
pub const fscale: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9,0xFD},    
        },
    },
};
pub const fsin: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9,0xFE},    
        },
    },
};
pub const fsincos: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9,0xFB},    
        },
    },
};
pub const fsqrt: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9,0xFE},    
        },
    },
};
pub const fst: Instruction = .{
    .operands = &.{
        1,
        1,
        1,
    },
    .rules = &.{
        .m32_fp,
        .m64_fp,
        .sti,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
        },
        .{    
            .opcode = &.{0xDD},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
        },
        .{    
            .opcode = &.{0xDD,0xD0},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const fstcw: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m16,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x9B,0xD9},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}} },    
        },
    },
};
pub const fstenv: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x9B,0xD9},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}} },    
        },
    },
};
pub const fstp: Instruction = .{
    .operands = &.{
        1,
        1,
        1,
        1,
    },
    .rules = &.{
        .m32_fp,
        .m64_fp,
        .m80_fp,
        .sti,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}} },    
        },
        .{    
            .opcode = &.{0xDD},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}} },    
        },
        .{    
            .opcode = &.{0xDB},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}} },    
        },
        .{    
            .opcode = &.{0xDD,0xD8},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const fstsw: Instruction = .{
    .operands = &.{
        1,
        1,
    },
    .rules = &.{
        .ax,
        .m16,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x9B,0xDF,0xE0},    
        },
        .{    
            .opcode = &.{0x9B,0xDD},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}} },    
        },
    },
};
pub const fsub: Instruction = .{
    .operands = &.{
        1,
        1,
        2,
        2,
    },
    .rules = &.{
        .m32_fp,
        .m64_fp,
        .st0_sti,
        .sti_st0,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD8},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
        },
        .{    
            .opcode = &.{0xDC},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
        },
        .{    
            .opcode = &.{0xD8,0xE0},    
            .operandEncoding = .{.opemm = 1},    
        },
        .{    
            .opcode = &.{0xDC,0xE8},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const fsubp: Instruction = .{
    .operands = &.{
        0,
        1,
    },
    .rules = &.{
        null,
        .sti,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDE,0xE9},    
        },
        .{    
            .opcode = &.{0xDE,0xE8},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const fsubr: Instruction = .{
    .operands = &.{
        1,
        1,
        2,
        2,
    },
    .rules = &.{
        .m32_fp,
        .m64_fp,
        .st0_sti,
        .sti_st0,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD8},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}} },    
        },
        .{    
            .opcode = &.{0xDC},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 5}} },    
        },
        .{    
            .opcode = &.{0xD8,0xE8},    
            .operandEncoding = .{.opemm = 1},    
        },
        .{    
            .opcode = &.{0xDC,0xE0},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const fsubrp: Instruction = .{
    .operands = &.{
        0,
        1,
    },
    .rules = &.{
        null,
        .sti,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDE,0xE1},    
        },
        .{    
            .opcode = &.{0xDE,0xE0},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const ftst: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9,0xE4},    
        },
    },
};
pub const fucom: Instruction = .{
    .operands = &.{
        0,
        1,
    },
    .rules = &.{
        null,
        .sti,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDD,0xE1},    
        },
        .{    
            .opcode = &.{0xDD,0xE0},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const fucomi: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .sti,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDB,0xE8},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const fucomip: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .sti,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDF,0xE8},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const fucomp: Instruction = .{
    .operands = &.{
        0,
        1,
    },
    .rules = &.{
        null,
        .sti,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDD,0xE9},    
        },
        .{    
            .opcode = &.{0xDD,0xE8},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const fucompp: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDA,0xE9},    
        },
    },
};
pub const fwait: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x9B},    
        },
    },
};
pub const fxam: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9,0xE5},    
        },
    },
};
pub const fxch: Instruction = .{
    .operands = &.{
        0,
        1,
    },
    .rules = &.{
        null,
        .sti,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9,0xC9},    
        },
        .{    
            .opcode = &.{0xD9,0xC8},    
            .operandEncoding = .{.opemm = 0},    
        },
    },
};
pub const fxtract: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9,0xF4},    
        },
    },
};
pub const fyl2x: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9,0xF1},    
        },
    },
};
pub const fyl2xp1: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9,0xF9},    
        },
    },
};
pub const emms: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x77},    
        },
    },
};
pub const cvtpd2pi: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .mm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x2D},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const cvtpi2pd: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .xmm_mm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x2A},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const cvtpi2ps: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .xmm_mm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x2A},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const cvtps2pi: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .mm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x2D},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const cvttpd2pi: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .mm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x2C},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const cvttps2pi: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .mm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x2C},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const maskmovq: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .mm_mm,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xF7},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
        .mm_r32_m32,
        .r32_m32_mm,
        .r32_m32_xmm,
        .xmm_r32_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x6E},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x7E},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
        .{    
            .opcode = &.{0x0F,0x7E},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
        .{    
            .opcode = &.{0x0F,0x6E},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const movdq2q: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .mm_xmm,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xD6},    
            .prefix = .{    
                .mprefix = .pF2,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const movntq: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .m64_mm,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xE7},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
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
        .mm_mm_m64,
        .mm_m64_mm,
        .mm_r64_m64,
        .r64_m64_mm,
        .xmm_xmm_m64,
        .xmm_m64_xmm,
        .r64_m64_xmm,
        .xmm_r64_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x6F},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x7F},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
        .{    
            .opcode = &.{0x0F,0x6E},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x7E},    
            .prefix = .{    
                .prefix = .{.rex = .{.w = .w1, .r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
        .{    
            .opcode = &.{0x0F,0x7E},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xD6},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
        .{    
            .opcode = &.{0x0F,0x7E},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.w = .w1, .r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
        .{    
            .opcode = &.{0x0F,0x6E},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.w = .w1, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const movq2dq: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .xmm_mm,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xD6},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const packssdw: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x6B},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x6B},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const packsswb: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x63},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x63},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const packuswb: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x67},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x67},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const pabsb: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x38,0x1C},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x38,0x1C},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const pabsd: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x38,0x1E},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x38,0x1E},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const pabsw: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x38,0x1D},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x38,0x1D},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const paddb: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xFC},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xFC},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const paddd: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xFE},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xFE},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const paddq: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xD4},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xD4},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const paddsb: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xEC},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xEC},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const paddsw: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xED},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xED},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const paddusb: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xDC},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xDC},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const paddusw: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xDD},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xDD},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const paddw: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xFD},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xFD},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const palignr: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .mm_mm_m64_imm8,
        .xmm_xmm_m128_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x3A,0x0F},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
        .{    
            .opcode = &.{0x0F,0x3A,0x0F},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
    },
};
pub const pand: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xDB},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xDB},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const pandn: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xDF},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xDF},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const pavgb: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xE0},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xE0},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const pavgw: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xE3},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xE3},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const pcmpeqb: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x74},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x74},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const pcmpeqd: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x76},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x76},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const pcmpeqw: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x75},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x75},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const pcmpgtb: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x64},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x64},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const pcmpgtd: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x66},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x66},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const pcmpgtw: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x65},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x65},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
        .r32_mm_imm8,
        .r32_xmm_imm8,
        .r32_m16_xmm_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xC5},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
        .{    
            .opcode = &.{0x0F,0xC5},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
        .{    
            .opcode = &.{0x0F,0x3A,0x15},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .imm1 = 2,    
        },
    },
};
pub const phaddd: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x38,0x02},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x38,0x02},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const phaddsw: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x38,0x03},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x38,0x03},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const phaddw: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x38,0x01},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x38,0x01},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const phsubd: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x38,0x06},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x38,0x06},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const phsubsw: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x38,0x07},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x38,0x07},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const phsubw: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x38,0x05},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x38,0x05},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const pinsrw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .mm_r32_m16_imm8,
        .xmm_r32_m16_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xC4},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
        .{    
            .opcode = &.{0x0F,0xC4},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
    },
};
pub const pmaddubsw: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x38,0x04},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x38,0x04},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const pmaddwd: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xF5},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xF5},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const pmaxsw: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xEE},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xEE},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const pmaxub: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xDE},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xDE},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const pminsw: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xEA},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xEA},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const pminub: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xDA},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xDA},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const pmovmskb: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .r32_mm,
        .r32_xmm,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xD7},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xD7},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const pmulhrsw: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x38,0x0B},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x38,0x0B},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const pmulhuw: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xE4},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xE4},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const pmulhw: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xE5},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xE5},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const pmullw: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xD5},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xD5},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const pmuludq: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xF4},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xF4},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const por: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xEB},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xEB},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const psadbw: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xF6},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xF6},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const pshufb: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x38,0x00},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x38,0x00},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const pshufw: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .mm_mm_m64_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x70},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
    },
};
pub const psignb: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x38,0x08},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x38,0x08},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const psignd: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x38,0x0A},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x38,0x0A},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const psignw: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x38,0x09},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x38,0x09},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
        .mm_mm_m64,
        .mm_imm8,
        .xmm_xmm_m128,
        .xmm_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xF2},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x72},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}} },    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{0x0F,0xF2},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x72},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}} },    
            .imm1 = 1,    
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
        .mm_mm_m64,
        .mm_imm8,
        .xmm_xmm_m128,
        .xmm_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xF3},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x73},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}} },    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{0x0F,0xF3},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x73},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}} },    
            .imm1 = 1,    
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
        .mm_mm_m64,
        .mm_imm8,
        .xmm_xmm_m128,
        .xmm_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xF1},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x71},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}} },    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{0x0F,0xF1},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x71},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 6}} },    
            .imm1 = 1,    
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
        .mm_mm_m64,
        .mm_imm8,
        .xmm_xmm_m128,
        .xmm_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xE2},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x72},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{0x0F,0xE2},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x72},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
            .imm1 = 1,    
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
        .mm_mm_m64,
        .mm_imm8,
        .xmm_xmm_m128,
        .xmm_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xE1},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x71},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{0x0F,0xE1},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x71},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 4}} },    
            .imm1 = 1,    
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
        .mm_mm_m64,
        .mm_imm8,
        .xmm_xmm_m128,
        .xmm_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xD2},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x72},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{0x0F,0xD2},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x72},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
            .imm1 = 1,    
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
        .mm_mm_m64,
        .mm_imm8,
        .xmm_xmm_m128,
        .xmm_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xD3},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x73},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{0x0F,0xD3},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x73},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
            .imm1 = 1,    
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
        .mm_mm_m64,
        .mm_imm8,
        .xmm_xmm_m128,
        .xmm_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xD1},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x71},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
            .imm1 = 1,    
        },
        .{    
            .opcode = &.{0x0F,0xD1},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x71},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
            .imm1 = 1,    
        },
    },
};
pub const psubb: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xF8},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xF8},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const psubd: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xFA},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xFA},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const psubq: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xFB},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xFB},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const psubsb: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xE8},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xE8},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const psubsw: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xE9},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xE9},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const psubusb: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xD8},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xD8},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const psubusw: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xD9},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xD9},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const psubw: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xF9},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xF9},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const punpckhbw: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x68},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x68},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const punpckhdq: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x6A},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x6A},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const punpckhwd: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x69},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x69},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const punpcklbw: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m32,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x60},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x60},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const punpckldq: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m32,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x62},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x62},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const punpcklwd: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m32,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x61},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x61},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const pxor: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .mm_mm_m64,
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xEF},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0xEF},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const ldmxcsr: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xAE},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
        },
    },
};
pub const stmxcsr: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xAE},    
            .prefix = .{    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}} },    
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
            .opcode = &.{0x0F,0x58},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x58},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x55},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x54},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0xC2},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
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
            .opcode = &.{0x0F,0xC2},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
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
            .opcode = &.{0x0F,0x2F},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const cvtsi2ss: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .xmm_ry_my,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x2A},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x2D},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x2C},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x5E},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x5E},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x5F},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x5F},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x5D},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x5D},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x28},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x29},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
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
            .opcode = &.{0x0F,0x12},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x17},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
        .{    
            .opcode = &.{0x0F,0x16},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x16},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x13},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
        .{    
            .opcode = &.{0x0F,0x12},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x50},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x2B},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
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
            .opcode = &.{0x0F,0x10},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x10},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x11},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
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
            .opcode = &.{0x0F,0x10},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x11},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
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
            .opcode = &.{0x0F,0x59},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x59},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x56},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x53},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x53},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x52},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x52},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0xC6},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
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
            .opcode = &.{0x0F,0x51},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x51},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x5C},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x5C},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x2E},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x15},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x14},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x57},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x58},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x58},    
            .prefix = .{    
                .mprefix = .pF2,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x55},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x54},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0xC2},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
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
            .opcode = &.{0x0F,0xC2},    
            .prefix = .{    
                .mprefix = .pF2,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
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
            .opcode = &.{0x0F,0x2F},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0xE6},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x5B},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0xE6},    
            .prefix = .{    
                .mprefix = .pF2,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x5A},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x5B},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x5A},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x2D},    
            .prefix = .{    
                .mprefix = .pF2,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x5A},    
            .prefix = .{    
                .mprefix = .pF2,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const cvtsi2sd: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .xmm_ry_my,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x2A},    
            .prefix = .{    
                .mprefix = .pF2,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x5A},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0xE6},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x5B},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x2C},    
            .prefix = .{    
                .mprefix = .pF2,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x5E},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x5E},    
            .prefix = .{    
                .mprefix = .pF2,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const maskmovdqu: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .xmm_xmm,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0xF7},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x5F},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x5F},    
            .prefix = .{    
                .mprefix = .pF2,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x5D},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x5D},    
            .prefix = .{    
                .mprefix = .pF2,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x28},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x29},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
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
            .opcode = &.{0x0F,0x6F},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x7F},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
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
            .opcode = &.{0x0F,0x6F},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x7F},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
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
            .opcode = &.{0x0F,0x17},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
        .{    
            .opcode = &.{0x0F,0x16},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x13},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
        .{    
            .opcode = &.{0x0F,0x12},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x50},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0xE7},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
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
            .opcode = &.{0x0F,0x2B},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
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
            .opcode = &.{0x0F,0x10},    
            .prefix = .{    
                .mprefix = .pF2,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x10},    
            .prefix = .{    
                .mprefix = .pF2,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x11},    
            .prefix = .{    
                .mprefix = .pF2,    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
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
            .opcode = &.{0x0F,0x10},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0F,0x11},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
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
            .opcode = &.{0x0F,0x59},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x59},    
            .prefix = .{    
                .mprefix = .pF2,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x56},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x70},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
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
            .opcode = &.{0x0F,0x70},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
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
            .opcode = &.{0x0F,0x70},    
            .prefix = .{    
                .mprefix = .pF2,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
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
            .opcode = &.{0x0F,0x73},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 7}} },    
            .imm1 = 1,    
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
            .opcode = &.{0x0F,0x73},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}} },    
            .imm1 = 1,    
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
            .opcode = &.{0x0F,0x6D},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x6C},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0xC6},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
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
            .opcode = &.{0x0F,0x51},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x51},    
            .prefix = .{    
                .mprefix = .pF2,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x5C},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x5C},    
            .prefix = .{    
                .mprefix = .pF2,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x2E},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x15},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x14},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x57},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0xD0},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0xD0},    
            .prefix = .{    
                .mprefix = .pF2,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x7C},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x7C},    
            .prefix = .{    
                .mprefix = .pF2,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x7D},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x7D},    
            .prefix = .{    
                .mprefix = .pF2,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0xF0},    
            .prefix = .{    
                .mprefix = .pF2,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x12},    
            .prefix = .{    
                .mprefix = .pF2,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x16},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x12},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x3A,0x0D},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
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
            .opcode = &.{0x0F,0x3A,0x0C},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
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
            .opcode = &.{0x0F,0x38,0x15},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x38,0x14},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x3A,0x41},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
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
            .opcode = &.{0x0F,0x3A,0x40},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
    },
};
pub const extractps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .r32_m32_xmm_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x3A,0x17},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .imm1 = 2,    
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
            .opcode = &.{0x0F,0x3A,0x21},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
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
            .opcode = &.{0x0F,0x38,0x2A},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const mpsadbw: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_m128_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x3A,0x42},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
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
            .opcode = &.{0x0F,0x38,0x2B},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x38,0x10},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x3A,0x0E},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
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
            .opcode = &.{0x0F,0x38,0x29},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x3A,0x14},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .imm1 = 2,    
        },
    },
};
pub const pextrd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .r32_m32_xmm_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x3A,0x16},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .imm1 = 2,    
        },
    },
};
pub const pextrq: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .r64_m64_xmm_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x3A,0x16},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.w = .w1, .r = 1, .x = 0, .b = 0, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .imm1 = 2,    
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
            .opcode = &.{0x0F,0x38,0x41},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x3A,0x20},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
    },
};
pub const pinsrd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_r32_m32_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x3A,0x22},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
    },
};
pub const pinsrq: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_r64_m64_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x3A,0x22},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.w = .w1, .r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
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
            .opcode = &.{0x0F,0x38,0x3C},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x38,0x3D},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x38,0x3F},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x38,0x3E},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x38,0x38},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x38,0x39},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x38,0x3B},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x38,0x3A},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x38,0x21},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x38,0x22},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x38,0x20},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x38,0x25},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x38,0x23},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x38,0x24},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x38,0x31},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x38,0x32},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x38,0x30},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x38,0x35},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x38,0x33},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x38,0x34},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x38,0x28},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x38,0x40},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x38,0x17},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x3A,0x09},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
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
            .opcode = &.{0x0F,0x3A,0x08},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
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
            .opcode = &.{0x0F,0x3A,0x0B},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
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
            .opcode = &.{0x0F,0x3A,0x0A},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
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
            .opcode = &.{0x0F,0x3A,0x61},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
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
            .opcode = &.{0x0F,0x3A,0x60},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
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
            .opcode = &.{0x0F,0x38,0x37},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x3A,0x63},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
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
            .opcode = &.{0x0F,0x3A,0x62},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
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
            .opcode = &.{0x0F,0x38,0xDE},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x38,0xDF},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x38,0xDC},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x38,0xDD},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x38,0xDB},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x3A,0xDF},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
    },
};
pub const gf2p8affineinvqb: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_m128_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x3A,0xCF},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
    },
};
pub const gf2p8affineqb: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_m128_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x3A,0xCE},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
    },
};
pub const gf2p8mulb: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x38,0xCF},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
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
            .opcode = &.{0x0F,0x3A,0x44},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
    },
};
pub const sha1msg1: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x38,0xC9},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const sha1msg2: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x38,0xCA},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const sha1nexte: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x38,0xC8},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const sha1rnds4: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_m128_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x3A,0xCC},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
    },
};
pub const sha256msg1: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x38,0xCC},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const sha256msg2: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x38,0xCD},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const sha256rnds2: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F,0x38,0xCB},    
            .prefix = .{    
                .prefix = .{.rex = .{.r = 0, .x = 1, .b = 1, }},    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vldmxcsr: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xAE},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .map = .map_0F,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 2}} },    
        },
    },
};
pub const vstmxcsr: Instruction = .{
    .operands = &.{
        1,
    },
    .rules = &.{
        .m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xAE},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .map = .map_0F,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.fixed = 3}} },    
        },
    },
};
pub const vzeroall: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x77},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .map = .map_0F,    
                }}    
            },    
        },
    },
};
pub const vzeroupper: Instruction = .{
    .operands = &.{
        0,
    },
    .rules = &.{
        null,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x77},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .map = .map_0F,    
                }}    
            },    
        },
    },
};
pub const vaddpd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x58},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vaddps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x58},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vaddsd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x58},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .pF2,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vaddss: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x58},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .pF3,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vaddsubpd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD0},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vaddsubps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD0},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .pF2,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vandnpd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x55},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vandnps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x55},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vandpd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x54},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vandps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x54},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vblendpd: Instruction = .{
    .operands = &.{
        4,
    },
    .rules = &.{
        .xy_xy_xy_mxy_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0D},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
    },
};
pub const vblendps: Instruction = .{
    .operands = &.{
        4,
    },
    .rules = &.{
        .xy_xy_xy_mxy_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0C},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
    },
};
pub const vbroadcastf128: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .ymm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x1A},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vbroadcastsd: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .ymm_m64,
        .ymm_xmm,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x19},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x19},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vbroadcastss: Instruction = .{
    .operands = &.{
        2,
        2,
        2,
    },
    .rules = &.{
        .xy_m32,
        .xmm_xmm,
        .ymm_xmm,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x18},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x18},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x18},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vcmppd: Instruction = .{
    .operands = &.{
        4,
    },
    .rules = &.{
        .xy_xy_xy_mxy_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xC2},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
    },
};
pub const vcmpps: Instruction = .{
    .operands = &.{
        4,
    },
    .rules = &.{
        .xy_xy_xy_mxy_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xC2},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
    },
};
pub const vcmpsd: Instruction = .{
    .operands = &.{
        4,
    },
    .rules = &.{
        .xmm_xmm_xmm_m64_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xC2},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .pF2,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
    },
};
pub const vcmpss: Instruction = .{
    .operands = &.{
        4,
    },
    .rules = &.{
        .xmm_xmm_xmm_m32_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xC2},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .pF3,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
    },
};
pub const vcomisd: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .xmm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x2F},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vcomiss: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .xmm_xmm_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x2F},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vcvtdq2pd: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xmm_xmm_m64,
        .ymm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xE6},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .pF3,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xE6},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .pF3,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vcvtdq2ps: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xmm_xmm_m128,
        .ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x5B},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x5B},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vcvtpd2dq: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xmm_xmm_m128,
        .xmm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xE6},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .pF2,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xE6},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .pF2,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vcvtpd2ps: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xmm_xmm_m128,
        .xmm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x5A},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x5A},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vcvtps2dq: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xmm_xmm_m128,
        .ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x5B},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x5B},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vcvtps2pd: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xmm_xmm_m64,
        .ymm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x5A},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x5A},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vcvtsd2si: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .ry_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x2D},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .pF2,    
                    .map = .map_0F,    
                    .w = .{.op = 0},    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vcvtsd2ss: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x5A},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .pF2,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vcvtsi2sd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_ry_my,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x2A},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .pF2,    
                    .map = .map_0F,    
                    .w = .{.op = 2},    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vcvtsi2ss: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_ry_my,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x2A},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .pF3,    
                    .map = .map_0F,    
                    .w = .{.op = 2},    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vcvtss2sd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x5A},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .pF3,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vcvtss2si: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .ry_xmm_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x2D},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .pF3,    
                    .map = .map_0F,    
                    .w = .{.op = 0},    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vcvttpd2dq: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xmm_xmm_m128,
        .xmm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xE6},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xE6},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vcvttps2dq: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xmm_xmm_m128,
        .ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x5B},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .pF3,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x5B},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .pF3,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vcvttsd2si: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .ry_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x2C},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .pF2,    
                    .map = .map_0F,    
                    .w = .{.op = 0},    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vcvttss2si: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .ry_xmm_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x2C},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .pF3,    
                    .map = .map_0F,    
                    .w = .{.op = 0},    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vdivpd: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x5E},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x5E},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vdivps: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x5E},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x5E},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vdivsd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x5E},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .pF2,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vdivss: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x5E},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .pF3,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vdppd: Instruction = .{
    .operands = &.{
        4,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x41},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
    },
};
pub const vdpps: Instruction = .{
    .operands = &.{
        4,
    },
    .rules = &.{
        .xy_xy_xy_mxy_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x40},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
    },
};
pub const vextractps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .r32_m32_xmm_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x17},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .r = 1,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .imm1 = 2,    
        },
    },
};
pub const vextractf128: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_m128_ymm_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x19},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .w = .w0,    
                    .r = 1,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .imm1 = 2,    
        },
    },
};
pub const vhaddpd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x7C},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vhaddps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x7C},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .pF2,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vhsubpd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x7D},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vhsubps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x7D},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .pF2,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vinsertf128: Instruction = .{
    .operands = &.{
        4,
    },
    .rules = &.{
        .ymm_ymm_xmm_m128_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x18},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
    },
};
pub const vinsertps: Instruction = .{
    .operands = &.{
        4,
    },
    .rules = &.{
        .xmm_xmm_xmm_m32_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x21},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
    },
};
pub const vlddqu: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xF0},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .{.op = 0},    
                    .pp = .pF2,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vmaskmovdqu: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .xmm_xmm,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xF7},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vmaskmovpd: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .mxy_xy_xy,
        .xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x2F},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 2,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 2}} },    
        },
        .{    
            .opcode = &.{0x2D},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vmaskmovps: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .mxy_xy_xy,
        .xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x2E},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 2,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 2}} },    
        },
        .{    
            .opcode = &.{0x2C},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vmaxpd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x5F},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vmaxps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x5F},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vmaxsd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x5F},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .pF2,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vmaxss: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x5F},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .pF3,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vminpd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x5D},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vminps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x5D},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vminsd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x5D},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .pF2,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vminss: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x5D},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .pF3,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vmovapd: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xy_xy_mxy,
        .xy_mxy_xy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x28},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x29},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 1,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
    },
};
pub const vmovaps: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xy_xy_mxy,
        .xy_mxy_xy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x28},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .{.op = 0},    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x29},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .{.op = 0},    
                    .map = .map_0F,    
                    .r = 1,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
    },
};
pub const vmovd: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .r32_m32_xmm,
        .xmm_r32_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x7E},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .w = .w0,    
                    .r = 1,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
        .{    
            .opcode = &.{0x6E},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vmovddup: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xmm_xmm_m64,
        .ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x12},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .pF2,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x12},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .pF2,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vmovdqa: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xy_xy_mxy,
        .xy_mxy_xy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x6F},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x7F},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 1,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
    },
};
pub const vmovdqu: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xy_xy_mxy,
        .xy_mxy_xy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x6F},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .{.op = 0},    
                    .pp = .pF3,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x7F},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .{.op = 0},    
                    .pp = .pF3,    
                    .map = .map_0F,    
                    .r = 1,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
    },
};
pub const vmovhlps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x12},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vmovhpd: Instruction = .{
    .operands = &.{
        2,
        3,
    },
    .rules = &.{
        .m64_xmm,
        .xmm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x17},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 1,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
        .{    
            .opcode = &.{0x16},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vmovhps: Instruction = .{
    .operands = &.{
        2,
        3,
    },
    .rules = &.{
        .m64_xmm,
        .xmm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x17},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .map = .map_0F,    
                    .r = 1,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
        .{    
            .opcode = &.{0x16},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vmovlhps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x16},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vmovlpd: Instruction = .{
    .operands = &.{
        2,
        3,
    },
    .rules = &.{
        .m64_xmm,
        .xmm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x13},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 1,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
        .{    
            .opcode = &.{0x12},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vmovlps: Instruction = .{
    .operands = &.{
        2,
        3,
    },
    .rules = &.{
        .m64_xmm,
        .xmm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x13},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .map = .map_0F,    
                    .r = 1,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
        .{    
            .opcode = &.{0x12},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vmovmskpd: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .r32_xmm,
        .r32_ymm,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x50},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x50},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vmovmskps: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .r32_xmm,
        .r32_ymm,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x50},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x50},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vmovntdq: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .mxy_xy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xE7},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 1,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
    },
};
pub const vmovntdqa: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xmm_m128,
        .ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x2A},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x2A},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vmovntpd: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .mxy_xy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x2B},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 1,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
    },
};
pub const vmovntps: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .mxy_xy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x2B},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .{.op = 0},    
                    .map = .map_0F,    
                    .r = 1,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
    },
};
pub const vmovq: Instruction = .{
    .operands = &.{
        2,
        2,
        2,
        2,
    },
    .rules = &.{
        .r64_m64_xmm,
        .xmm_xmm_m64,
        .xmm_r64_m64,
        .xmm_m64_xmm,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x7E},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .w = .w1,    
                    .r = 1,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
        .{    
            .opcode = &.{0x7E},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .pF3,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x6E},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xD6},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 1,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
    },
};
pub const vmovsd: Instruction = .{
    .operands = &.{
        2,
        2,
        3,
        3,
    },
    .rules = &.{
        .m64_xmm,
        .xmm_m64,
        .xmm_xmm_xmm,
        .xmm_xmm_xmm,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x11},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .pF2,    
                    .map = .map_0F,    
                    .r = 1,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
        .{    
            .opcode = &.{0x10},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .pF2,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x11},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .pF2,    
                    .map = .map_0F,    
                    .r = 2,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 2}} },    
        },
        .{    
            .opcode = &.{0x10},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .pF2,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vmovshdup: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x16},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .{.op = 0},    
                    .pp = .pF3,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vmovsldup: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x12},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .{.op = 0},    
                    .pp = .pF3,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vmovss: Instruction = .{
    .operands = &.{
        2,
        2,
        3,
        3,
    },
    .rules = &.{
        .m32_xmm,
        .xmm_m32,
        .xmm_xmm_xmm,
        .xmm_xmm_xmm,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x11},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .pF3,    
                    .map = .map_0F,    
                    .r = 1,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
        .{    
            .opcode = &.{0x10},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .pF3,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x11},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .pF3,    
                    .map = .map_0F,    
                    .r = 2,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 2}} },    
        },
        .{    
            .opcode = &.{0x10},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .pF3,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vmovupd: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xy_xy_mxy,
        .xy_mxy_xy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x10},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x11},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 1,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
    },
};
pub const vmovups: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xy_xy_mxy,
        .xy_mxy_xy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x10},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .{.op = 0},    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x11},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .{.op = 0},    
                    .map = .map_0F,    
                    .r = 1,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
        },
    },
};
pub const vmpsadbw: Instruction = .{
    .operands = &.{
        4,
        4,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128_imm8,
        .ymm_ymm_ymm_m256_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x42},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
        .{    
            .opcode = &.{0x42},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
    },
};
pub const vmulpd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x59},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vmulps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x59},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vmulsd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x59},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .pF2,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vmulss: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x59},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .pF3,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vorpd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x56},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vorps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x56},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpabsb: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xmm_xmm_m128,
        .ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x1C},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x1C},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpabsd: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xmm_xmm_m128,
        .ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x1E},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x1E},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpabsw: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xmm_xmm_m128,
        .ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x1D},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x1D},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpackssdw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x6B},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x6B},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpacksswb: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x63},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x63},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpackusdw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x2B},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x2B},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpackuswb: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x67},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x67},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpaddb: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xFC},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xFC},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpaddd: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xFE},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xFE},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpaddq: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD4},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xD4},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpaddsb: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xEC},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xEC},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpaddsw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xED},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xED},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpaddusb: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDC},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xDC},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpaddusw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDD},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xDD},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpaddw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xFD},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xFD},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpalignr: Instruction = .{
    .operands = &.{
        4,
        4,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128_imm8,
        .ymm_ymm_ymm_m256_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
        .{    
            .opcode = &.{0x0F},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
    },
};
pub const vpand: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDB},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xDB},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpandn: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDF},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xDF},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpavgb: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xE0},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xE0},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpavgw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xE3},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xE3},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpblendw: Instruction = .{
    .operands = &.{
        4,
        4,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128_imm8,
        .ymm_ymm_ymm_m256_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0E},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
        .{    
            .opcode = &.{0x0E},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
    },
};
pub const vpcmpeqb: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x74},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x74},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpcmpeqd: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x76},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x76},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpcmpeqq: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x29},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x29},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpcmpeqw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x75},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x75},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpcmpestri: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_m128_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x61},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
    },
};
pub const vpcmpestrm: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_m128_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x60},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
    },
};
pub const vpcmpgtb: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x64},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x64},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpcmpgtd: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .p66,    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpcmpgtq: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x37},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x37},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpcmpgtw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x65},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x65},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpcmpistri: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_m128_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x63},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
    },
};
pub const vpcmpistrm: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_m128_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x62},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
    },
};
pub const vperm2f128: Instruction = .{
    .operands = &.{
        4,
    },
    .rules = &.{
        .ymm_ymm_ymm_m256_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x06},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
    },
};
pub const vpermilpd: Instruction = .{
    .operands = &.{
        3,
        3,
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
        .xmm_xmm_m128_imm8,
        .ymm_ymm_m256_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0D},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0D},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x05},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
        .{    
            .opcode = &.{0x05},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
    },
};
pub const vpermilps: Instruction = .{
    .operands = &.{
        3,
        3,
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
        .xmm_xmm_m128_imm8,
        .ymm_ymm_m256_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0C},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0C},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x04},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
        .{    
            .opcode = &.{0x04},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
    },
};
pub const vpextrb: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .r32_m8_xmm_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x14},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .w = .w0,    
                    .r = 1,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .imm1 = 2,    
        },
    },
};
pub const vpextrd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .r32_m32_xmm_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x16},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .w = .w0,    
                    .r = 1,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .imm1 = 2,    
        },
    },
};
pub const vpextrq: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .r64_m64_xmm_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x16},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .w = .w1,    
                    .r = 1,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .imm1 = 2,    
        },
    },
};
pub const vpextrw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .r32_xmm_imm8,
        .r32_m16_xmm_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xC5},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
        .{    
            .opcode = &.{0x15},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .w = .w0,    
                    .r = 1,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .imm1 = 2,    
        },
    },
};
pub const vphaddd: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x02},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x02},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vphaddsw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x03},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x03},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vphaddw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x01},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x01},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vphminposuw: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x41},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vphsubd: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x06},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x06},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vphsubsw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x07},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x07},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vphsubw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x05},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x05},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpinsrb: Instruction = .{
    .operands = &.{
        4,
    },
    .rules = &.{
        .xmm_xmm_r32_m8_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x20},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
    },
};
pub const vpinsrd: Instruction = .{
    .operands = &.{
        4,
    },
    .rules = &.{
        .xmm_xmm_r32_m32_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x22},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
    },
};
pub const vpinsrq: Instruction = .{
    .operands = &.{
        4,
    },
    .rules = &.{
        .xmm_xmm_r64_m64_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x22},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
    },
};
pub const vpinsrw: Instruction = .{
    .operands = &.{
        4,
    },
    .rules = &.{
        .xmm_xmm_r32_m16_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xC4},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
    },
};
pub const vpmaddubsw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x04},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x04},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpmaddwd: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xF5},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xF5},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpmaxsb: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x3C},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x3C},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpmaxsd: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x3D},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x3D},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpmaxsw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xEE},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xEE},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpmaxub: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDE},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xDE},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpmaxud: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x3F},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x3F},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpmaxuw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x3E},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x3E},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpminsb: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x38},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x38},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpminsd: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x39},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x39},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpminsw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xEA},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xEA},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpminub: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDA},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xDA},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpminud: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x3B},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x3B},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpminuw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x3A},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x3A},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpmovmskb: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .r32_xmm,
        .r32_ymm,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD7},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xD7},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpmovsxwq: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xmm_xmm_m32,
        .ymm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x24},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x24},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpmovsxbd: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xmm_xmm_m32,
        .ymm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x21},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x21},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpmovsxbq: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xmm_xmm_m16,
        .ymm_xmm_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x22},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x22},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpmovsxbw: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xmm_xmm_m64,
        .ymm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x20},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x20},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpmovsxdq: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xmm_xmm_m64,
        .ymm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x25},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x25},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpmovsxwd: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xmm_xmm_m64,
        .ymm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x23},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x23},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpmovzxbd: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xmm_xmm_m32,
        .ymm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x31},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x31},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpmovzxbq: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xmm_xmm_m16,
        .ymm_xmm_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x32},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x32},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpmovzxbw: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xmm_xmm_m64,
        .ymm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x30},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x30},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpmovzxdq: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xmm_xmm_m64,
        .ymm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x35},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x35},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpmovzxwd: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xmm_xmm_m64,
        .ymm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x33},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x33},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpmovzxwq: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xmm_xmm_m32,
        .ymm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x34},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x34},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpmuldq: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x28},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x28},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpmulhrsw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0B},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0B},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpmulhuw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xE4},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xE4},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpmulhw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xE5},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xE5},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpmulld: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x40},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x40},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpmullw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD5},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xD5},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpmuludq: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xF4},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xF4},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpor: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xEB},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xEB},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpsadbw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xF6},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xF6},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpshufb: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x00},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x00},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpshufd: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_m128_imm8,
        .ymm_ymm_m256_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x70},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
        .{    
            .opcode = &.{0x70},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
    },
};
pub const vpshufhw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_m128_imm8,
        .ymm_ymm_m256_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x70},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .pF3,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
        .{    
            .opcode = &.{0x70},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .pF3,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
    },
};
pub const vpshuflw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_m128_imm8,
        .ymm_ymm_m256_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x70},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .pF2,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
        .{    
            .opcode = &.{0x70},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .pF2,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
    },
};
pub const vpsignb: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x08},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x08},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpsignd: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0A},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x0A},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpsignw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x09},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x09},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpslld: Instruction = .{
    .operands = &.{
        3,
        3,
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_xmm_m128,
        .xmm_xmm_imm8,
        .ymm_ymm_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .pF2,    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .pF2,    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x72},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 0,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.fixed = 6}} },    
            .imm1 = 2,    
        },
        .{    
            .opcode = &.{0x72},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 0,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.fixed = 6}} },    
            .imm1 = 2,    
        },
    },
};
pub const vpslldq: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_imm8,
        .ymm_ymm_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x73},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 0,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.fixed = 7}} },    
            .imm1 = 2,    
        },
        .{    
            .opcode = &.{0x73},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 0,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.fixed = 7}} },    
            .imm1 = 2,    
        },
    },
};
pub const vpsllq: Instruction = .{
    .operands = &.{
        3,
        3,
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_xmm_m128,
        .xmm_xmm_imm8,
        .ymm_ymm_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{},    
            .prefix = .{    
                .mprefix = .pF3,    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x73},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 0,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.fixed = 6}} },    
            .imm1 = 2,    
        },
        .{    
            .opcode = &.{0x73},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 0,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.fixed = 6}} },    
            .imm1 = 2,    
        },
    },
};
pub const vpsllw: Instruction = .{
    .operands = &.{
        3,
        3,
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_xmm_m128,
        .xmm_xmm_imm8,
        .ymm_ymm_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xF1},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xF1},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x71},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 0,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.fixed = 6}} },    
            .imm1 = 2,    
        },
        .{    
            .opcode = &.{0x71},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 0,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.fixed = 6}} },    
            .imm1 = 2,    
        },
    },
};
pub const vpsrad: Instruction = .{
    .operands = &.{
        3,
        3,
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_xmm_m128,
        .xmm_xmm_imm8,
        .ymm_ymm_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xE2},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xE2},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x72},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 0,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.fixed = 4}} },    
            .imm1 = 2,    
        },
        .{    
            .opcode = &.{0x72},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 0,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.fixed = 4}} },    
            .imm1 = 2,    
        },
    },
};
pub const vpsraw: Instruction = .{
    .operands = &.{
        3,
        3,
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_xmm_m128,
        .xmm_xmm_imm8,
        .ymm_ymm_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xE1},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xE1},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x71},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 0,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.fixed = 4}} },    
            .imm1 = 2,    
        },
        .{    
            .opcode = &.{0x71},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 0,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.fixed = 4}} },    
            .imm1 = 2,    
        },
    },
};
pub const vpsrld: Instruction = .{
    .operands = &.{
        3,
        3,
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_xmm_m128,
        .xmm_xmm_imm8,
        .ymm_ymm_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD2},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xD2},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x72},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 0,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.fixed = 2}} },    
            .imm1 = 2,    
        },
        .{    
            .opcode = &.{0x72},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 0,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.fixed = 2}} },    
            .imm1 = 2,    
        },
    },
};
pub const vpsrldq: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_imm8,
        .ymm_ymm_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x73},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 0,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.fixed = 3}} },    
            .imm1 = 2,    
        },
        .{    
            .opcode = &.{0x73},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 0,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.fixed = 3}} },    
            .imm1 = 2,    
        },
    },
};
pub const vpsrlq: Instruction = .{
    .operands = &.{
        3,
        3,
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_xmm_m128,
        .xmm_xmm_imm8,
        .ymm_ymm_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD3},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xD3},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x73},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 0,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.fixed = 2}} },    
            .imm1 = 2,    
        },
        .{    
            .opcode = &.{0x73},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 0,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.fixed = 2}} },    
            .imm1 = 2,    
        },
    },
};
pub const vpsrlw: Instruction = .{
    .operands = &.{
        3,
        3,
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_xmm_m128,
        .xmm_xmm_imm8,
        .ymm_ymm_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD1},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xD1},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x71},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 0,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.fixed = 2}} },    
            .imm1 = 2,    
        },
        .{    
            .opcode = &.{0x71},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 0,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.fixed = 2}} },    
            .imm1 = 2,    
        },
    },
};
pub const vpsubb: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xF8},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xF8},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpsubd: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xFA},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xFA},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpsubq: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xFB},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xFB},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpsubsb: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xE8},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xE8},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpsubsw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xE9},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xE9},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpsubusb: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD8},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xD8},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpsubusw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD9},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xD9},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpsubw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xF9},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xF9},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vptest: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x17},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpunpckhbw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x68},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x68},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpunpckhdq: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x6A},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x6A},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpunpckhqdq: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x6D},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x6D},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpunpckhwd: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x69},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x69},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpunpcklbw: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x60},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x60},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpunpckldq: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x62},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x62},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpunpcklqdq: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x6C},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x6C},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpunpcklwd: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x61},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x61},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpxor: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xEF},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xEF},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vrcpps: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x53},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .{.op = 0},    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vrcpss: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x53},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .pF3,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vroundpd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_mxy_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x09},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
    },
};
pub const vroundps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_mxy_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x08},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
    },
};
pub const vroundsd: Instruction = .{
    .operands = &.{
        4,
    },
    .rules = &.{
        .xmm_xmm_xmm_m64_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0B},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
    },
};
pub const vroundss: Instruction = .{
    .operands = &.{
        4,
    },
    .rules = &.{
        .xmm_xmm_xmm_m32_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0A},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
    },
};
pub const vrsqrtps: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x52},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .{.op = 0},    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vrsqrtss: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x52},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .pF3,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vshufpd: Instruction = .{
    .operands = &.{
        4,
    },
    .rules = &.{
        .xy_xy_xy_mxy_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xC6},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
    },
};
pub const vshufps: Instruction = .{
    .operands = &.{
        4,
    },
    .rules = &.{
        .xy_xy_xy_mxy_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xC6},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
    },
};
pub const vsqrtpd: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x51},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vsqrtps: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x51},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .{.op = 0},    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vsqrtsd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x51},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .pF2,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vsqrtss: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x51},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .pF3,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vsubpd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x5C},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vsubps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x5C},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vsubsd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x5C},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .pF2,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vsubss: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x5C},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .pF3,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vtestpd: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0F},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vtestps: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x0E},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vucomisd: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .xmm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x2E},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vucomiss: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .xmm_xmm_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x2E},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vunpckhpd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x15},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vunpckhps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x15},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vunpcklpd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x14},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vunpcklps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x14},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vxorpd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x57},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vxorps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x57},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .map = .map_0F,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vaesdec: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDE},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xDE},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vaesdeclast: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDF},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xDF},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vaesenc: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDC},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xDC},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vaesenclast: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDD},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0xDD},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vaesimc: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDB},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vaeskeygenassist: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_m128_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDF},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
    },
};
pub const vgf2p8affineinvqb: Instruction = .{
    .operands = &.{
        4,
    },
    .rules = &.{
        .xy_xy_xy_mxy_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xCF},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
    },
};
pub const vgf2p8affineqb: Instruction = .{
    .operands = &.{
        4,
    },
    .rules = &.{
        .xy_xy_xy_mxy_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xCE},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
    },
};
pub const vgf2p8mulb: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xCF},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vbroadcasti128: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .ymm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x5A},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vextracti128: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_m128_ymm_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x39},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .w = .w0,    
                    .r = 1,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .imm1 = 2,    
        },
    },
};
pub const vgatherdpd: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_vm32x_xmm,
        .ymm_vm32x_ymm,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x92},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 2,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x92},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 2,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vgatherdps: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_vm32x_xmm,
        .ymm_vm32y_ymm,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x92},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 2,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x92},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 2,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vgatherqpd: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_vm64x_xmm,
        .ymm_vm64y_ymm,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x93},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 2,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x93},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 2,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vgatherqps: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_vm64x_xmm,
        .xmm_vm64y_xmm,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x93},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 2,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x93},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 2,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vinserti128: Instruction = .{
    .operands = &.{
        4,
    },
    .rules = &.{
        .ymm_ymm_xmm_m128_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x38},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
    },
};
pub const vpblendd: Instruction = .{
    .operands = &.{
        4,
        4,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128_imm8,
        .ymm_ymm_ymm_m256_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x02},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
        .{    
            .opcode = &.{0x02},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
    },
};
pub const vpbroadcastb: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xmm_xmm_m8,
        .ymm_xmm_m8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x78},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x78},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpbroadcastd: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xmm_xmm_m32,
        .ymm_xmm_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x58},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x58},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpbroadcastq: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xmm_xmm_m64,
        .ymm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x59},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x59},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpbroadcastw: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xmm_xmm_m16,
        .ymm_xmm_m16,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x79},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x79},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vperm2i128: Instruction = .{
    .operands = &.{
        4,
    },
    .rules = &.{
        .ymm_ymm_ymm_m256_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x46},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
    },
};
pub const vpermd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x36},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpermpd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .ymm_ymm_m256_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x01},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
    },
};
pub const vpermps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x16},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpermq: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .ymm_ymm_m256_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x00},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
            .imm1 = 2,    
        },
    },
};
pub const vpgatherdd: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_vm32x_xmm,
        .ymm_vm32y_ymm,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x90},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 2,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x90},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 2,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpgatherdq: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_vm32x_xmm,
        .ymm_vm32x_ymm,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x90},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 2,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x90},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 2,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpgatherqd: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_vm64x_xmm,
        .xmm_vm64y_xmm,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x91},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 2,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x91},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 2,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpgatherqq: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_vm64x_xmm,
        .ymm_vm64y_ymm,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x91},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 2,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x91},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 2,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpmaskmovd: Instruction = .{
    .operands = &.{
        3,
        3,
        3,
        3,
    },
    .rules = &.{
        .m128_xmm_xmm,
        .m256_ymm_ymm,
        .xmm_xmm_m128,
        .ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x8E},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 2,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 2}} },    
        },
        .{    
            .opcode = &.{0x8E},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 2,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 2}} },    
        },
        .{    
            .opcode = &.{0x8C},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x8C},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpmaskmovq: Instruction = .{
    .operands = &.{
        3,
        3,
        3,
        3,
    },
    .rules = &.{
        .m128_xmm_xmm,
        .m256_ymm_ymm,
        .xmm_xmm_m128,
        .ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x8E},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 2,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 2}} },    
        },
        .{    
            .opcode = &.{0x8E},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 2,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 2}} },    
        },
        .{    
            .opcode = &.{0x8C},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x8C},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpsllvd: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x47},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x47},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpsllvq: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x47},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x47},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpsravd: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x46},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x46},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpsrlvd: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x45},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x45},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpsrlvq: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
        .ymm_ymm_ymm_m256,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x45},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x45},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vcvtph2ps: Instruction = .{
    .operands = &.{
        2,
        2,
    },
    .rules = &.{
        .xmm_xmm_m64,
        .ymm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x13},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
        .{    
            .opcode = &.{0x13},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vcvtps2ph: Instruction = .{
    .operands = &.{
        3,
        3,
    },
    .rules = &.{
        .xmm_m64_xmm_imm8,
        .xmm_m128_ymm_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x1D},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .w = .w0,    
                    .r = 1,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .imm1 = 2,    
        },
        .{    
            .opcode = &.{0x1D},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .w = .w0,    
                    .r = 1,    
                    .x = 0,    
                    .b = 0,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 0}, .reg = .{.operand = 1}} },    
            .imm1 = 2,    
        },
    },
};
pub const vfmadd132pd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x98},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmadd132ps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x98},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmadd132sd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x99},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmadd132ss: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x99},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmadd213pd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xA8},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmadd213ps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xA8},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmadd213sd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xA9},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmadd213ss: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xA9},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmadd231pd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xB8},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmadd231ps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xB8},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmadd231sd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xB9},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmadd231ss: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xB9},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmaddsub132pd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x96},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmaddsub132ps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x96},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmaddsub213pd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xA6},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmaddsub213ps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xA6},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmaddsub231pd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xB6},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmaddsub231ps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xB6},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmsub132pd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x9A},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmsub132ps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x9A},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmsub132sd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x9B},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmsub132ss: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x9B},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmsub213pd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xAA},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmsub213ps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xAA},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmsub213sd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xAB},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmsub213ss: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xAB},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmsub231pd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xBA},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmsub231ps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xBA},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmsub231sd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xBB},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmsub231ss: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xBB},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmsubadd132pd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x97},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmsubadd132ps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x97},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmsubadd213pd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xA7},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmsubadd213ps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xA7},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmsubadd231pd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xB7},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfmsubadd231ps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xB7},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfnmadd132pd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x9C},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfnmadd132ps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x9C},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfnmadd132sd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x9D},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfnmadd132ss: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x9D},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfnmadd213pd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xAC},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfnmadd213ps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xAC},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfnmadd213sd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xAD},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfnmadd213ss: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xAD},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfnmadd231pd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xBC},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfnmadd231ps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xBC},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfnmadd231sd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xBD},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfnmadd231ss: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xBD},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfnmsub132pd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x9E},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfnmsub132ps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x9E},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfnmsub132sd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x9F},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfnmsub132ss: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x9F},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfnmsub213pd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xAE},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfnmsub213ps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xAE},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfnmsub213sd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xAF},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfnmsub213ss: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xAF},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfnmsub231pd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xBE},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfnmsub231ps: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xBE},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfnmsub231sd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m64,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xBF},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vfnmsub231ss: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m32,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xBF},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpclmulqdq: Instruction = .{
    .operands = &.{
        4,
        4,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128_imm8,
        .ymm_ymm_ymm_m256_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x44},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
        .{    
            .opcode = &.{0x44},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
    },
};
pub const vpmadd52huq: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xB5},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpmadd52luq: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xB4},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w1,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vsha512msg1: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .ymm_xmm,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xCC},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .pF2,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vsha512msg2: Instruction = .{
    .operands = &.{
        2,
    },
    .rules = &.{
        .ymm_ymm,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xCD},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .l = .l1,    
                    .pp = .pF2,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 1,    
                    .b = 1,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 1}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vsha512rnds2: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .ymm_ymm_xmm,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xCB},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l1,    
                    .pp = .pF2,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vsm3msg1: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDA},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vsm3msg2: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDA},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vsm3rnds2: Instruction = .{
    .operands = &.{
        4,
    },
    .rules = &.{
        .xmm_xmm_xmm_m128_imm8,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDE},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .l0,    
                    .pp = .p66,    
                    .map = .map_0F_3A,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
            .imm1 = 3,    
        },
    },
};
pub const vsm4key4: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDA},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .pF3,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vsm4rnds4: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xDA},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .pF2,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpdpbusd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x50},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpdpbusds: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x51},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpdpwssd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x52},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpdpwssds: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x53},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpdpbssd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x50},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .pF2,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpdpbssds: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x51},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .pF2,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpdpbsud: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x50},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .pF3,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpdpbsuds: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x51},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .pF3,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpdpbuud: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x50},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpdpbuuds: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0x51},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpdpwsud: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD2},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .pF3,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpdpwsuds: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD3},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .pF3,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpdpwusd: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD2},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpdpwusds: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD3},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .pp = .p66,    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpdpwuud: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD2},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
pub const vpdpwuuds: Instruction = .{
    .operands = &.{
        3,
    },
    .rules = &.{
        .xy_xy_xy_mxy,
    },
    .encodings = &.{
        .{    
            .opcode = &.{0xD3},    
            .prefix = .{    
                .prefix = .{.vex = .{    
                    .vvvv = 1,    
                    .l = .{.op = 0},    
                    .map = .map_0F_38,    
                    .w = .w0,    
                    .r = 0,    
                    .x = 2,    
                    .b = 2,    
                }}    
            },    
            .operandEncoding = .{.modrm = .{.rm = .{.operand = 2}, .reg = .{.operand = 0}} },    
        },
    },
};
//END_EAT
// zig fmt: on
