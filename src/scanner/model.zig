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

const Attribute = struct {
    key: []const u8,
    value: []const u8,
};

const Token = union(enum ) {
    word: []const u8,
    attribute: Attribute,
    semicolun,
    open_bracket,
    close_bracket,
};

const Tokenizer = struct {
    source: []const u8,
    index: usize = 0,
    line: u32 = 1,

    fn rest(self: *const Tokenizer) []const u8 {
        return self.source[self.index..];
    }

    fn next(self: *Tokenizer, diagnostic: *Diagnostic) !?Token {
        self.skipSpaceAndComments();
        if (self.index >= self.source.len) return null;

        switch (self.source[self.index]) {
            
        }
    }

    fn skipSpaceAndComments(self: *Tokenizer) error{UnclosedComment}!void {
        while (self.index < self.source.len) {
            if (std.mem.startsWith(u8, self.rest(), "<!--")) {
                const end = std.mem.indexOf(u8, self.rest(), "-->") orelse return error.UnclosedComment;
                const comment = self.rest()[0 .. end + "-->".len];
                self.line += @intCast(std.mem.count(u8, comment, "\n"));
                self.index += comment.len;
                continue;
            }
            switch (self.source[self.index]) {
                '\n' => {
                    self.line += 1;
                    self.index += 1;
                },
                ' ', '\t', '\r' => self.index += 1,
                else => return,
            }
        }
    }

    fn fail(self: *Tokenizer, diagnostic: *Diagnostic) error{InvalidSyntax} {
        diagnostic.line = self.line;
        return error.InvalidSyntax;
    }
};

fn isWordChar(c: u8) bool {
    return std.ascii.isAlphanumeric(c) or c == '_' or c == '.';
}

pub fn parse(allocator: std.mem.Allocator, source: []const u8, diagnostic: *Diagnostic) !Protocol {
    _ = allocator;
    _ = source;
    _ = diagnostic;
    return error.NotImplemented;
}

