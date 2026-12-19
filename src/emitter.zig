//! This module provides tools for emitting instruction encoding.
//!
const std = @import("std");

/// x86_64 legacy prefixes. 
pub const LegacyPrefixes = struct{
    // prefix group 1
    pub const LOCK: u8 = 0xF0;
    pub const REPNE: u8 = 0xF2;
    pub const REP: u8 = 0xF3;

    // prefix group 2 
    pub const CsSegOvr: u8 = 0x2E;
    pub const SsSegOvr: u8 = 0x36;
    pub const DsSegOvr: u8 = 0x3E;
    pub const EsSegOvr: u8 = 0x26;
    pub const FsSegOvr: u8 = 0x64;
    pub const GsSegOvr: u8 = 0x65;

    /// Branch Hints are not well supported on modern systems
    pub const BranchNotTaken: u8 = 0x2E;
    /// Branch Hints are not well supported on modern systems
    pub const BranchTaken: u8 = 0x3E;

    // preifx group 3 
    pub const OperandOverride: u8 = 0x67; 

    // preifx group 4 
    pub const AddressSizeOverride: u8 = 0x67;
};

test "Rex"{

}
