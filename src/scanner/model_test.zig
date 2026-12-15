const std = @import("std");
const model = @import("model.zig");

const Fixture = struct {
    arena: std.heap.ArenaAllocator,
    diagnostic: model.Diagnostic = .{},

    fn init() Fixture {
        return .{ .arena = std.heap.ArenaAllocator.init(std.testing.allocator) };
    }

    fn deinit(fixture: *Fixture) void {
        fixture.arena.deinit();
    }

    fn run(fixture: *Fixture, source: []const u8) !model.Protocol {
        return model.parse(fixture.arena.allocator(), source, &fixture.diagnostic);
    }

    fn fail(fixture: *Fixture, source: []const u8) !void {
        if (fixture.run(source)) |_| {
            return error.TestExpectedError;
        } else |_| {}
    }
};

fn findInterface(protocol: model.Protocol, name: []const u8) !model.WaylandInterface {
    for (protocol.wayland_interfaces) |i| {
        if (std.mem.eql(u8, i.name, name)) return i;
    }
    return error.TestInterfaceNotFound;
}

test "reads the protocol name and each interface with its version, in file order" {
    var t = Fixture.init();
    defer t.deinit();
    const p = try t.run(
        \\<?xml version="1.0" encoding="UTF-8"?>
        \\<protocol name="test">
        \\  <interface name="first" version="7"/>
        \\  <interface name="second" version="1">
        \\  </interface>
        \\</protocol>
    );
    try std.testing.expectEqualStrings("test", p.name);
    try std.testing.expectEqual(2, p.wayland_interfaces.len);
    try std.testing.expectEqualStrings("first", p.wayland_interfaces[0].name);
    try std.testing.expectEqual(7, p.wayland_interfaces[0].version);
    try std.testing.expectEqualStrings("second", p.wayland_interfaces[1].name);
    try std.testing.expectEqual(1, p.wayland_interfaces[1].version);
}

test "interleaved requests and events go to separate lists, each in XML order" {
    var t = Fixture.init();
    defer t.deinit();
    const p = try t.run(
        \\<protocol name="test">
        \\  <interface name="surface" version="7">
        \\    <request name="destroy" type="destructor"/>
        \\    <request name="commit"/>
        \\    <event name="enter"/>
        \\    <enum name="error"><entry name="bad" value="0"/></enum>
        \\    <event name="leave"/>
        \\    <request name="set_buffer_transform" since="2"/>
        \\  </interface>
        \\</protocol>
    );
    const i = p.wayland_interfaces[0];
    try std.testing.expectEqual(3, i.requests.len);
    try std.testing.expectEqualStrings("destroy", i.requests[0].name);
    try std.testing.expectEqualStrings("commit", i.requests[1].name);
    try std.testing.expectEqualStrings("set_buffer_transform", i.requests[2].name);
    try std.testing.expectEqual(2, i.events.len);
    try std.testing.expectEqualStrings("enter", i.events[0].name);
    try std.testing.expectEqualStrings("leave", i.events[1].name);
    try std.testing.expectEqual(1, i.enums.len);
}

test "copies since and defaults it to 1" {
    var t = Fixture.init();
    defer t.deinit();
    const p = try t.run(
        \\<protocol name="test">
        \\  <interface name="a" version="5">
        \\    <request name="old"/>
        \\    <request name="new" since="5"/>
        \\    <event name="new_event" since="3"/>
        \\  </interface>
        \\</protocol>
    );
    const i = p.wayland_interfaces[0];
    try std.testing.expectEqual(1, i.requests[0].since);
    try std.testing.expectEqual(5, i.requests[1].since);
    try std.testing.expectEqual(3, i.events[0].since);
}

test "marks the destructor and only it" {
    var t = Fixture.init();
    defer t.deinit();
    const p = try t.run(
        \\<protocol name="test">
        \\  <interface name="a" version="1">
        \\    <request name="destroy" type="destructor"/>
        \\    <request name="commit"/>
        \\  </interface>
        \\</protocol>
    );
    const i = p.wayland_interfaces[0];
    try std.testing.expect(i.requests[0].destructor);
    try std.testing.expect(!i.requests[1].destructor);
}

