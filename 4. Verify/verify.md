This script checks that all three methods (Huffman, RLE and LZ78) are really lossless. It encodes and decodes the real 256 bytes and two extra test inputs, then compares every decoded file with its input byte by byte and with SHA-256 checksums. At the end, it prints a table of all packet sizes compared with the fixed-length baseline.

Input: `data.bin` (the 256-byte payload in the `1. Data` folder), plus two test inputs made by this script: `same64.bin` and `alt64.bin`
Output: `verification_report.txt`, `comparison.csv`, `same64_comparison.csv`, `alt64_comparison.csv` (in this folder), and all packets, decoded files and `huffman_codebook.csv` (in the `Huffman`, `RLE` and `LZ78` folders)

## What we are checking

**Byte-by-byte comparison** looks at every position in the decoded file and checks that it has the same value as the input. If even one byte is different, the method is not lossless.

**SHA-256** is a checksum. It turns a whole file into a 64-character code, and if even one bit of the file changes, the code becomes completely different. So if the decoded file has the same SHA-256 as the input, the two files are the same.

**Two extra tests** show how each method behaves on very different data:
- **64 identical bytes** (all 100), the best case for RLE
- **64 alternating bytes** (20, 200, 20, 200, ...), the worst case for RLE

## Setting the folders

```scilab
base = get_absolute_file_path("verify.sce");
cd(base);
comp = base + ".." + filesep() + "3. Compress" + filesep();
```

`base` is this script's folder (`4. Verify`), and `cd` moves Scilab into it. `comp` points to the `3. Compress` folder, where the encoders and decoders are saved. We use the same code from Section C, so we test exactly what we built.

## Loading the functions

```scilab
exec(comp + "bitutils.sce", -1);
exec(comp + "Huffman" + filesep() + "huffman_encode.sce", -1);
exec(comp + "Huffman" + filesep() + "huffman_decode.sce", -1);
exec(comp + "RLE" + filesep() + "rle_encode.sce", -1);
exec(comp + "RLE" + filesep() + "rle_decode.sce", -1);
exec(comp + "LZ78" + filesep() + "lz78_encode.sce", -1);
exec(comp + "LZ78" + filesep() + "lz78_decode.sce", -1);
```

This loads the helpers and the six encoder and decoder functions from `3. Compress`, the same way as `compress.sce`.

## Making the output folders

```scilab
folders = ["Huffman", "RLE", "LZ78"];
for m = 1:3
    if ~isdir(folders(m)) then mkdir(folders(m)); end
end
```

Each method gets its own folder inside `4. Verify` for its packets and decoded files. `isdir` checks if the folder already exists, and `mkdir` makes it if it does not.

## Finding the input file

```scilab
in_file = base + ".." + filesep() + "1. Data" + filesep() + "data.bin";
if ~isfile(in_file) then
    error("Input file not found: " + in_file);
end
```

Same as in `compress.sce`: go up one folder, then into `1. Data`. If the file is missing, the script stops with a clear message.

## Getting the SHA-256 of a file

```scilab
function h = sha256_file(fname)
    h = "unavailable";
    os = getos();
    if os == "Windows" then
        [st, r] = host("certutil -hashfile """ + fname + """ SHA256");
        if st == 0 & size(r, "*") >= 2 then
            h = convstr(strsubst(r(2), " ", ""), "l");
        end
    ...
    if length(h) <> 64 then h = "unavailable"; end
endfunction
```

Scilab has no SHA-256 function of its own, so we ask the operating system. `getos` tells us which system we are on. On Windows we run `certutil`, on Mac `shasum` and on Linux `sha256sum`. `host` runs the command and gives back `st` (0 means it worked) and `r` (the lines it printed).

On Windows, the checksum is on the second line of the output, so we take `r(2)`, remove the spaces with `strsubst`, and make it lowercase with `convstr`. The file name is put inside quotes (`"""`) because our folder names have spaces, like `1. Data`. A real SHA-256 is always 64 characters, so if we get anything else, we write `unavailable` instead.

## Testing one input

```scilab
function [lines, sizes] = run_test(tag, infile, label)
```

