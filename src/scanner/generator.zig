const std = @import("std");
const model = @import("model.zig");

pub fn generate(w: *std.Io.Writer, protocol: model.Protocol) std.Io.Writer.Error!void {
    _ = w;
    _ = protocol;
}