test "reads the 8 argument types, in order" {
    var t = Fixture.init();
    defer t.deinit();
    const p = try t.run(
        \\<protocol name="test">
        \\  <interface name="a" version="1">
        \\    <request name="everything">
        \\      <arg name="i" type="int"/>
        \\      <arg name="u" type="uint"/>
        \\      <arg name="f" type="fixed"/>
        \\      <arg name="s" type="string"/>
        \\      <arg name="o" type="object" interface="b"/>
        \\      <arg name="n" type="new_id" interface="b"/>
        \\      <arg name="a" type="array"/>
        \\      <arg name="d" type="fd"/>
        \\    </request>
        \\  </interface>
        \\  <interface name="b" version="1"/>
        \\</protocol>
    );
    const args = p.wayland_interfaces[0].requests[0].args;
    const expected = [_]model.ArgTypes{ .int, .uint, .fixed, .string, .object, .new_id, .array, .fd };
    try std.testing.expectEqual(expected.len, args.len);
    for (expected, args) |arg_type, arg| {
        try std.testing.expectEqual(arg_type, arg.type);
    }
    try std.testing.expectEqualStrings("i", args[0].name);
    try std.testing.expectEqualStrings("d", args[7].name);
}

test "an unknown argument type is an error" {
    var t = Fixture.init();
    defer t.deinit();
    try t.fail(
        \\<protocol name="test">
        \\  <interface name="a" version="1">
        \\    <request name="r"><arg name="x" type="double"/></request>
        \\  </interface>
        \\</protocol>
    );
}

test "reads interface and allow-null, and leaves them empty when missing" {
    var t = Fixture.init();
    defer t.deinit();
    const p = try t.run(
        \\<protocol name="test">
        \\  <interface name="a" version="1">
        \\    <request name="attach">
        \\      <arg name="buffer" type="object" interface="b" allow-null="true"/>
        \\      <arg name="x" type="int"/>
        \\    </request>
        \\  </interface>
        \\  <interface name="b" version="1"/>
        \\</protocol>
    );
    const args = p.wayland_interfaces[0].requests[0].args;
    try std.testing.expectEqualStrings("b", args[0].interface.?);
    try std.testing.expect(args[0].allow_null);
    try std.testing.expectEqual(null, args[1].interface);
    try std.testing.expect(!args[1].allow_null);
    try std.testing.expectEqual(null, args[1].arg_enum_name);
    try std.testing.expectEqual(null, args[1].arg_enum);
}

test "a new_id without interface becomes four arguments: uint, string, uint and new_id" {
    var t = Fixture.init();
    defer t.deinit();
    const p = try t.run(
        \\<protocol name="test">
        \\  <interface name="wl_registry" version="1">
        \\    <request name="bind">
        \\      <arg name="name" type="uint"/>
        \\      <arg name="id" type="new_id"/>
        \\    </request>
        \\  </interface>
        \\</protocol>
    );
    const args = p.wayland_interfaces[0].requests[0].args;
    try std.testing.expectEqual(4, args.len);
    try std.testing.expectEqual(model.ArgTypes.uint, args[0].type);
    try std.testing.expectEqual(model.ArgTypes.string, args[1].type);
    try std.testing.expectEqual(model.ArgTypes.uint, args[2].type);
    try std.testing.expectEqual(model.ArgTypes.new_id, args[3].type);
    try std.testing.expectEqualStrings("name", args[0].name);
    try std.testing.expectEqualStrings("id", args[3].name);
    try std.testing.expectEqual(null, args[3].interface);
}

test "a new_id with interface stays a single argument" {
    var t = Fixture.init();
    defer t.deinit();
    const p = try t.run(
        \\<protocol name="test">
        \\  <interface name="a" version="1">
        \\    <request name="create_surface">
        \\      <arg name="id" type="new_id" interface="b"/>
        \\    </request>
        \\  </interface>
        \\  <interface name="b" version="1"/>
        \\</protocol>
    );
    const args = p.wayland_interfaces[0].requests[0].args;
    try std.testing.expectEqual(1, args.len);
    try std.testing.expectEqualStrings("b", args[0].interface.?);
}

