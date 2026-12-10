const std = @import("std");
const modelo = @import("modelo.zig");

const Teste = struct {
    arena: std.heap.ArenaAllocator,
    diagnostico: modelo.Diagnostico = .{},

    fn init() Teste {
        return .{ .arena = std.heap.ArenaAllocator.init(std.testing.allocator) };
    }

    fn deinit(teste: *Teste) void {
        teste.arena.deinit();
    }

    fn ler(teste: *Teste, texto: []const u8) !modelo.Protocol {
        return modelo.ler(teste.arena.allocator(), texto, &teste.diagnostico);
    }

    fn falhar(teste: *Teste, texto: []const u8) !void {
        if (teste.ler(texto)) |_| {
            return error.TestEsperavaErro;
        } else |_| {}
    }
};

fn interface(protocolo: modelo.Protocol, nome: []const u8) !modelo.WaylandInterface {
    for (protocolo.wayland_interface) |i| {
        if (std.mem.eql(u8, i.name, nome)) return i;
    }
    return error.TestInterfaceNaoEncontrada;
}

test "lê o nome do protocolo e de cada interface com a versão, na ordem do arquivo" {
    var t = Teste.init();
    defer t.deinit();
    const p = try t.ler(
        \\<?xml version="1.0" encoding="UTF-8"?>
        \\<protocol name="teste">
        \\  <interface name="primeira" version="7"/>
        \\  <interface name="segunda" version="1">
        \\  </interface>
        \\</protocol>
    );
    try std.testing.expectEqualStrings("teste", p.name);
    try std.testing.expectEqual(2, p.wayland_interface.len);
    try std.testing.expectEqualStrings("primeira", p.wayland_interface[0].name);
    try std.testing.expectEqual(7, p.wayland_interface[0].version);
    try std.testing.expectEqualStrings("segunda", p.wayland_interface[1].name);
    try std.testing.expectEqual(1, p.wayland_interface[1].version);
}

test "requests e events intercalados vão para listas separadas, cada uma na ordem do XML" {
    var t = Teste.init();
    defer t.deinit();
    const p = try t.ler(
        \\<protocol name="teste">
        \\  <interface name="superficie" version="7">
        \\    <request name="destroy" type="destructor"/>
        \\    <request name="commit"/>
        \\    <event name="enter"/>
        \\    <enum name="erro"><entry name="ruim" value="0"/></enum>
        \\    <event name="leave"/>
        \\    <request name="set_buffer_transform" since="2"/>
        \\  </interface>
        \\</protocol>
    );
    const i = p.wayland_interface[0];
    try std.testing.expectEqual(3, i.req.len);
    try std.testing.expectEqualStrings("destroy", i.req[0].name);
    try std.testing.expectEqualStrings("commit", i.req[1].name);
    try std.testing.expectEqualStrings("set_buffer_transform", i.req[2].name);
    try std.testing.expectEqual(2, i.events.len);
    try std.testing.expectEqualStrings("enter", i.events[0].name);
    try std.testing.expectEqualStrings("leave", i.events[1].name);
    try std.testing.expectEqual(1, i.enums.len);
}

test "copia o since e usa 1 quando ele falta" {
    var t = Teste.init();
    defer t.deinit();
    const p = try t.ler(
        \\<protocol name="teste">
        \\  <interface name="a" version="5">
        \\    <request name="antigo"/>
        \\    <request name="novo" since="5"/>
        \\    <event name="evento_novo" since="3"/>
        \\  </interface>
        \\</protocol>
    );
    const i = p.wayland_interface[0];
    try std.testing.expectEqual(1, i.req[0].since);
    try std.testing.expectEqual(5, i.req[1].since);
    try std.testing.expectEqual(3, i.events[0].since);
}

test "marca o destrutor e só ele" {
    var t = Teste.init();
    defer t.deinit();
    const p = try t.ler(
        \\<protocol name="teste">
        \\  <interface name="a" version="1">
        \\    <request name="destroy" type="destructor"/>
        \\    <request name="commit"/>
        \\  </interface>
        \\</protocol>
    );
    const i = p.wayland_interface[0];
    try std.testing.expect(i.req[0].destructor);
    try std.testing.expect(!i.req[1].destructor);
}

