function d = read_bytes(fname)
    fi = fileinfo(fname);
    fd = mopen(fname, "rb");
    d = mget(fi(1), "uc", fd);
    mclose(fd);
    d = d(:);
endfunction

function write_bytes(fname, v)
    fd = mopen(fname, "wb");
    mput(v(:)', "uc", fd);
    mclose(fd);
endfunction

// bytes -> string of '0'/'1' characters (MSB first)
function s = bytes2bits(b)
    s = strcat(dec2bin(b(:), 8), "");
endfunction

// string of '0'/'1' (length multiple of 8) -> bytes
function b = bits2bytes(s)
    n = length(s) / 8;
    b = zeros(n, 1);
    for i = 1:n
        b(i) = bin2dec(part(s, (i-1)*8+1 : i*8));
    end
endfunction

// Canonical Huffman codes from (symbol, code length) pairs.
// Sorted by (length, symbol); the decoder rebuilds the same codes.
function [syms, lens, codes] = canon_codes(symIn, lensIn)
    K = length(symIn);
    key = lensIn(:) * 1000 + symIn(:);
    [ks, o] = gsort(key, "g", "i");
    syms = symIn(o); lens = lensIn(o);
    syms = syms(:); lens = lens(:);
    codes = emptystr(K, 1);
    code = 0; prevl = lens(1);
    for i = 1:K
        code = code * 2^(lens(i) - prevl);
        prevl = lens(i);
        codes(i) = dec2bin(code, lens(i));
        code = code + 1;
    end
endfunction
