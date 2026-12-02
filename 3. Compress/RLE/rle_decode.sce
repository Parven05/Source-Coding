function rle_decode(infile, outfile)
    p = read_bytes(infile);
    out = [];
    for i = 1:2:size(p, "*")
        out = [out; p(i) * ones(p(i+1), 1)];
    end
    write_bytes(outfile, out);
endfunction
