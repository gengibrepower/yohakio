const std = @import("std");

pub const Protocol = struct {
    name: []const u8,
    wayland_interfaces: []const WaylandInterface,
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
    args: []WaylandArg,
};

pub const WaylandArg = struct {
    name: []const u8,
    type: ArgTypes,
    interface: ?[]const u8 = null,
    arg_enum_name: ?[]const u8 = null,
    allow_null: bool = false,
    arg_enum: ?*const WaylandEnum = null,
    line: u32,
};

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

pub const WaylandEnum = struct {
    name: []const u8,
    bitfield: bool,
    entries: []const Entry,
};

pub const Entry = struct {
    name: []const u8,
    value: u32,
};

pub const Diagnostic = struct {
    line: u32 = 0,
};

pub fn parse(allocator: std.mem.Allocator, source: []const u8, diagnostic: *Diagnostic) !Protocol {
    var parser: Parser = .{
        .allocator = allocator,
        .tokenizer = .{ .source = source },
        .diagnostic = diagnostic,
    };
    const token = try parser.next() orelse return parser.fail();
    switch (token) {
        .open_tag => |name| {
            if (!std.mem.eql(u8, name, "protocol")) return parser.fail();
        },
        else => return parser.fail(),
    }
    const protocol: Protocol = try parser.protocol();
    if (try parser.next() != null) return parser.fail();
    try resolveEnums(protocol, diagnostic);
    return protocol;
}

const Head = struct {
    attributes: []const Attribute,
    has_children: bool,
};

const ChildNames = enum {
    interface,
    request,
    event,
    @"enum",
    arg,
    entry,
    description,
    copyright,
};

