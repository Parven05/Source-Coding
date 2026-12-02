function lens = huff_lengths(fr)
    K = length(fr);
    if K == 1 then
        lens = 1;
    else
        w = [fr(:); zeros(K-1, 1)];
        par = zeros(2*K-1, 1);
        active = [ones(K, 1); zeros(K-1, 1)];
        nxt = K;
        for step = 1:K-1
            idx = find(active == 1);
            [ws, o] = gsort(w(idx), "g", "i");
            a = idx(o(1)); b = idx(o(2));
            nxt = nxt + 1;
            w(nxt) = w(a) + w(b);
            par(a) = nxt; par(b) = nxt;
            active(a) = 0; active(b) = 0; active(nxt) = 1;
        end
        lens = zeros(K, 1);
        for i = 1:K
            n = i; l = 0;
            while par(n) <> 0
                n = par(n); l = l + 1;
            end
            lens(i) = l;
        end
    end
endfunction

function huffman_encode(infile, outfile)
    d = read_bytes(infile);
    N = length(d);

    // Symbol frequencies
    freq = zeros(256, 1);
    for k = 1:N
        freq(d(k)+1) = freq(d(k)+1) + 1;
    end
    symIn = find(freq > 0); symIn = symIn(:) - 1;
    fr = freq(symIn + 1);

    // Code lengths (Huffman tree) and canonical codes
    lensIn = huff_lengths(fr);
    [syms, lens, codes] = canon_codes(symIn, lensIn);
    K = length(syms);

    // Prefix-free check (no code is the start of another) + Kraft sum
    ok = %t;
    for i = 1:K
        for j = 1:K
            if i <> j then
                if part(codes(j), 1:lens(i)) == codes(i) then ok = %f; end
            end
        end
    end
    kraft = sum(2 .^ (-lens));

    // Build bit stream
    cb = emptystr(256, 1);
    for i = 1:K
        cb(syms(i)+1) = codes(i);
    end
    bitstr = strcat(cb(d+1), "");
    nb = length(bitstr);
    padn = modulo(8 - modulo(nb, 8), 8);
    if padn > 0 then bitstr = bitstr + part("00000000", 1:padn); end
    payload = bits2bytes(bitstr);

    // Assemble packet
    header = [K-1; floor(N/256); modulo(N, 256)];
    book = zeros(2*K, 1);
    book(1:2:2*K) = syms;
    book(2:2:2*K) = lens;
    write_bytes(outfile, [header; book; payload]);

    // Report
    fs = freq(syms + 1);
    [fsort, ix] = gsort(fs, "g", "d");
    mprintf("\n=== HUFFMAN ===\n");
    mprintf("Distinct symbols K = %d, N = %d\n", K, N);
    mprintf("Top 10 symbols by frequency:\n  byte  freq  len  code\n");
    for r = 1:min(10, K)
        i = ix(r);
        mprintf("  %4d  %4d  %3d  %s\n", syms(i), fs(i), lens(i), codes(i));
    end
    mprintf("Prefix-free check : %s\n", string(ok));
    mprintf("Kraft sum         : %.6f (<= 1 required)\n", kraft);
    mprintf("Code length range : %d to %d bits\n", min(lens), max(lens));
    mprintf("Payload bits      : %d (+%d padding bits)\n", nb, padn);
    mprintf("Packet size       : %d B header + %d B codebook + %d B payload = %d bytes\n", 3, 2*K, size(payload, "*"), 3 + 2*K + size(payload, "*"));

    // Full codebook
    fid = mopen("huffman_codebook.csv", "wt");
    mfprintf(fid, "byte;freq;length;code\n");
    for i = 1:K
        mfprintf(fid, "%d;%d;%d;%s\n", syms(i), fs(i), lens(i), codes(i));
    end
    mclose(fid);
endfunction
