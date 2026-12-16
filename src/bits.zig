//! Internal module that provides helpers in maniuplating bits 

/// Sets a bit in a u8 to 1 or 0 
pub inline fn setBit(value: *u8, bit: u3, to: u1) void {
    const mask = @as(u8, 1) << bit;
    if (to == 1)
        value.* |= mask
    else
        value.* &= ~mask;
}

/// Gets a bit from a u8 
pub inline fn getBit(value: u8, index: u3) u1 {
    return @truncate(value >> index);
}

/// Gets the rex bit from a register(u5)
pub inline fn getRex(reg: u5) u1{
    return @truncate(reg >> 3);
}

/// Gets evex extension bit
pub inline fn getEvex(reg: u5) u1{
    return @truncate(reg >> 4);
}