const Parser = struct {
    allocator: std.mem.Allocator,
    tokenizer: Tokenizer,
    diagnostic: *Diagnostic,

    fn protocol(self: *Parser) !Protocol {
        const protocol_head = try self.head();
        const name = try self.required(protocol_head.attributes, "name");
        var interfaces: std.ArrayList(WaylandInterface) = (.empty);
        if (protocol_head.has_children) {
            while (try self.childKind("protocol")) |child| {
                const child_enum = std.meta.stringToEnum(ChildNames, child) orelse return self.fail();
                switch (child_enum) {
                    .interface => try interfaces.append(self.allocator, try self.interface()),
                    .description => try self.skip("description"),
                    .copyright => try self.skip("copyright"),
                    else => return self.fail(),
                }
            }
        }
        return .{
            .name = name,
            .wayland_interfaces = try interfaces.toOwnedSlice(self.allocator),
        };
    }

    fn interface(self: *Parser) !WaylandInterface {
        const interface_head = try self.head();
        const name = try self.required(interface_head.attributes, "name");
        const version = try self.required(interface_head.attributes, "version");
        const version_number = try self.number(version);
        var requests: std.ArrayList(Message) = (.empty);
        var events: std.ArrayList(Message) = (.empty);
        var wayland_enums: std.ArrayList(WaylandEnum) = (.empty);
        if (interface_head.has_children) {
            while (try self.childKind("interface")) |child| {
                const child_enum = std.meta.stringToEnum(ChildNames, child) orelse return self.fail();
                switch (child_enum) {
                    .request => try requests.append(self.allocator, try self.messages("request")),
                    .event => try events.append(self.allocator, try self.messages("event")),
                    .@"enum" => try wayland_enums.append(self.allocator, try self.waylandEnums()),
                    .interface => return self.fail(),
                    .arg => return self.fail(),
                    .entry => return self.fail(),
                    .description => try self.skip("description"),
                    .copyright => try self.skip("copyright"),
                }
            }
        }
        return .{
            .name = name,
            .version = version_number,
            .req = try requests.toOwnedSlice(self.allocator),
            .events = try events.toOwnedSlice(self.allocator),
            .enums = try wayland_enums.toOwnedSlice(self.allocator),
        };
    }

    fn messages(self: *Parser, tag: []const u8) !Message {
        const messages_head = try self.head();
        const name = try self.required(messages_head.attributes, "name");
        const since = try self.number(optional(messages_head.attributes, "since") orelse "1");
        const message_type: ?[]const u8 = optional(messages_head.attributes, "type");
        const destructor = if (message_type) |text| std.mem.eql(u8, text, "destructor") else false;
        var args: std.ArrayList(WaylandArg) = (.empty);
        if (messages_head.has_children) {
            while (try self.childKind(tag)) |child| {
                const child_enum = std.meta.stringToEnum(ChildNames, child) orelse return self.fail();
                switch (child_enum) {
                    .arg => try self.arg(&args),
                    .description => try self.skip("description"),
                    else => return self.fail(),
                }
            }
        }
        return .{
            .name = name,
            .since = since,
            .destructor = destructor,
            .args = try args.toOwnedSlice(self.allocator),
        };
    }

    fn arg(self: *Parser, arg_list: *std.ArrayList(WaylandArg)) !void {
        const line = self.tokenizer.line;
        const arg_head = try self.head();
        if (arg_head.has_children) return self.fail();
        const name = try self.required(arg_head.attributes, "name");
        const type_string = try self.required(arg_head.attributes, "type");
        const type_enum = std.meta.stringToEnum(ArgTypes, type_string) orelse return self.fail();
        const arg_interface = optional(arg_head.attributes, "interface");
        const arg_allow: ?[]const u8 = optional(arg_head.attributes, "allow-null");
        const allow_null = if (arg_allow) |text| std.mem.eql(u8, text, "true") else false;
        const arg_enum_name = optional(arg_head.attributes, "enum");
        if (type_enum == .new_id and arg_interface == null) {
            try arg_list.append(self.allocator, .{
                .name = "interface",
                .type = .string,
                .line = line,
            });
            try arg_list.append(self.allocator, .{
                .name = "version",
                .type = .uint,
                .line = line,
            });
        }
        try arg_list.append(self.allocator, .{
            .name = name,
            .type = type_enum,
            .interface = arg_interface,
            .allow_null = allow_null,
            .arg_enum_name = arg_enum_name,
            .line = line,
        });
    }

    fn waylandEnums(self: *Parser) !WaylandEnum {
        const enum_head = try self.head();
        const name = try self.required(enum_head.attributes, "name");
        const enum_bitfield: ?[]const u8 = optional(enum_head.attributes, "bitfield");
        const bitfield = if (enum_bitfield) |text| std.mem.eql(u8, text, "true") else false;
        var entries: std.ArrayList(Entry) = (.empty);
        if (enum_head.has_children) {
            while (try self.childKind("enum")) |child| {
                const child_enum = std.meta.stringToEnum(ChildNames, child) orelse return self.fail();
                switch (child_enum) {
                    .entry => try entries.append(self.allocator, try self.entry()),
                    .description => try self.skip("description"),
                    else => return self.fail(),
                }
            }
        }
        return .{
            .name = name,
            .bitfield = bitfield,
            .entries = try entries.toOwnedSlice(self.allocator),
        };
    }

    fn entry(self: *Parser) !Entry {
        const entry_head = try self.head();
        if (entry_head.has_children) {
            while (try self.childKind("entry")) |child| {
                const child_entry = std.meta.stringToEnum(ChildNames, child) orelse return self.fail();
                switch (child_entry) {
                    .description => try self.skip("description"),
                    else => return self.fail(),
                }
            }
        }
        const name = try self.required(entry_head.attributes, "name");
        const value = try self.required(entry_head.attributes, "value");
        const value_number = try self.number(value);
        return .{
            .name = name,
            .value = value_number,
        };
    }

    fn skip(self: *Parser, tag: []const u8) !void {
        const skip_head = try self.head();
        if (skip_head.has_children) {
            while (try self.childKind(tag)) |child| {
                try self.skip(child);
            }
        }
    }

    fn head(self: *Parser) !Head {
        var attributes: std.ArrayList(Attribute) = (.empty);
        while (try self.next()) |token| {
            switch (token) {
                .attribute => |attribute| {
                    try attributes.append(self.allocator, attribute);
                },
                .close_tag, .self_closed_tag => return .{
                    .attributes = try attributes.toOwnedSlice(self.allocator),
                    .has_children = token == .close_tag,
                },
                else => return self.fail(),
            }
        }
        return self.fail();
    }

    fn childKind(self: *Parser, parent: []const u8) !?[]const u8 {
        const token = try self.next() orelse return self.fail();
        switch (token) {
            .open_tag => |name| return name,
            .end_tag => |name| {
                try self.checkClosing(parent, name);
                return null;
            },
            else => return self.fail(),
        }
    }

    fn checkClosing(self: *Parser, opened: []const u8, closed: []const u8) !void {
        if (!std.mem.eql(u8, opened, closed)) return self.fail();
    }

    fn required(self: *Parser, attributes: []const Attribute, key: []const u8) ![]const u8 {
        return optional(attributes, key) orelse self.fail();
    }

    fn number(self: *Parser, text: []const u8) !u32 {
        return std.fmt.parseInt(u32, text, 0) catch self.fail();
    }

    fn next(self: *Parser) !?Token {
        return self.tokenizer.next(self.diagnostic);
    }

    fn fail(self: *Parser) error{InvalidSyntax} {
        return failAt(self.tokenizer.line, self.diagnostic);
    }
};

const Token = union(enum) {
    open_tag: []const u8,
    attribute: Attribute,
    close_tag,
    self_closed_tag,
    end_tag: []const u8,
};

