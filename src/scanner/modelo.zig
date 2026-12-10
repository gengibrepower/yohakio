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
    req: []const Mensagem,
    events: []const Mensagem,
    enums: []const WaylandEnum,
};

pub const Mensagem = struct {
    name: []const u8,
    since: u32,
    destructor: bool,
    args: []const WaylandArg,
};

pub const WaylandArg = struct {
    nome: []const u8,
    type: ArgTypes,
    interface: ?[]const u8,
    allow_null: bool,
    arg_enum_name: ?[]const u8,
    arg_enum: ?*const WaylandEnum,
};

pub const WaylandEnum = struct {
    name: []const u8,
    bitfield: bool,
    entries: []const Entry,
};

pub const Entry = struct {
    name: []const u8,
    value: u32,
};

