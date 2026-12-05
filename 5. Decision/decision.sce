clear; clc;
base = get_absolute_file_path("decision.sce");
cd(base);

comp = base + ".." + filesep() + "3. Compress" + filesep();

// Shared helpers
exec(comp + "bitutils.sce", -1);

// LZ78 (the chosen method)
exec(comp + "LZ78" + filesep() + "lz78_encode.sce", -1);
exec(comp + "LZ78" + filesep() + "lz78_decode.sce", -1);

// SHA-256 of a file using the OS tool
// The file name is put inside quotes because the folder names have spaces
function h = sha256_file(fname)
    h = "unavailable";
    os = getos();
    if os == "Windows" then
        [st, r] = host("certutil -hashfile """ + fname + """ SHA256");
        if st == 0 & size(r, "*") >= 2 then
            h = convstr(strsubst(r(2), " ", ""), "l");
        end
    elseif os == "Darwin" then
        r = unix_g("shasum -a 256 """ + fname + """");
        if size(r, "*") >= 1 then h = tokens(r(1), " ")(1); end
    else
        r = unix_g("sha256sum """ + fname + """");
        if size(r, "*") >= 1 then h = tokens(r(1), " ")(1); end
    end
    if length(h) <> 64 then h = "unavailable"; end
endfunction

// Encoder: LZ78 packet or raw block, whichever is smaller.
// Packet = 1 B mode flag (0 = raw, 1 = LZ78) + body
function mode = decision_encode(infile, outfile)
    d = read_bytes(infile);
    n = size(d, "*");

    lz78_encode(infile, "lz78.bin");              // normal LZ78 packet
    fi = fileinfo("lz78.bin");
    lzsize = fi(1);

    if lzsize < n then
        mode = 1;                                  // LZ78 is smaller
        body = read_bytes("lz78.bin");
    else
        mode = 0;                                  // fall back to raw
        body = d;
    end
    write_bytes(outfile, [mode; body]);

    mprintf("\n=== DESIGN DECISION: LZ78 with raw fallback ===\n");
    mprintf("Input size        : %d bytes\n", n);
    mprintf("LZ78 packet size  : %d bytes\n", lzsize);
    mprintf("Raw block size    : %d bytes\n", n);
    if mode == 1 then
        mprintf("Mode chosen       : 1 (LZ78), because %d < %d\n", lzsize, n);
    else
        mprintf("Mode chosen       : 0 (raw), because LZ78 %d >= %d\n", lzsize, n);
    end
    fo = fileinfo(outfile);
    mprintf("Packet sent       : %d bytes (1 B mode flag + %d B body)\n", fo(1), fo(1) - 1);
endfunction

// Decoder: reads only the packet file
function decision_decode(infile, outfile)
    p = read_bytes(infile);
    mode = p(1);
    body = p(2 : $);
    if mode == 1 then
        write_bytes("lz78_from_packet.bin", body);
        lz78_decode("lz78_from_packet.bin", outfile);
    else
        write_bytes(outfile, body);
    end
endfunction

// New 64-byte input (a repeating 8-reading cycle, like a heater switching on and off).
// If new64.bin already exists (for example given by the lecturer), it is used as it is.
in_file = base + "new64.bin";
if ~isfile(in_file) then
    cycle = [118; 121; 125; 130; 126; 122; 119; 117];
    write_bytes(in_file, repmat(cycle, 8, 1));
end

// Encode, decode, verify
pk  = base + "decision.bin";
dec = base + "decoded_decision.bin";
mode = decision_encode(in_file, pk);
decision_decode(pk, dec);

orig = read_bytes(in_file);
d    = read_bytes(dec);
if size(d, "*") == size(orig, "*") then
    mism = sum(bool2s(d <> orig));
else
    mism = -1;
end
shaIn = sha256_file(in_file);
shaD  = sha256_file(dec);

mprintf("\n=== VERIFY ===\n");
mprintf("Byte mismatches   : %d of %d\n", mism, size(orig, "*"));
mprintf("SHA-256 input     : %s\n", shaIn);
mprintf("SHA-256 decoded   : %s\n", shaD);
if mism == 0 & shaD == shaIn then
    mprintf("Result            : PASS\n");
else
    mprintf("Result            : FAIL\n");
end