const Attribute = struct {
    key: []const u8,
    value: []const u8,
};

const Tokenizer = struct {
    source: []const u8,
    index: usize = 0,
    line: u32 = 1,
    inside_tag: bool = false,

    fn next(self: *Tokenizer, diagnostic: *Diagnostic) !?Token {
        if (self.inside_tag) {
            self.skipSpaces();
            const c = self.peek(0) orelse return failAt(self.line, diagnostic);
            switch (c) {
                '>' => {
                    self.index += 1;
                    self.inside_tag = false;
                    return .close_tag;
                },
                '/' => {
                    self.index += 1;
                    try self.expect('>', diagnostic);
                    self.inside_tag = false;
                    return .self_closed_tag;
                },
                'a'...'z', 'A'...'Z' => {
                    const key = self.takeWhile(isWordChar);
                    try self.expect('=', diagnostic);
                    try self.expect('"', diagnostic);
                    const value_len = std.mem.indexOfScalar(u8, self.rest(), '"') orelse return failAt(self.line, diagnostic);
                    const value = self.rest()[0..value_len];
                    self.line += @intCast(std.mem.count(u8, value, "\n"));
                    self.index += value_len;
                    try self.expect('"', diagnostic);
                    return .{ .attribute = .{ .key = key, .value = value } };
                },
                else => return failAt(self.line, diagnostic),
            }
        } else {
            while (true) {
                if (try self.skipBlocked("<!--", "-->", diagnostic)) continue;
                if (try self.skipBlocked("<?", "?>", diagnostic)) continue;
                const c = self.peek(0) orelse return null;
                if (c != '<') {
                    self.skipUntil('<');
                    continue;
                }
                break;
            }
            if (self.peek(1) == '/') {
                self.index += 2;
                const name = self.takeWhile(isWordChar);
                if (name.len == 0) return failAt(self.line, diagnostic);
                try self.expect('>', diagnostic);
                return .{ .end_tag = name };
            } else {
                self.index += 1;
                if (!self.startsWithIdentifier()) return failAt(self.line, diagnostic);
                const name = self.takeWhile(isWordChar);
                if (name.len == 0) return failAt(self.line, diagnostic);
                self.inside_tag = true;
                return .{ .open_tag = name };
            }
        }
    }

    fn takeWhile(self: *Tokenizer, comptime keep: fn (u8) bool) []const u8 {
        const start = self.index;
        while (self.peek(0)) |c| {
            if (!keep(c)) break;
            self.index += 1;
        }
        return self.source[start..self.index];
    }

    fn expect(self: *Tokenizer, wanted: u8, diagnostic: *Diagnostic) !void {
        if (self.peek(0) != wanted) return failAt(self.line, diagnostic);
        self.index += 1;
    }

    fn startsWithIdentifier(self: *const Tokenizer) bool {
        if (self.peek(0)) |c| {
            return switch (c) {
                'a'...'z', 'A'...'Z', '_' => true,
                else => false,
            };
        }
        return false;
    }

    fn skipSpaces(self: *Tokenizer) void {
        while (self.peek(0)) |c| {
            switch (c) {
                '\n' => {
                    self.index += 1;
                    self.line += 1;
                },
                ' ', '\t', '\r' => self.index += 1,
                else => return,
            }
        }
    }

    fn skipBlocked(self: *Tokenizer, open: []const u8, close: []const u8, diagnostic: *Diagnostic) !bool {
        if (!std.mem.startsWith(u8, self.rest(), open)) return false;
        const start_line = self.line;
        const end = std.mem.indexOf(u8, self.rest(), close) orelse return failAt(start_line, diagnostic);
        const block = self.rest()[0 .. end + close.len];
        self.line += @intCast(std.mem.count(u8, block, "\n"));
        self.index += block.len;
        return true;
    }

    fn skipUntil(self: *Tokenizer, stop: u8) void {
        const skipped_len = std.mem.indexOfScalar(u8, self.rest(), stop) orelse self.rest().len;
        const skipped = self.rest()[0..skipped_len];
        self.line += @intCast(std.mem.count(u8, skipped, "\n"));
        self.index += skipped_len;
    }

    fn rest(self: *const Tokenizer) []const u8 {
        return self.source[self.index..];
    }

    fn peek(self: *const Tokenizer, offset: usize) ?u8 {
        const at = self.index + offset;
        if (at >= self.source.len) return null;
        return self.source[at];
    }
};

fn resolveEnums(protocol: Protocol, diagnostic: *Diagnostic) !void {
    for (protocol.wayland_interfaces) |owner| {
        try resolveMessages(owner.req, owner.name, protocol, diagnostic);
        try resolveMessages(owner.events, owner.name, protocol, diagnostic);
    }
}