This function runs one input through all three methods and checks the results. `tag` is added to the start of every file name (like `same64_`) so the files from different tests do not overwrite each other. `label` is the title printed in the report. It gives back the report `lines` and the packet `sizes`.

### Encoding and decoding

```scilab
pk  = ["Huffman" + s + tag + "huffman.bin", ..
       "RLE"     + s + tag + "rle.bin", ..
       "LZ78"    + s + tag + "lz78.bin"];
...
huffman_encode(infile, pk(1));
...
huffman_decode(pk(1), dec(1));
...
```

`pk` and `dec` hold the file names of the packets and the decoded files, inside each method's folder. Each encoder saves a packet, then each decoder reads only that packet file and saves the rebuilt bytes. The decoder never sees the input file or anything from the encoder's memory, so everything it needs must come from the packet.

### Checking the results

```scilab
orig = read_bytes(infile);
n = size(orig, "*");
shaIn = sha256_file(infile);
...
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
    ...
end
```

First we read the input bytes and get their SHA-256. Then for each method:
- **Same length?** If the decoded file has a different number of bytes, it is already wrong, so `mism` is set to -1.
- **Count mismatches:** `d <> orig` compares every position and gives true where the bytes are different. `bool2s` turns true/false into 1/0, and `sum` counts them.
- **Checksum:** we get the SHA-256 of the decoded file.
- **Packet size:** `fileinfo(...)(1)` is the real size of the packet file in bytes.
- **Verdict:** `PASS` only if there are 0 mismatches and the two SHA-256 codes are the same.

### Saving the comparison table

```scilab
fid = mopen(tag + "comparison.csv", "wt");
mfprintf(fid, "index;input;huffman;rle;lz78;all_equal\n");
for i = 1:n
    eq = bool2s(dm(i,1) == orig(i) & dm(i,2) == orig(i) & dm(i,3) == orig(i));
    mfprintf(fid, "%d;%d;%d;%d;%d;%d\n", i, orig(i), dm(i,1), dm(i,2), dm(i,3), eq);
end
mclose(fid);
```

This saves the byte-by-byte comparison as a CSV file. Every row is one position: the input byte, the byte from each of the three decoders, and `all_equal`, which is 1 if all three match the input. If everything is correct, every row ends with 1.

## Making the test inputs

```scilab
write_bytes("same64.bin", 100 * ones(64, 1));
alt = zeros(64, 1); alt(1:2:64) = 20; alt(2:2:64) = 200;
write_bytes("alt64.bin", alt);
```

`ones(64, 1)` is a list of 64 ones, so `100 * ones(64, 1)` is 64 bytes of 100. For the alternating input, `alt(1:2:64)` means positions 1, 3, 5, and so on, which get 20, and `alt(2:2:64)` means positions 2, 4, 6, and so on, which get 200.

## Running the three tests

```scilab
[l2, s2] = run_test("same64_", "same64.bin", "Test: 64 identical bytes");
[l3, s3] = run_test("alt64_",  "alt64.bin",  "Test: 64 alternating bytes");
[l1, s1] = run_test("",        in_file,      "Real telemetry, 256 bytes");
```

The real data is run last on purpose. `huffman_encode` saves `huffman_codebook.csv` every time it runs, so running the real data last makes sure this file holds the real codebook and not one from a test.

## Moving the codebook

```scilab
cb_new = "Huffman" + filesep() + "huffman_codebook.csv";
if isfile("huffman_codebook.csv") then
    if isfile(cb_new) then deletefile(cb_new); end
    movefile("huffman_codebook.csv", cb_new);
end
```

`huffman_encode` saves the codebook in the main folder, so we move it into the `Huffman` folder. If an old copy is already there, it is deleted first so the new one can take its place.

## The summary and report

```scilab
S = [s1; s2; s3];
...
mputl(all_lines, "verification_report.txt");
```

`S` puts the sizes from all three tests into one table, with one row per input. The script prints the packet sizes and then each size as a percentage of the fixed-length size, where 100% means no change, below 100% is smaller and above 100% is bigger. `mputl` saves all the lines into `verification_report.txt`.