test "reads enums with decimal and hexadecimal values and marks the bitfield" {
    var t = Fixture.init();
    defer t.deinit();
    const p = try t.run(
        \\<protocol name="test">
        \\  <interface name="a" version="1">
        \\    <enum name="format">
        \\      <entry name="argb8888" value="0"/>
        \\      <entry name="c8" value="0x20203843"/>
        \\    </enum>
        \\    <enum name="resize" bitfield="true">
        \\      <entry name="none" value="0"/>
        \\      <entry name="top" value="1"/>
        \\      <entry name="left" value="4"/>
        \\      <entry name="top_left" value="5"/>
        \\    </enum>
        \\    <enum name="transform">
        \\      <entry name="90" value="1"/>
        \\    </enum>
        \\  </interface>
        \\</protocol>
    );
    const enums = p.wayland_interfaces[0].enums;
    try std.testing.expectEqual(3, enums.len);

    try std.testing.expectEqualStrings("format", enums[0].name);
    try std.testing.expect(!enums[0].bitfield);
    try std.testing.expectEqual(2, enums[0].entries.len);
    try std.testing.expectEqualStrings("argb8888", enums[0].entries[0].name);
    try std.testing.expectEqual(0, enums[0].entries[0].value);
    try std.testing.expectEqual(0x20203843, enums[0].entries[1].value);

    try std.testing.expect(enums[1].bitfield);
    try std.testing.expectEqual(4, enums[1].entries.len);
    try std.testing.expectEqualStrings("none", enums[1].entries[0].name);
    try std.testing.expectEqualStrings("top_left", enums[1].entries[3].name);
    try std.testing.expectEqual(5, enums[1].entries[3].value);

    try std.testing.expectEqualStrings("90", enums[2].entries[0].name);
}

test "resolves a local enum by name" {
    var t = Fixture.init();
    defer t.deinit();
    const p = try t.run(
        \\<protocol name="test">
        \\  <interface name="wl_shm" version="1">
        \\    <request name="create_pool">
        \\      <arg name="format" type="uint" enum="format"/>
        \\    </request>
        \\    <enum name="format">
        \\      <entry name="argb8888" value="0"/>
        \\    </enum>
        \\  </interface>
        \\</protocol>
    );
    const arg = p.wayland_interfaces[0].requests[0].args[0];
    try std.testing.expectEqualStrings("format", arg.arg_enum_name.?);
    const e = arg.arg_enum orelse return error.TestEnumNotResolved;
    try std.testing.expectEqual(&p.wayland_interfaces[0].enums[0], e);
}

test "resolves interface.enum declared in an interface further down the file" {
    var t = Fixture.init();
    defer t.deinit();
    const p = try t.run(
        \\<protocol name="test">
        \\  <interface name="wl_shm_pool" version="1">
        \\    <request name="create_buffer">
        \\      <arg name="format" type="uint" enum="wl_shm.format"/>
        \\    </request>
        \\  </interface>
        \\  <interface name="wl_shm" version="1">
        \\    <enum name="other"><entry name="x" value="0"/></enum>
        \\    <enum name="format"><entry name="argb8888" value="0"/></enum>
        \\  </interface>
        \\</protocol>
    );
    const arg = p.wayland_interfaces[0].requests[0].args[0];
    try std.testing.expectEqualStrings("wl_shm.format", arg.arg_enum_name.?);
    const e = arg.arg_enum orelse return error.TestEnumNotResolved;
    const shm = try findInterface(p, "wl_shm");
    try std.testing.expectEqual(&shm.enums[1], e);
}

test "a resolved enum knows the interface that declares it" {
    var t = Fixture.init();
    defer t.deinit();
    const p = try t.run(
        \\<protocol name="test">
        \\  <interface name="wl_surface" version="1">
        \\    <request name="set_buffer_transform">
        \\      <arg name="transform" type="int" enum="wl_output.transform"/>
        \\      <arg name="mode" type="uint" enum="mode"/>
        \\    </request>
        \\    <enum name="mode"><entry name="normal" value="0"/></enum>
        \\  </interface>
        \\  <interface name="wl_output" version="1">
        \\    <enum name="transform"><entry name="normal" value="0"/></enum>
        \\  </interface>
        \\</protocol>
    );
    const args = p.wayland_interfaces[0].requests[0].args;
    const foreign = args[0].arg_enum orelse return error.TestEnumNotResolved;
    try std.testing.expectEqualStrings("wl_output", foreign.interface_name);
    try std.testing.expectEqualStrings("transform", foreign.name);
    const local = args[1].arg_enum orelse return error.TestEnumNotResolved;
    try std.testing.expectEqualStrings("wl_surface", local.interface_name);
    try std.testing.expectEqualStrings("mode", local.name);
}

