//! Internal module used to allocate, free, and protect memory across multiple platforms.
const std = @import("std");
const builtin = @import("builtin");

const windows = if (builtin.os.tag == .windows)
    struct {
        pub extern "kernel32" fn VirtualAlloc(addr: ?*anyopaque, size: usize, kind: u32, protect: u32) callconv(.winapi) ?[*]u8;
        pub extern "kernel32" fn VirtualFree(addr: *anyopaque, size: usize, kind: u32) callconv(.winapi) std.os.windows.BOOL;
        pub extern "kernel32" fn VirtualProtect(addr: *anyopaque, size: usize, protect: u32, old: *u32) callconv(.winapi) std.os.windows.BOOL;

        pub const MEM_COMMIT: u32 = 0x1000;
        pub const MEM_RESERVE: u32 = 0x2000;
        pub const MEM_DECOMMIT: u32 = 0x4000;
        pub const MEM_RELEASE: u32 = 0x8000;

        pub const PAGE_NOACCESS: u32 = 0x01;
        pub const PAGE_READONLY: u32 = 0x02;
        pub const PAGE_READWRITE: u32 = 0x04;
        pub const PAGE_EXECUTE_READ: u32 = 0x20;
    }
else {};

/// Allocates memory with read and write permissions.
///
/// `size` - Requested allocation size, rounded up to the nearest system page size.
pub fn alloc(size: usize) ![]u8 {
    const page_size = if(size == 0) std.heap.pageSize()
    else std.mem.alignForward(usize, size, std.heap.pageSize());
    if (builtin.os.tag == .windows) {
        const memory = windows.VirtualAlloc(null, page_size, windows.MEM_COMMIT | windows.MEM_RESERVE, windows.PAGE_READWRITE);
        if (memory)|mem| 
            return mem[0..page_size]
        else return error.AllocationFailed;
    } else {
        const memory = std.posix.mmap(
            null,
            page_size,
            .{
                .READ = true,
                .WRITE = true,
            },
            .{
                .ANONYMOUS = true,
                .TYPE = .PRIVATE,
            },
            -1,
            0,
        ) catch return error.AllocationFailed;
        return memory;
    }
}
/// Changes the permissions of the memory allocated by `alloc`
/// to read and execute.
pub fn protect(ptr: []u8) !void {
    if (builtin.os.tag == .windows) {
        var old: u32 = undefined;
        if(windows.VirtualProtect(ptr.ptr, ptr.len, windows.PAGE_EXECUTE_READ, &old) == .FALSE) return error.ProtectFailed;
    } else {
        if(std.posix.errno(std.posix.system.mprotect(ptr.ptr, ptr.len, .{.EXEC = true, .READ = true})) != .SUCCESS) return error.ProtectFailed;
    }
}

/// Frees memory allocated by `alloc`
pub fn free(ptr: []u8) void {
    if (builtin.os.tag == .windows) {
        _ = windows.VirtualFree(ptr.ptr, ptr.len, windows.MEM_RELEASE);
    } else {
        std.posix.munmap(@alignCast(ptr));
    }
}

test "allocation and protect test" {
    const mem = try alloc(40);
    try std.testing.expect(mem.len == std.heap.pageSize());

    const code = [_]u8{
        0xB8, 0x08, 0x00, 0x00, 0x00, // mov eax, 8
        0xC3,                         // ret
    };

    @memcpy(mem[0..code.len], &code);
    try protect(mem);
    
    const func: *const fn () callconv(.c) u32 = @ptrCast(@alignCast(mem.ptr));
    const result = func();
    
    try std.testing.expect(result == 8);
    
    free(mem);
}
