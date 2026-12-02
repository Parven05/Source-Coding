function lz78_decode(infile, outfile)
    p = read_bytes(infile);
    T = p(1) * 256 + p(2);
    W = p(3);
    bitstr = bytes2bits(p(4 : $));
    dict = list();
    out = [];
    pos = 1;
    for t = 1:T
        idx = bin2dec(part(bitstr, pos : pos + W - 1));
        pos = pos + W;
        sym = bin2dec(part(bitstr, pos : pos + 7));
        pos = pos + 8;
        if idx == 0 then
            ph = sym;
        else
            ph = [dict(idx), sym];
        end
        dict($ + 1) = ph;
        out = [out; ph(:)];
    end
    write_bytes(outfile, out);
endfunction