test "lê os 8 tipos de argumento, na ordem" {
    var t = Teste.init();
    defer t.deinit();
    const p = try t.ler(
        \\<protocol name="teste">
        \\  <interface name="a" version="1">
        \\    <request name="tudo">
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
    const args = p.wayland_interface[0].req[0].args;
    const esperado = [_]modelo.ArgTypes{ .int, .uint, .fixed, .string, .object, .new_id, .array, .fd };
    try std.testing.expectEqual(esperado.len, args.len);
    for (esperado, args) |tipo, arg| {
        try std.testing.expectEqual(tipo, arg.type);
    }
    try std.testing.expectEqualStrings("i", args[0].nome);
    try std.testing.expectEqualStrings("d", args[7].nome);
}

test "um tipo de argumento desconhecido é erro" {
    var t = Teste.init();
    defer t.deinit();
    try t.falhar(
        \\<protocol name="teste">
        \\  <interface name="a" version="1">
        \\    <request name="r"><arg name="x" type="double"/></request>
        \\  </interface>
        \\</protocol>
    );
}

test "lê interface e allow-null, e os deixa vazios quando faltam" {
    var t = Teste.init();
    defer t.deinit();
    const p = try t.ler(
        \\<protocol name="teste">
        \\  <interface name="a" version="1">
        \\    <request name="attach">
        \\      <arg name="buffer" type="object" interface="b" allow-null="true"/>
        \\      <arg name="x" type="int"/>
        \\    </request>
        \\  </interface>
        \\  <interface name="b" version="1"/>
        \\</protocol>
    );
    const args = p.wayland_interface[0].req[0].args;
    try std.testing.expectEqualStrings("b", args[0].interface.?);
    try std.testing.expect(args[0].allow_null);
    try std.testing.expectEqual(null, args[1].interface);
    try std.testing.expect(!args[1].allow_null);
    try std.testing.expectEqual(null, args[1].arg_enum_name);
    try std.testing.expectEqual(null, args[1].arg_enum);
}

test "o new_id sem interface vira quatro argumentos: uint, string, uint e new_id" {
    var t = Teste.init();
    defer t.deinit();
    const p = try t.ler(
        \\<protocol name="teste">
        \\  <interface name="wl_registry" version="1">
        \\    <request name="bind">
        \\      <arg name="name" type="uint"/>
        \\      <arg name="id" type="new_id"/>
        \\    </request>
        \\  </interface>
        \\</protocol>
    );
    const args = p.wayland_interface[0].req[0].args;
    try std.testing.expectEqual(4, args.len);
    try std.testing.expectEqual(modelo.ArgTypes.uint, args[0].type);
    try std.testing.expectEqual(modelo.ArgTypes.string, args[1].type);
    try std.testing.expectEqual(modelo.ArgTypes.uint, args[2].type);
    try std.testing.expectEqual(modelo.ArgTypes.new_id, args[3].type);
    try std.testing.expectEqualStrings("name", args[0].nome);
    try std.testing.expectEqualStrings("id", args[3].nome);
    try std.testing.expectEqual(null, args[3].interface);
}

test "o new_id com interface continua um argumento só" {
    var t = Teste.init();
    defer t.deinit();
    const p = try t.ler(
        \\<protocol name="teste">
        \\  <interface name="a" version="1">
        \\    <request name="create_surface">
        \\      <arg name="id" type="new_id" interface="b"/>
        \\    </request>
        \\  </interface>
        \\  <interface name="b" version="1"/>
        \\</protocol>
    );
    const args = p.wayland_interface[0].req[0].args;
    try std.testing.expectEqual(1, args.len);
    try std.testing.expectEqualStrings("b", args[0].interface.?);
}

test "lê enums com valores decimais e hexadecimais e marca o bitfield" {
    var t = Teste.init();
    defer t.deinit();
    const p = try t.ler(
        \\<protocol name="teste">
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
    const enums = p.wayland_interface[0].enums;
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

test "resolve o enum local pelo nome" {
    var t = Teste.init();
    defer t.deinit();
    const p = try t.ler(
        \\<protocol name="teste">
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
    const arg = p.wayland_interface[0].req[0].args[0];
    try std.testing.expectEqualStrings("format", arg.arg_enum_name.?);
    const e = arg.arg_enum orelse return error.TestEnumNaoResolvido;
    try std.testing.expectEqual(&p.wayland_interface[0].enums[0], e);
}

test "resolve interface.enum declarado numa interface mais abaixo no arquivo" {
    var t = Teste.init();
    defer t.deinit();
    const p = try t.ler(
        \\<protocol name="teste">
        \\  <interface name="wl_shm_pool" version="1">
        \\    <request name="create_buffer">
        \\      <arg name="format" type="uint" enum="wl_shm.format"/>
        \\    </request>
        \\  </interface>
        \\  <interface name="wl_shm" version="1">
        \\    <enum name="outro"><entry name="x" value="0"/></enum>
        \\    <enum name="format"><entry name="argb8888" value="0"/></enum>
        \\  </interface>
        \\</protocol>
    );
    const arg = p.wayland_interface[0].req[0].args[0];
    try std.testing.expectEqualStrings("wl_shm.format", arg.arg_enum_name.?);
    const e = arg.arg_enum orelse return error.TestEnumNaoResolvido;
    const shm = try interface(p, "wl_shm");
    try std.testing.expectEqual(&shm.enums[1], e);
}

test "resolve o enum também nos argumentos de events" {
    var t = Teste.init();
    defer t.deinit();
    const p = try t.ler(
        \\<protocol name="teste">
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
    const arg = p.wayland_interface[0].events[0].args[0];
    const e = arg.arg_enum orelse return error.TestEnumNaoResolvido;
    try std.testing.expectEqualStrings("transform", e.name);
}

test "um enum que não existe é erro, com a linha do argumento" {
    var t = Teste.init();
    defer t.deinit();
    try t.falhar(
        \\<protocol name="teste">
        \\  <interface name="a" version="1">
        \\    <request name="r">
        \\      <arg name="x" type="uint" enum="b.nao_existe"/>
        \\    </request>
        \\  </interface>
        \\  <interface name="b" version="1"/>
        \\</protocol>
    );
    try std.testing.expectEqual(4, t.diagnostico.linha);
}

test "ignora a declaração xml, comentários, copyright e description" {
    var t = Teste.init();
    defer t.deinit();
    const p = try t.ler(
        \\<?xml version="1.0" encoding="UTF-8"?>
        \\<protocol name="teste">
        \\  <copyright>
        \\    Copyright © 2008 Alguém
        \\  </copyright>
        \\  <!-- um comentário com <tags> dentro -->
        \\  <interface name="a" version="1">
        \\    <description summary="resumo">
        \\      Um texto com várias linhas.
        \\    </description>
        \\    <request name="r">
        \\      <description summary="outro resumo"/>
        \\    </request>
        \\  </interface>
        \\</protocol>
    );
    try std.testing.expectEqual(1, p.wayland_interface.len);
    try std.testing.expectEqual(1, p.wayland_interface[0].req.len);
    try std.testing.expectEqual(0, p.wayland_interface[0].req[0].args.len);
}

test "aceita uma tag quebrada em várias linhas" {
    var t = Teste.init();
    defer t.deinit();
    const p = try t.ler(
        \\<protocol name="teste">
        \\  <interface name="a" version="1">
        \\    <request name="attach">
        \\      <arg name="buffer" type="object" interface="a" allow-null="true"
        \\           summary="buffer of surface contents"/>
        \\    </request>
        \\  </interface>
        \\</protocol>
    );
    const arg = p.wayland_interface[0].req[0].args[0];
    try std.testing.expectEqualStrings("buffer", arg.nome);
    try std.testing.expect(arg.allow_null);
}

test "uma tag fechada com o nome errado é erro, com a linha do fechamento" {
    var t = Teste.init();
    defer t.deinit();
    try t.falhar(
        \\<protocol name="teste">
        \\  <interface name="a" version="1">
        \\    <request name="r">
        \\  </interface>
        \\</protocol>
    );
    try std.testing.expectEqual(4, t.diagnostico.linha);
}

test "um arquivo que termina no meio de uma tag é erro" {
    var t = Teste.init();
    defer t.deinit();
    try t.falhar(
        \\<protocol name="teste">
        \\  <interface name="a" version="1"
    );
}

test "um atributo sem aspas é erro, com a linha dele" {
    var t = Teste.init();
    defer t.deinit();
    try t.falhar(
        \\<protocol name="teste">
        \\  <interface name="a" version="1">
        \\    <request name=r/>
        \\  </interface>
        \\</protocol>
    );
    try std.testing.expectEqual(3, t.diagnostico.linha);
}

test "um número inválido na versão é erro" {
    var t = Teste.init();
    defer t.deinit();
    try t.falhar(
        \\<protocol name="teste">
        \\  <interface name="a" version="sete"/>
        \\</protocol>
    );
}
