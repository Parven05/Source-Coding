clear; clc;
base = get_absolute_file_path("verify.sce");
cd(base);

comp = base + ".." + filesep() + "3. Compress" + filesep();

// Shared helpers
exec(comp + "bitutils.sce", -1);

// Huffman
exec(comp + "Huffman" + filesep() + "huffman_encode.sce", -1);
exec(comp + "Huffman" + filesep() + "huffman_decode.sce", -1);

// RLE
exec(comp + "RLE" + filesep() + "rle_encode.sce", -1);
exec(comp + "RLE" + filesep() + "rle_decode.sce", -1);

// LZ78
exec(comp + "LZ78" + filesep() + "lz78_encode.sce", -1);
exec(comp + "LZ78" + filesep() + "lz78_decode.sce", -1);

// Output folders for each method (made if missing)
folders = ["Huffman", "RLE", "LZ78"];
for m = 1:3
    if ~isdir(folders(m)) then mkdir(folders(m)); end
end

// Real data as input file
in_file = base + ".." + filesep() + "1. Data" + filesep() + "data.bin";
if ~isfile(in_file) then
    error("Input file not found: " + in_file);
end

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
        [st, r] = host("shasum -a 256 """ + fname + """");
        if st == 0 & size(r, "*") >= 1 then h = tokens(r(1), " ")(1); end
    else
        [st, r] = host("sha256sum """ + fname + """");
        if st == 0 & size(r, "*") >= 1 then h = tokens(r(1), " ")(1); end
    end
    if length(h) <> 64 then h = "unavailable"; end
endfunction

// Run one input through all three methods
function [lines, sizes] = run_test(tag, infile, label)
    s = filesep();
    // Packets and decoded files go into each method's own folder
    pk  = ["Huffman" + s + tag + "huffman.bin", ..
           "RLE"     + s + tag + "rle.bin", ..
           "LZ78"    + s + tag + "lz78.bin"];
    dec = ["Huffman" + s + tag + "decoded_huffman.bin", ..
           "RLE"     + s + tag + "decoded_rle.bin", ..
           "LZ78"    + s + tag + "decoded_lz78.bin"];

    // Encode
    huffman_encode(infile, pk(1));
    rle_encode(infile, pk(2));
    lz78_encode(infile, pk(3));

    // Decode
    huffman_decode(pk(1), dec(1));
    rle_decode(pk(2), dec(2));
    lz78_decode(pk(3), dec(3));

    // Verify
    orig = read_bytes(infile);
    n = size(orig, "*");
    shaIn = sha256_file(infile);
    [p, fn, ext] = fileparts(infile);
    names = ["Huffman", "RLE", "LZ78"];
    lines = [msprintf("--- %s ---", label); ..
             msprintf("Input %s: %d bytes", fn + ext, n); ..
             msprintf("SHA-256 input        : %s", shaIn)];
    sizes = zeros(1, 4);
    dm = zeros(n, 3);
    for m = 1:3
        d = read_bytes(dec(m));
        if size(d, "*") == n then
            mism = sum(bool2s(d <> orig));
            dm(:, m) = d;
        else
            mism = -1;
        end
        shaD = sha256_file(dec(m));
        fi = fileinfo(pk(m));
        sizes(m) = fi(1);
        if mism == 0 & shaD == shaIn then verdict = "PASS"; else verdict = "FAIL"; end
        lines = [lines; ..
            msprintf("%-8s packet %4d B | byte mismatches: %d of %d | SHA-256 %s | %s", ..
                     names(m), fi(1), mism, n, shaD, verdict)];
    end
    sizes(4) = n;

    // byte-by-byte comparison table (stays in the main folder)
    fid = mopen(tag + "comparison.csv", "wt");
    mfprintf(fid, "index;input;huffman;rle;lz78;all_equal\n");
    for i = 1:n
        eq = bool2s(dm(i,1) == orig(i) & dm(i,2) == orig(i) & dm(i,3) == orig(i));
        mfprintf(fid, "%d;%d;%d;%d;%d;%d\n", i, orig(i), dm(i,1), dm(i,2), dm(i,3), eq);
    end
    mclose(fid);
endfunction

// Additional test inputs
write_bytes("same64.bin", 100 * ones(64, 1));            // 64 identical bytes
alt = zeros(64, 1); alt(1:2:64) = 20; alt(2:2:64) = 200;  // 64 alternating bytes
write_bytes("alt64.bin", alt);

// Real data is run LAST so huffman_codebook.csv holds the real codebook.
[l2, s2] = run_test("same64_", "same64.bin", "Test: 64 identical bytes");
[l3, s3] = run_test("alt64_",  "alt64.bin",  "Test: 64 alternating bytes");
[l1, s1] = run_test("",        in_file,      "Real telemetry, 256 bytes");

// Huffman_encode saves its codebook in the main folder, so move it into Huffman
cb_new = "Huffman" + filesep() + "huffman_codebook.csv";
if isfile("huffman_codebook.csv") then
    if isfile(cb_new) then deletefile(cb_new); end
    movefile("huffman_codebook.csv", cb_new);
end

// Summary
S = [s1; s2; s3];
lbl = ["Real 256 B"; "64 identical"; "64 alternating"];
sum_lines = ["--- PACKET SIZES (bytes, incl. codebook, headers, counts, padding) ---"; ..
             msprintf("%-15s %8s %8s %8s %8s", "Input", "Fixed", "Huffman", "RLE", "LZ78")];
for r = 1:3
    sum_lines = [sum_lines; msprintf("%-15s %8d %8d %8d %8d", lbl(r), S(r,4), S(r,1), S(r,2), S(r,3))];
end
sum_lines = [sum_lines; ""; "Size relative to fixed-length baseline (100% = no change):"];
for r = 1:3
    sum_lines = [sum_lines; msprintf("%-15s %7.1f%% %7.1f%% %7.1f%%", lbl(r), ..
        100*S(r,1)/S(r,4), 100*S(r,2)/S(r,4), 100*S(r,3)/S(r,4))];
end

all_lines = [l1; ""; l2; ""; l3; ""; sum_lines];
mprintf("\n\n");
mprintf("%s\n", all_lines);
mputl(all_lines, "verification_report.txt");
mprintf("\nSaved: verification_report.txt and comparison.csv files here, packets and decoded files in Huffman, RLE and LZ78 folders.\n");
