clear; clc;
base = get_absolute_file_path("compress.sce");
cd(base);

// Shared helpers
exec(base + "bitutils.sce", -1);

// Huffman
exec(base + "Huffman" + filesep() + "huffman_encode.sce", -1);
exec(base + "Huffman" + filesep() + "huffman_decode.sce", -1);

// RLE
exec(base + "RLE" + filesep() + "rle_encode.sce", -1);
exec(base + "RLE" + filesep() + "rle_decode.sce", -1);

// LZ78
exec(base + "LZ78" + filesep() + "lz78_encode.sce", -1);
exec(base + "LZ78" + filesep() + "lz78_decode.sce", -1);

// Data as input file
in_file = base + ".." + filesep() + "1. Data" + filesep() + "data.bin";
if ~isfile(in_file) then
    error("Input file not found: " + in_file);
end

// Packets and decoded files go into each method's own folder
s = filesep();
names   = ["huffman", "rle", "lz78"];
folders = ["Huffman", "RLE", "LZ78"];
pk  = folders + s + names + ".bin";
dec = folders + s + "decoded_" + names + ".bin";

// Encode
huffman_encode(in_file, pk(1));
rle_encode(in_file, pk(2));
lz78_encode(in_file, pk(3));

// Quick sanity check
huffman_decode(pk(1), dec(1));
rle_decode(pk(2), dec(2));
lz78_decode(pk(3), dec(3));

// Codebook
cb_new = "Huffman" + s + "huffman_codebook.csv";
if isfile("huffman_codebook.csv") then
    if isfile(cb_new) then deletefile(cb_new); end
    movefile("huffman_codebook.csv", cb_new);
end

orig = read_bytes(in_file);
mprintf("\n=== QUICK CHECK ===\n");
for m = 1:3
    d = read_bytes(dec(m));
    fi = fileinfo(pk(m));
    mprintf("%-8s packet %4d bytes   decoded equals input: %s\n", names(m), fi(1), string(isequal(orig, d)));
end
mprintf("Fixed-length baseline: 256 bytes\n");