fn resolveMessages(message_list: []const Message, owner_name: []const u8, protocol: Protocol, diagnostic: *Diagnostic) !void {
    for (message_list) |message| {
        for (message.args) |*arg| {
            const raw_enum_name = arg.arg_enum_name orelse continue;
            var interface_name = owner_name;
            var enum_name = raw_enum_name;
            if (std.mem.indexOfScalar(u8, raw_enum_name, '.')) |dot_pos| {
                interface_name = raw_enum_name[0..dot_pos];
                enum_name = raw_enum_name[dot_pos + 1 ..];
            }
            arg.arg_enum = findEnum(interface_name, enum_name, protocol) orelse return failAt(arg.line, diagnostic);
        }
    }
}

fn findEnum(interface_name: []const u8, enum_name: []const u8, protocol: Protocol) ?*const WaylandEnum {
    for (protocol.wayland_interfaces) |candidate| {
        if (!std.mem.eql(u8, candidate.name, interface_name)) continue;
        for (candidate.enums) |*e| {
            if (std.mem.eql(u8, e.name, enum_name)) return e;
        }
    }
    return null;
}

fn failAt(line: u32, diagnostic: *Diagnostic) error{InvalidSyntax} {
    diagnostic.line = line;
    return error.InvalidSyntax;
}

fn optional(attributes: []const Attribute, key: []const u8) ?[]const u8 {
    for (attributes) |attribute| {
        if (std.mem.eql(u8, attribute.key, key)) return attribute.value;
    }
    return null;
}

fn isWordChar(c: u8) bool {
    return std.ascii.isAlphanumeric(c) or c == '_' or c == '-';
}

test "inside a tag" {
    var diagnostic: Diagnostic = .{};
    var tokenizer: Tokenizer = .{ .source = " name=\"id\" />", .inside_tag = true };
    const first = (try tokenizer.next(&diagnostic)).?;
    try std.testing.expectEqualStrings("name", first.attribute.key);
    try std.testing.expectEqualStrings("id", first.attribute.value);
    try std.testing.expectEqual(.self_closed_tag, (try tokenizer.next(&diagnostic)).?);
}

test "outside a tag" {
    var diagnostic: Diagnostic = .{};
    var tokenizer: Tokenizer = .{ .source = "<?xml version=\"1.0\"?>\n<!-- note -->\n<a x=\"1\">text\n</a>\n" };
    try std.testing.expectEqualStrings("a", (try tokenizer.next(&diagnostic)).?.open_tag);
    try std.testing.expectEqualStrings("x", (try tokenizer.next(&diagnostic)).?.attribute.key);
    try std.testing.expectEqual(.close_tag, (try tokenizer.next(&diagnostic)).?);
    try std.testing.expectEqualStrings("a", (try tokenizer.next(&diagnostic)).?.end_tag);
    try std.testing.expectEqual(4, tokenizer.line);
    try std.testing.expectEqual(null, try tokenizer.next(&diagnostic));
}

test "a tag split across lines" {
    var diagnostic: Diagnostic = .{};
    var tokenizer: Tokenizer = .{ .source = "<arg name=\"x\"\n\ttype=\"int\"\n/>" };
    try std.testing.expectEqualStrings("arg", (try tokenizer.next(&diagnostic)).?.open_tag);
    try std.testing.expectEqualStrings("name", (try tokenizer.next(&diagnostic)).?.attribute.key);
    try std.testing.expectEqualStrings("type", (try tokenizer.next(&diagnostic)).?.attribute.key);
    try std.testing.expectEqual(.self_closed_tag, (try tokenizer.next(&diagnostic)).?);
    try std.testing.expectEqual(3, tokenizer.line);
}

test "errors carry the line" {
    var diagnostic: Diagnostic = .{};
    var unquoted: Tokenizer = .{ .source = "<a\nx=1>" };
    _ = try unquoted.next(&diagnostic);
    try std.testing.expectError(error.InvalidSyntax, unquoted.next(&diagnostic));
    try std.testing.expectEqual(2, diagnostic.line);

    var open_comment: Tokenizer = .{ .source = "\n<!-- never closed\n\n" };
    try std.testing.expectError(error.InvalidSyntax, open_comment.next(&diagnostic));
    try std.testing.expectEqual(2, diagnostic.line);

    var ends_inside: Tokenizer = .{ .source = "<a x=\"1\"" };
    _ = try ends_inside.next(&diagnostic);
    _ = try ends_inside.next(&diagnostic);
    try std.testing.expectError(error.InvalidSyntax, ends_inside.next(&diagnostic));

    var not_a_tag: Tokenizer = .{ .source = "< a>" };
    try std.testing.expectError(error.InvalidSyntax, not_a_tag.next(&diagnostic));
}
