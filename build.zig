const std = @import("std");

pub fn build(b: *std.Build) void {
    const target = b.standardTargetOptions(.{});
    const optimize = b.standardOptimizeOption(.{});

    const mod = b.addModule("zasm", .{
        .root_source_file = b.path("src/root.zig"),
        .target = target,
        .optimize = optimize,
    });

    const lib = b.addLibrary(.{
        .name = "zasm",
        .root_module = mod,
    });

    b.installArtifact(lib);
    const docs = b.addInstallDirectory(.{
        .source_dir = lib.getEmittedDocs(),
        .install_dir = .prefix,
        .install_subdir = "docs",
    });

    const docs_step = b.step("docs", "Generate HTML documentation");
    docs_step.dependOn(&docs.step);

    const test_step = b.step("test", "Run all tests");
    const tests = b.addTest(.{
        .root_module = mod,
    });

    const test_run = b.addRunArtifact(tests);
    test_run.has_side_effects = true;
    test_run.stdio = .inherit;

    test_step.dependOn(&test_run.step);

    //zig build run-ffi zig build run-jit zig build examples
    const examples_step = b.step("examples", "Build all examples");

    const examples = [_][]const u8{  "jit" };
    for (examples) |name| {
        const exe = b.addExecutable(.{
            .name = name,
            .root_module = b.createModule(.{
                .root_source_file = b.path(b.fmt("examples/{s}.zig", .{name})),
                .target = target,
                .optimize = optimize,
                .imports = &.{
                    .{ .name = "zasm", .module = mod },
                },
                .link_libc = true,
            }),
        });
        const install = b.addInstallArtifact(exe, .{});
        examples_step.dependOn(&install.step);

        const run = b.addRunArtifact(exe);
        run.step.dependOn(&install.step);
        run.addPassthruArgs();

        const run_step = b.step(
            b.fmt("run-{s}", .{name}),
            b.fmt("Run the {s} example", .{name}),
        );
        run_step.dependOn(&run.step);
    }
}