## Verification results

```
--- Real telemetry, 256 bytes ---
Input data.bin: 256 bytes
SHA-256 input        : c48cb81f8062ffb716bb7495104f827a0a423499901c6778eb15ae55e1b8b9f9
Huffman  packet  498 B | byte mismatches: 0 of 256 | SHA-256 c48cb81f8062ffb716bb7495104f827a0a423499901c6778eb15ae55e1b8b9f9 | PASS
RLE      packet  490 B | byte mismatches: 0 of 256 | SHA-256 c48cb81f8062ffb716bb7495104f827a0a423499901c6778eb15ae55e1b8b9f9 | PASS
LZ78     packet  381 B | byte mismatches: 0 of 256 | SHA-256 c48cb81f8062ffb716bb7495104f827a0a423499901c6778eb15ae55e1b8b9f9 | PASS

--- Test: 64 identical bytes ---
Input same64.bin: 64 bytes
SHA-256 input        : d91323a5298f3b9f814db29efaa271f24fbdccedfdd062491b8abc8e07b7fb69
Huffman  packet   13 B | byte mismatches: 0 of 64 | SHA-256 d91323a5298f3b9f814db29efaa271f24fbdccedfdd062491b8abc8e07b7fb69 | PASS
RLE      packet    2 B | byte mismatches: 0 of 64 | SHA-256 d91323a5298f3b9f814db29efaa271f24fbdccedfdd062491b8abc8e07b7fb69 | PASS
LZ78     packet   20 B | byte mismatches: 0 of 64 | SHA-256 d91323a5298f3b9f814db29efaa271f24fbdccedfdd062491b8abc8e07b7fb69 | PASS

--- Test: 64 alternating bytes ---
Input alt64.bin: 64 bytes
SHA-256 input        : 08e3683b8fc6644c4a69f690ffb6d6817afcb6bcc9920eef01b8fb7965f9fc57
Huffman  packet   15 B | byte mismatches: 0 of 64 | SHA-256 08e3683b8fc6644c4a69f690ffb6d6817afcb6bcc9920eef01b8fb7965f9fc57 | PASS
RLE      packet  128 B | byte mismatches: 0 of 64 | SHA-256 08e3683b8fc6644c4a69f690ffb6d6817afcb6bcc9920eef01b8fb7965f9fc57 | PASS
LZ78     packet   26 B | byte mismatches: 0 of 64 | SHA-256 08e3683b8fc6644c4a69f690ffb6d6817afcb6bcc9920eef01b8fb7965f9fc57 | PASS
```

- **All 9 checks PASS:** every method decoded every input with 0 mismatches.
- **SHA-256 matches:** in each test, the checksum of every decoded file is exactly the same as the input's checksum. So all three methods are lossless.
- **Same packets as Section C:** the real data gives the same sizes as in `compress.sce` (498, 490 and 381 bytes), because it is the same code and the same input.

## Test 1: 64 identical bytes

```
=== HUFFMAN ===
Distinct symbols K = 1, N = 64
   100    64    1  0
Kraft sum         : 0.500000 (<= 1 required)
Payload bits      : 64 (+0 padding bits)
Packet size       : 3 B header + 2 B codebook + 8 B payload = 13 bytes

=== RLE ===
Runs (pairs)  : 1
Packet size   : 2 bytes (2 bytes per pair)
First pairs   : (100,64)

=== LZ78 ===
Tokens T = 11, index width W = 4 bits, token = 12 bits
   1: (0, 100) = [100]
   2: (1, 100) = [100 100]
   3: (2, 100) = [100 100 100]
   ...
  10: (9, 100) = [100 100 100 100 100 100 100 100 100 100]
Final phrase      : sent as (parent=8, symbol=100)
Payload bits      : 132 (+4 padding bits)
Packet size       : 3 B header + 17 B payload = 20 bytes
```

