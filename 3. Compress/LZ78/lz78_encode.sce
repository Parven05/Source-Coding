function lz78_encode(infile, outfile)
    d = read_bytes(infile);
    N = length(d);
    par = []; chr = []; phr = [];
    tokI = []; tokC = [];
    cur = 0;
    for k = 1:N
        s = d(k);
        if isempty(par) then
            j = [];
        else
            j = find(par == cur & chr == s);
        end
        if ~isempty(j) then
            cur = j(1);
        else
            tokI = [tokI; cur]; tokC = [tokC; s];
            par = [par; cur]; chr = [chr; s];
            if cur == 0 then
                phr = [phr; string(s)];
            else
                phr = [phr; phr(cur) + " " + string(s)];
            end
            cur = 0;
        end
    end
    if cur <> 0 then
        tokI = [tokI; par(cur)]; tokC = [tokC; chr(cur)];
    end

    T = size(tokI, "*");
    W = 1;
    while 2^W < T
        W = W + 1;
    end
    bitstr = strcat(dec2bin(tokI, W) + dec2bin(tokC, 8), "");
    nb = length(bitstr);
    padn = modulo(8 - modulo(nb, 8), 8);
    if padn > 0 then bitstr = bitstr + part("00000000", 1:padn); end
    payload = bits2bytes(bitstr);
    write_bytes(outfile, [floor(T/256); modulo(T, 256); W; payload]);

    mprintf("\n=== LZ78 ===\n");
    mprintf("Tokens T = %d, index width W = %d bits, token = %d bits\n", T, W, W + 8);
    mprintf("First ten dictionary entries (index: (parent, symbol) = phrase):\n");
    for i = 1:min(10, size(par, "*"))
        mprintf("  %2d: (%d, %3d) = [%s]\n", i, par(i), chr(i), phr(i));
    end
    if cur <> 0 then
        mprintf("Final phrase      : sent as (parent=%d, symbol=%d)\n", tokI($), tokC($));
    else
        mprintf("Final phrase      : none (input ended on a new phrase)\n");
    end
    mprintf("Payload bits      : %d (+%d padding bits)\n", nb, padn);
    mprintf("Packet size       : 3 B header + %d B payload = %d bytes\n", size(payload, "*"), 3 + size(payload, "*"));
endfunction
