const std = @import("std");
const model = @import("model.zig");
const generator = @import("generator.zig");

pub fn main(init: std.process.Init) !void {
    const arena = init.arena.allocator();
    const args = try init.minimal.args.toSlice(arena);

    if (args.len != 3) {
        for (args, 0..) |arg, i| {
            std.debug.print("{d} argumentos:\n", .{args.len});
            std.debug.print("[{d}] {s}\n", .{ i, arg });
        }
        return error.InvalidArguments;
    }

    const xml = try std.Io.Dir.cwd().readFileAlloc(init.io, args[1], arena, .limited(1 << 20));
    var diagnostic: model.Diagnostic = .{};
    const parsed_xml_protocol: model.Protocol = model.parse(arena, xml, &diagnostic) catch |err| {
        std.debug.print("xml: {s}, line: {d}\n", .{ args[1], diagnostic.line });
        return err;
    };

    std.debug.print("protocol name: {s}, protocol interfaces number: {d} \n", .{ parsed_xml_protocol.name, parsed_xml_protocol.wayland_interfaces.len });

    var out: std.Io.Writer.Allocating = .init(arena);
    try generator.generate(&out.writer, parsed_xml_protocol);
    try std.Io.Dir.cwd().writeFile(init.io, .{ .sub_path = args[2], .data = out.written() });
}
