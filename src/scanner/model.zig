const std = @import("std");

pub const ArgTypes = enum {
    int,
    uint,
    fixed,
    string,
    object,
    new_id,
    array,
    fd,
};

pub const Protocol = struct {
    name: []const u8,
    wayland_interface: []const WaylandInterface,
};

pub const WaylandInterface = struct {
    name: []const u8,
    version: u32,
    req: []const Message,
    events: []const Message,
    enums: []const WaylandEnum,
};

pub const Message = struct {
    name: []const u8,
    since: u32,
    destructor: bool,
    args: []const WaylandArg,
};

pub const WaylandArg = struct {
    name: []const u8,
    type: ArgTypes,
    interface: ?[]const u8,
    allow_null: bool,
    arg_enum_name: ?[]const u8,
    arg_enum: ?*const WaylandEnum,
};

pub const WaylandEnum = struct {
    name: []const u8,
    bitfield: bool,
    entries: [] Entry,
};

pub const Entry = struct {
    name: []const u8,
    value: u32,
};

pub const Diagnostic = struct {
    line: u32 = 0,
};

pub fn parse(allocator: std.mem.Allocator, source: []const u8, diagnostic: *Diagnostic) !Protocol {
    _ = allocator;
    _ = source;
    _ = diagnostic;
    return error.NotImplemented;
}