- **RLE (2 bytes, 3.1%):** the best result. All 64 bytes are one run, so the whole input is just one pair `(100,64)`.
- **Huffman (13 bytes, 20.3%):** there is only one symbol, but a code cannot be 0 bits long, so it gets the 1-bit code `0`. 64 symbols x 1 bit = 64 bits = 8 bytes. The codebook is only 2 bytes because there is one symbol. The Kraft sum is 0.5 because only half of the code space is used (code `1` is never used), which is still allowed.
- **LZ78 (20 bytes, 31.2%):** every new phrase is one byte longer than the last one (1, 2, 3, ... 10 bytes). The first 10 entries cover 1 + 2 + ... + 10 = 55 bytes. The last 9 bytes are a phrase that is already in the dictionary (entry 9), so there is no new byte to add. The encoder sends it as entry 8 plus the last 100, which rebuilds the same 9 bytes. That makes 11 tokens.
- **Smaller index:** here the biggest index is only 10, so 4 bits are enough (4 bits can count up to 15). Each token is 4 + 8 = 12 bits, so 11 x 12 = 132 bits, plus 4 padding bits = 17 bytes, plus the 3-byte header = 20 bytes. For the real data the index needed 8 bits, so the index width depends on how many tokens there are.

## Test 2: 64 alternating bytes

```
=== HUFFMAN ===
Distinct symbols K = 2, N = 64
    20    32    1  0
   200    32    1  1
Kraft sum         : 1.000000 (<= 1 required)
Payload bits      : 64 (+0 padding bits)
Packet size       : 3 B header + 4 B codebook + 8 B payload = 15 bytes

=== RLE ===
Runs (pairs)  : 64
Packet size   : 128 bytes (2 bytes per pair)
First pairs   : (20,1) (200,1) (20,1) (200,1) (20,1)

=== LZ78 ===
Tokens T = 15, index width W = 4 bits, token = 12 bits
   1: (0,  20) = [20]
   2: (0, 200) = [200]
   3: (1, 200) = [20 200]
   4: (3,  20) = [20 200 20]
   ...
Final phrase      : none (input ended on a new phrase)
Payload bits      : 180 (+4 padding bits)
Packet size       : 3 B header + 23 B payload = 26 bytes
```

- **Huffman (15 bytes, 23.4%):** the best result. There are only two values and each appears 32 times, so 1 bit is enough for each (`0` = 20, `1` = 200). This uses the full code space, so the Kraft sum is exactly 1. 64 bits = 8 bytes, plus a 4-byte codebook (2 symbols) and the 3-byte header.
- **LZ78 (26 bytes, 40.6%):** the pattern repeats, so the phrases quickly get longer, like `[20 200]` then `[20 200 20]`. 15 tokens x 12 bits = 180 bits, plus 4 padding bits = 23 bytes, plus the 3-byte header.
- **RLE (128 bytes, 200%):** the worst result. The value changes at every byte, so there are 64 runs of length 1. Every byte becomes a pair `(value, 1)`, so the packet is exactly double the input.

## Packet size summary

```
--- PACKET SIZES (bytes, incl. codebook, headers, counts, padding) ---
Input              Fixed  Huffman      RLE     LZ78
Real 256 B           256      498      490      381
64 identical          64       13        2       20
64 alternating        64       15      128       26

Size relative to fixed-length baseline (100% = no change):
Real 256 B        194.5%   191.4%   148.8%
64 identical       20.3%     3.1%    31.2%
64 alternating     23.4%   200.0%    40.6%
```

All sizes are the real file sizes, so they already include the header, the codebook, the count fields and the padding.

**When compression makes the data bigger:**
- **Real data, all three methods:** the 256 bytes have 137 different values and almost no repeats. Huffman's codebook (274 bytes) is bigger than what it saves, RLE turns almost every byte into a 2-byte pair, and LZ78's phrases are too short to pay for its 16-bit tokens.
- **RLE on alternating bytes:** there are no runs at all, so RLE doubles the size (200%).

**Main point:** every method is lossless, but each one only wins on the kind of data it was made for. RLE is the best for long runs, Huffman is the best when a few values appear many times, and LZ78 is good when patterns repeat. Our real temperature data has none of these, so all three packets are bigger than the 256-byte fixed-length baseline. Of the three, LZ78 is the smallest (381 bytes).