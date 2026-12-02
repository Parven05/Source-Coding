function huffman_decode(infile, outfile)
    p = read_bytes(infile);
    K = p(1) + 1;
    N = p(2) * 256 + p(3);
    book = p(4 : 3 + 2*K);
    [syms, lens, codes] = canon_codes(book(1:2:2*K), book(2:2:2*K));
    bitstr = bytes2bits(p(4 + 2*K : $));
    L = length(bitstr);

    out = zeros(N, 1);
    pos = 1;
    for n = 1:N
        cur = "";
        j = [];
        while isempty(j)
            if pos > L then error("Huffman decode: ran out of bits"); end
            cur = cur + part(bitstr, pos);
            pos = pos + 1;
            j = find(codes == cur);
        end
        out(n) = syms(j);
    end
    write_bytes(outfile, out);
endfunction
