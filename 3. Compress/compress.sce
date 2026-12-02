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
huffman_encode(in_file, "huffman.bin");
rle_encode(in_file, "rle.bin");
lz78_encode(in_file, "lz78.bin");

// Quick sanity check
huffman_decode("huffman.bin", "decoded_huffman.bin");
rle_decode("rle.bin", "decoded_rle.bin");
lz78_decode("lz78.bin", "decoded_lz78.bin");

orig = read_bytes(in_file);
names = ["huffman", "rle", "lz78"];
mprintf("\n=== QUICK CHECK ===\n");
for m = 1:3
    dec = read_bytes("decoded_" + names(m) + ".bin");
    pk = fileinfo(names(m) + ".bin");
    mprintf("%-8s packet %4d bytes   decoded equals input: %s\n", names(m), pk(1), string(isequal(orig, dec)));
end
mprintf("Fixed-length baseline: 256 bytes\n");
