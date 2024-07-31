const std = @import("std");

const ValidToken = struct { TokenType, ?TextType };

const TokenType = enum {
    OpenParenthesis,
    ClosedParenthesis,
    OpenBackets,
    ClosedBackets,
    CommaSeparator,
    StrQuotes,
    Eof,
    String,
    Symbol,
};

const Symbol = enum { Derive };

const TextType = union {
    sym: Symbol,
    txt: []const u8,
};

pub fn main() !void {
    var arena = std.heap.ArenaAllocator.init(std.heap.page_allocator);
    defer arena.deinit();
    const alloc = arena.allocator();
    const args = try std.process.argsAlloc(alloc);
    defer std.process.argsFree(alloc, args);

    const derivation = args[1];
    const real_drv_path = try std.fs.realpathAlloc(alloc, derivation);
    defer alloc.free(real_drv_path);

    const drv_file = try std.fs.openFileAbsolute(real_drv_path, .{ .mode = .read_only, .lock = .exclusive });
    var br = std.io.bufferedReader(drv_file.reader());
    const derivation_data = br.reader();

    const raw_drv_data = try derivation_data.readAllAlloc(alloc, 2048);
    defer alloc.free(raw_drv_data);

    var tokens = std.ArrayList(ValidToken).init(alloc);
    defer tokens.deinit();
    var idx: usize = 0;
    while (true) : (idx += 1) {
        if (raw_drv_data.len <= idx)
            break;
        const tkn = raw_drv_data[idx];
        switch (tkn) {
            '(' => try tokens.append(.{ .OpenParenthesis, null }),
            ')' => try tokens.append(.{ .ClosedParenthesis, null }),
            '[' => try tokens.append(.{ .OpenParenthesis, null }),
            ']' => try tokens.append(.{ .ClosedParenthesis, null }),
            ',' => try tokens.append(.{ .CommaSeparator, null }),
            '"' => {
                try tokens.append(.{ .StrQuotes, null });

                idx += 1;
                const stateptr = idx;
                var newstr = std.ArrayList(u8).init(alloc);
                // deallocate that later
                // defer newstr.deinit();
                var anotheridx: usize = stateptr;
                while (true) : (anotheridx += 1) {
                    if (raw_drv_data.len <= anotheridx)
                        return error.EOFWhileParsing;

                    const anotherdata = raw_drv_data[anotheridx];

                    if (anotherdata == '"') {
                        idx += anotheridx - stateptr;
                        break;
                    } else {
                        try newstr.append(anotherdata);
                    }
                }
                defer newstr.deinit();
                const slice = try newstr.toOwnedSlice();
                defer alloc.free(slice);
                try tokens.append(.{ .String, .{ .txt = slice } });
            },
            'D' => {
                if (std.mem.eql(u8, raw_drv_data[idx .. idx + 6], "Derive")) {
                    try tokens.append(.{ .Symbol, .{ .sym = .Derive } });
                    idx += 6;
                    continue;
                }
                return error.Unimplemented;
            },
            ' ' | '\t' | '\n' => {},
            0x0 => break,
            else => {
                // std.debug.print("character {d}", .{tkn});
                // return error.Unimplemented;
            },
        }
    }

    // for (tokens.items) |tkn| {}
}
