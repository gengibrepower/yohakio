const std = @import("std");

const ArgTypes = enum {
    i32,
    u32,
    f32,
    []const u8,
    u32,
    u32,
    []const,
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
    arg_enum: ?WaylandEnum,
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

