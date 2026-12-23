const std = @import("std");
const zasm = @import("zasm");

/// A tagged union containing the VMs instructions.
const Instruction = union(enum) {
    /// Pushes a u64 onto the stack.
    push: u64,
    /// Pops two values, adds them, and pushes the result.
    add,
    /// Pops b, then a, and pushes a - b.
    sub,
    /// Duplicates the top value.
    dup,
    /// Pops two values and pushes 1 if they're equal, otherwise 0.
    eq,
    /// Jumps to the instruction at this index.
    jmp: usize,
    /// Pops a value and jumps if it's non-zero(true).
    jmp_if_true: usize,
    /// Pops a value and jumps if it's zero(false).
    jmp_if_false: usize,
    /// Pops a value and prints it.
    print,
};

/// Global writer, not a good practice but makes things easier.
var writer: *std.Io.Writer = undefined;

fn printint(int: u64) callconv(.{ .x86_64_sysv = .{} }) void {
    writer.print("{d}\n", .{int}) catch {};
}

const VM = struct {
    const STACK_SIZE = 100;
    stack: [STACK_SIZE]u64,
    sp: u8,

    instructions: []const Instruction,
    ip: usize,

    pub fn init(instructions: []const Instruction) VM {
        return .{
            .stack = undefined,
            .sp = 0,
            .instructions = instructions,
            .ip = 0,
        };
    }

    pub fn run(self: *VM) !void {
        while (self.ip < self.instructions.len) {
            switch (self.instructions[self.ip]) {
                .push => |v| {
                    self.stack[self.sp] = v;
                    self.sp += 1;
                },
                .add => {
                    self.sp -= 1;
                    self.stack[self.sp - 1] +%= self.stack[self.sp];
                },
                .sub => {
                    self.sp -= 1;
                    self.stack[self.sp - 1] -%= self.stack[self.sp];
                },
                .dup => {
                    self.stack[self.sp] = self.stack[self.sp - 1];
                    self.sp += 1;
                },
                .eq => {
                    self.sp -= 1;
                    self.stack[self.sp - 1] = @intFromBool(self.stack[self.sp - 1] == self.stack[self.sp]);
                },
                .jmp => |p| {
                    self.ip = p;
                    continue;
                },
                .jmp_if_true => |p| {
                    self.sp -= 1;
                    if (self.stack[self.sp] != 0) {
                        self.ip = p;
                        continue;
                    }
                },
                .jmp_if_false => |p| {
                    self.sp -= 1;
                    if (self.stack[self.sp] == 0) {
                        self.ip = p;
                        continue;
                    }
                },
                .print => {
                    self.sp -= 1;
                    try writer.print("{}\n", .{self.stack[self.sp]});
                },
            }
            self.ip += 1;
        }
        try writer.flush();
    }

    pub fn jit(self: *VM, allocator: std.mem.Allocator) !void {
        var a: zasm.Assembler = .init(allocator);
        defer a.deinit();

        // Define some constant since we will be using these alot.
        const rbx: zasm.Operand = .{ .register = .rbx };
        const rax: zasm.Operand = .{ .register = .rax };
        const rdi: zasm.Operand = .{ .register = .rdi };
        const eight: zasm.Operand = .{ .immediate = .{ .size = .byte, .int = 8 } };
        const zero: zasm.Operand = .{ .immediate = .{ .size = .byte, .int = 0 } };
        const top: zasm.Operand = .{ .memory = .{ .base = .rbx, .size = .qword } };
        const below: zasm.Operand = .{ .memory = .{ .base = .rbx, .size = .qword, .displacement = -8 } };

        // Save rbx, and mov the stack into rbx
        try a.appendRaw(comptime zasm.Assembler.emitComptime(.push, &.{.{ .register = .rbx }}, .{}));
        try a.emit(.movabs, &.{
            .{ .register = .rbx },
            .{ .immediate = .{
                .size = .qword,
                .int = @bitCast(@intFromPtr(&self.stack)),
            } },
        }, .{});

        // Create all labels, start from 0
        for (0..self.instructions.len) |_| {
            _ = try a.newLabel();
        }

        for (self.instructions, 0..) |instr, lab| {
            // bind the labels to their position
            try a.bind(lab);

            switch (instr) {
                .push => |v| {
                    //movabs rax, value
                    //mov [rbx], rax
                    //add rbx, 8
                    try a.emit(.movabs, &.{ rax, .{ .immediate = .{ .size = .qword, .int = @bitCast(v) } } }, .{});
                    try a.appendRaw(
                        comptime zasm.Assembler.emitComptime(.mov, &.{ top, rax }, .{}) ++
                        zasm.Assembler.emitComptime(.add, &.{ rbx, eight }, .{})
                    );
                },
                .add => {
                    //sub rbx, 8
                    //mov rax, [rbx]
                    //add [rbx-8], rax

                    try a.appendRaw(
                        comptime zasm.Assembler.emitComptime(.sub, &.{ rbx, eight }, .{}) ++
                        zasm.Assembler.emitComptime(.mov, &.{ rax, top }, .{}) ++
                        zasm.Assembler.emitComptime(.add, &.{ below, rax }, .{})
                    );
                },
                .sub => {
                    //sub rbx, 8
                    //mov rax, [rbx]
                    //sub [rbx-8], rax
                    try a.appendRaw(
                        comptime zasm.Assembler.emitComptime(.sub, &.{ rbx, eight }, .{}) ++
                        zasm.Assembler.emitComptime(.mov, &.{ rax, top }, .{}) ++
                        zasm.Assembler.emitComptime(.sub, &.{ below, rax }, .{})
                    );
                },
                .dup => {
                    //mov rax, [rbx-8]
                    //mov [rbx], rax
                    //add rbx, 8

                    try a.appendRaw(
                        comptime zasm.Assembler.emitComptime(.mov, &.{ rax, below }, .{}) ++
                        zasm.Assembler.emitComptime(.mov, &.{ top, rax }, .{}) ++
                        zasm.Assembler.emitComptime(.add, &.{ rbx, eight }, .{})
                    );
                },
                .eq => {
                    //sub rbx, 8
                    //mov rax, [rbx]
                    //cmp [rbx-8], rax
                    //setz al
                    //movzx eax, al
                    //mov [rbx-8], rax

                    try a.appendRaw(
                        comptime zasm.Assembler.emitComptime(.sub, &.{ rbx, eight }, .{}) ++
                        zasm.Assembler.emitComptime(.mov, &.{ rax, top }, .{}) ++
                        zasm.Assembler.emitComptime(.cmp, &.{ below, rax }, .{}) ++
                        zasm.Assembler.emitComptime(.setz, &.{.{ .register = .al }}, .{}) ++
                        zasm.Assembler.emitComptime(.movzx, &.{ rax, .{ .register = .al } }, .{}) ++
                        zasm.Assembler.emitComptime(.mov, &.{ below, rax }, .{})
                    );
                },
                .jmp => |l| {
                    // jmp <label>
                    try a.emit(.jmp, &.{zasm.Assembler.REL32}, .{});
                    try a.patch(l, .rel32);
                },
                .jmp_if_true => |l| {
                    //sub rbx, 8
                    //cmp qword [rbx], 0
                    //jnz label
                    try a.appendRaw(
                        comptime zasm.Assembler.emitComptime(.sub, &.{ rbx, eight }, .{}) ++
                        zasm.Assembler.emitComptime(.cmp, &.{ top, zero }, .{})
                    );
                    try a.emit(.jnz, &.{zasm.Assembler.REL32}, .{});
                    try a.patch(l, .rel32);
                },
                .jmp_if_false => |l| {
                    //sub rbx, 8
                    //cmp qword [rbx], 0
                    //jz label
                    try a.appendRaw(
                        comptime zasm.Assembler.emitComptime(.sub, &.{ rbx, eight }, .{}) ++
                        zasm.Assembler.emitComptime(.cmp, &.{ top, zero }, .{})
                    );
                    try a.emit(.jz, &.{zasm.Assembler.REL32}, .{});
                    try a.patch(l, .rel32);
                },
                .print => {
                    //sub rbx, 8
                    //mov rdi, [rbx]
                    //movabs rax, printfunc
                    //call rax
                    try a.appendRaw(
                        comptime zasm.Assembler.emitComptime(.sub, &.{ rbx, eight }, .{}) ++
                        zasm.Assembler.emitComptime(.mov, &.{ rdi, top }, .{})
                    );
                    try a.emit(.movabs, &.{ rax, .{ .immediate = .{
                        .size = .qword,
                        .int = @bitCast(@intFromPtr(&printint)),
                    } } }, .{});
                    try a.appendRaw(comptime zasm.Assembler.emitComptime(.call, &.{rax}, .{}));
                },
            }
        }
        try a.appendRaw(
            comptime zasm.Assembler.emitComptime(.pop, &.{.{ .register = .rbx }}, .{}) ++ 
            zasm.Assembler.emitComptime(.ret, &.{}, .{})
        );

        // Convert into read executable memory.
        const code = try a.take();
        defer code.deinit();

        // Call generated assembly
        code.function(*const fn () void)();
        try writer.flush();
    }
};

pub fn main(init: std.process.Init) !void {
    var buffer: [1024]u8 = undefined;
    var stdoutwriter = std.Io.File.stdout().writer(init.io, &buffer);
    writer = &stdoutwriter.interface;
    const program: []const Instruction = &.{
        .{ .push = 500_000_000 },
        .{ .push = 1 },
        .sub,
        .dup,
        .{ .jmp_if_true = 1 },
    };
    var vm: VM = .init(program);
    try vm.jit(init.gpa);
}