test "resolves enums in event arguments too" {
    var t = Fixture.init();
    defer t.deinit();
    const p = try t.run(
        \\<protocol name="test">
        \\  <interface name="a" version="1">
        \\    <event name="preferred_buffer_transform">
        \\      <arg name="transform" type="uint" enum="b.transform"/>
        \\    </event>
        \\  </interface>
        \\  <interface name="b" version="1">
        \\    <enum name="transform"><entry name="normal" value="0"/></enum>
        \\  </interface>
        \\</protocol>
    );
    const arg = p.wayland_interfaces[0].events[0].args[0];
    const e = arg.arg_enum orelse return error.TestEnumNotResolved;
    try std.testing.expectEqualStrings("transform", e.name);
}

test "an enum that does not exist is an error on the argument line" {
    var t = Fixture.init();
    defer t.deinit();
    try t.fail(
        \\<protocol name="test">
        \\  <interface name="a" version="1">
        \\    <request name="r">
        \\      <arg name="x" type="uint" enum="b.missing"/>
        \\    </request>
        \\  </interface>
        \\  <interface name="b" version="1"/>
        \\</protocol>
    );
    try std.testing.expectEqual(4, t.diagnostic.line);
}

test "skips the xml declaration, comments, copyright and description" {
    var t = Fixture.init();
    defer t.deinit();
    const p = try t.run(
        \\<?xml version="1.0" encoding="UTF-8"?>
        \\<protocol name="test">
        \\  <copyright>
        \\    Copyright © 2008 Someone
        \\  </copyright>
        \\  <!-- a comment with <tags> inside -->
        \\  <interface name="a" version="1">
        \\    <description summary="summary">
        \\      A text spanning lines.
        \\    </description>
        \\    <request name="r">
        \\      <description summary="another summary"/>
        \\    </request>
        \\  </interface>
        \\</protocol>
    );
    try std.testing.expectEqual(1, p.wayland_interfaces.len);
    try std.testing.expectEqual(1, p.wayland_interfaces[0].requests.len);
    try std.testing.expectEqual(0, p.wayland_interfaces[0].requests[0].args.len);
}

test "skips a description inside an enum entry" {
    var t = Fixture.init();
    defer t.deinit();
    const p = try t.run(
        \\<protocol name="test">
        \\  <interface name="a" version="1">
        \\    <enum name="constraint_adjustment" bitfield="true">
        \\      <entry name="none" value="0">
        \\        <description summary="don't move the child surface when constrained">
        \\          Don't alter the surface position.
        \\        </description>
        \\      </entry>
        \\      <entry name="slide_x" value="1"/>
        \\    </enum>
        \\  </interface>
        \\</protocol>
    );
    const entries = p.wayland_interfaces[0].enums[0].entries;
    try std.testing.expectEqual(2, entries.len);
    try std.testing.expectEqualStrings("none", entries[0].name);
    try std.testing.expectEqual(0, entries[0].value);
    try std.testing.expectEqualStrings("slide_x", entries[1].name);
    try std.testing.expectEqual(1, entries[1].value);
}

test "accepts a tag split across lines" {
    var t = Fixture.init();
    defer t.deinit();
    const p = try t.run(
        \\<protocol name="test">
        \\  <interface name="a" version="1">
        \\    <request name="attach">
        \\      <arg name="buffer" type="object" interface="a" allow-null="true"
        \\           summary="buffer of surface contents"/>
        \\    </request>
        \\  </interface>
        \\</protocol>
    );
    const arg = p.wayland_interfaces[0].requests[0].args[0];
    try std.testing.expectEqualStrings("buffer", arg.name);
    try std.testing.expect(arg.allow_null);
}

test "a tag closed with the wrong name is an error on the closing line" {
    var t = Fixture.init();
    defer t.deinit();
    try t.fail(
        \\<protocol name="test">
        \\  <interface name="a" version="1">
        \\    <request name="r">
        \\  </interface>
        \\</protocol>
    );
    try std.testing.expectEqual(4, t.diagnostic.line);
}

test "a file that ends inside a tag is an error" {
    var t = Fixture.init();
    defer t.deinit();
    try t.fail(
        \\<protocol name="test">
        \\  <interface name="a" version="1"
    );
}

test "an unquoted attribute is an error on its line" {
    var t = Fixture.init();
    defer t.deinit();
    try t.fail(
        \\<protocol name="test">
        \\  <interface name="a" version="1">
        \\    <request name=r/>
        \\  </interface>
        \\</protocol>
    );
    try std.testing.expectEqual(3, t.diagnostic.line);
}

test "an invalid version number is an error" {
    var t = Fixture.init();
    defer t.deinit();
    try t.fail(
        \\<protocol name="test">
        \\  <interface name="a" version="seven"/>
        \\</protocol>
    );
}
