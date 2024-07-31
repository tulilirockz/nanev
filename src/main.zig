const std = @import("std");

const TokenType = enum {
    OpenParenthesis,
    ClosedParenthesis,
    OpenBackets,
    ClosedBackets,
    CommaSeparator,
    StrQuotes,
    Derive,
    Eof,
};

pub fn main() !void {
    var gpa = std.heap.GeneralPurposeAllocator(.{}){};
    defer _ = gpa.deinit();
    const alloc = gpa.allocator();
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

    // Lexer
    var tokens = std.ArrayList(TokenType).init(alloc);
    var strings = std.ArrayList([]const u8).init(alloc);
    defer tokens.deinit();
    defer strings.deinit();
    var idx: usize = 0;
    while (true) : (idx += 1) {
        if (raw_drv_data.len <= idx)
            break;
        const tkn = raw_drv_data[idx];
        switch (tkn) {
            '(' => try tokens.append(.OpenParenthesis),
            ')' => try tokens.append(.ClosedParenthesis),
            '[' => try tokens.append(.OpenBackets),
            ']' => try tokens.append(.ClosedParenthesis),
            ',' => try tokens.append(.CommaSeparator),
            '"' => {
                try tokens.append(.StrQuotes);
                // iterate on the code, find another ", if is end, error, otherwise, get string and put it as a enum of StrContent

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

                    std.debug.print("wjat {d}", .{anotherdata});
                    if (anotherdata == '"') {
                        idx += anotheridx - stateptr;
                        break;
                    } else {
                        try newstr.append(anotherdata);
                    }
                }
                try strings.append(newstr.items);
            },
            'D' => {
                if (std.mem.eql(u8, raw_drv_data[idx .. idx + 6], "Derive")) {
                    try tokens.append(.Derive);
                    idx += 6;
                    continue;
                }
                return error.Unimplemented;
            },
            ' ' => {},
            '\t' => {},
            '\n' => {},
            0x0 => break,
            else => {
                // std.debug.print("character {d}", .{tkn});
                // return error.Unimplemented;
            },
        }
    }
    const data = try std.json.stringifyAlloc(alloc, tokens.items, .{ .whitespace = .indent_4 });
    const strdata = try std.json.stringifyAlloc(alloc, strings.items, .{ .whitespace = .indent_4 });
    defer alloc.free(data);

    try std.io.getStdOut().writer().writeAll(data);
    try std.io.getStdOut().writer().writeAll(strdata);
}
