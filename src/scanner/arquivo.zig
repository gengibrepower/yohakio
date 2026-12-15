// <interface name="wl_shell" version="1">
//   <enum name="error">
//     <entry name="role" value="0" summary="given wl_surface has another role"/>
//   </enum>
//
//   <request name="get_shell_surface">
//     <arg name="id" type="new_id" interface="wl_shell_surface" summary="shell surface to create"/>
//     <arg name="surface" type="object" interface="wl_surface" summary="surface to be given the shell surface role"/>
//   </request>
// </interface>

pub const wl_shell = struct {
    pub const name = "wl_shell";
    pub const version = 1;

    pub const @"error" = enum(u32) {
        role = 0,
        _,
    };

    pub const requests = [_]MessageSpec{
        .{
            .name = "get_shell_surface",
            .since = 1,
            .destructor = false,
            .args = &.{
                .{ .name = "id", .type = .new_id, .interface = "wl_shell_surface" },
                .{ .name = "surface", .type = .object, .interface = "wl_surface" },
            },
        },
    };

    pub const events = [_]MessageSpec{};
};

pub const MessageSpec = struct {
    name: []const u8,
    since: u32,
    destructor: bool,
    args: []const WaylandArgSpec,
};

pub const WaylandArgSpec = struct {
    name: []const u8,
    type: ArgTypesSpec,
    interface: ?[]const u8 = null,
    arg_enum_name: ?[]const u8 = null,
    allow_null: bool = false,
    arg_enum: ?*const WaylandEnumSpec = null,
};

pub const ArgTypesSpec = enum {
    int,
    uint,
    fixed,
    string,
    object,
    new_id,
    array,
    fd,
};

pub const WaylandEnumSpec = struct {
    name: []const u8,
    bitfield: bool,
    entries: []const EntrySpec,
};

pub const EntrySpec = struct {
    name: []const u8,
    value: u32,
};
