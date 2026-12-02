function rle_encode(infile, outfile)
    d = read_bytes(infile);
    N = length(d);
    out = [];
    i = 1;
    while i <= N
        s = d(i); c = 1;
        while c < 255 & i + c <= N
            if d(i + c) <> s then break; end
            c = c + 1;
        end
        out = [out; s; c];
        i = i + c;
    end
    write_bytes(outfile, out);
    mprintf("\n=== RLE ===\n");
    mprintf("Runs (pairs)  : %d\n", size(out, "*") / 2);
    mprintf("Packet size   : %d bytes (2 bytes per pair)\n", size(out, "*"));
    mprintf("First pairs   : ");
    for r = 1:min(5, size(out, "*")/2)
        mprintf("(%d,%d) ", out(2*r-1), out(2*r));
    end
    mprintf("\n");
endfunction
