This script compresses the 256 bytes made by `prepare.sce` using three methods: Huffman, RLE and LZ78. Each encoder saves a packet file, and each decoder reads that file back to rebuild the bytes. A quick check at the end makes sure the decoded data is the same as the input and shows the size of each packet.

Input: `data.bin` (the 256-byte payload in the `1. Data` folder)
Output: the packet (`huffman.bin`, `rle.bin`, `lz78.bin`) and the rebuilt data (`decoded_huffman.bin`, `decoded_rle.bin`, `decoded_lz78.bin`), each saved in its method's folder (`Huffman`, `RLE`, `LZ78`), plus `huffman_codebook.csv` in the `Huffman` folder and the results printed in the console

## What the three methods do

**Huffman coding** gives every byte value its own code of 0s and 1s. Common values get short codes and rare values get long codes, so we use fewer bits overall. No code is the start of another code (this is called prefix-free), so the decoder always knows where each code ends. The decoder needs the list of codes (the codebook), so it is saved inside the packet.

**RLE (Run Length Encoding)** saves repeated values as a pair: the value and how many times it repeats. For example `56, 56` becomes `(56, 2)`. Each pair is 2 bytes (8 bits for the value, 8 bits for the count). Runs longer than 255 are split, because 8 bits can only count up to 255. RLE only helps when the data has long runs.

**LZ78** builds a dictionary of phrases (short groups of bytes) while reading the data. Each token is (index of the longest phrase already seen, next new byte), and that phrase plus the new byte becomes a new dictionary entry. The decoder builds the same dictionary from the tokens, so the dictionary is not sent. LZ78 works well when groups of bytes repeat.

## Setting the working folder

```scilab
base = get_absolute_file_path("compress.sce");
cd(base);
```

`get_absolute_file_path` gives the folder of this script (`3. Compress`), and `cd` moves Scilab into it. All the file paths after this start from this folder.

## Loading the functions

```scilab
exec(base + "bitutils.sce", -1);
exec(base + "Huffman" + filesep() + "huffman_encode.sce", -1);
exec(base + "Huffman" + filesep() + "huffman_decode.sce", -1);
exec(base + "RLE" + filesep() + "rle_encode.sce", -1);
exec(base + "RLE" + filesep() + "rle_decode.sce", -1);
exec(base + "LZ78" + filesep() + "lz78_encode.sce", -1);
exec(base + "LZ78" + filesep() + "lz78_decode.sce", -1);
```

`exec` runs a `.sce` file so we can use its functions. `bitutils.sce` has helpers like `read_bytes` that all methods use, and each method has its own folder. `filesep()` gives the right slash (`\` on Windows), and `-1` stops Scilab from printing every line while running.

## Finding the input file

```scilab
in_file = base + ".." + filesep() + "1. Data" + filesep() + "data.bin";
if ~isfile(in_file) then
    error("Input file not found: " + in_file);
end
```

`..` means "go up one folder", so the path goes from `3. Compress` to `Source-Coding`, then into `1. Data`. If the file is missing, `error` stops the script with a clear message.

## Setting the output file names

```scilab
s = filesep();
names   = ["huffman", "rle", "lz78"];
folders = ["Huffman", "RLE", "LZ78"];
pk  = folders + s + names + ".bin";
dec = folders + s + "decoded_" + names + ".bin";
```

Each method saves its files in its own folder, next to its `.sce` files. Joining text in Scilab works on a whole list at once, so one line makes all three names. For example, `pk` becomes `Huffman\huffman.bin`, `RLE\rle.bin` and `LZ78\lz78.bin`, and `dec` becomes `Huffman\decoded_huffman.bin` and so on.

## Encoding and decoding

```scilab
huffman_encode(in_file, pk(1));
rle_encode(in_file, pk(2));
lz78_encode(in_file, pk(3));

huffman_decode(pk(1), dec(1));
rle_decode(pk(2), dec(2));
lz78_decode(pk(3), dec(3));
```

Each encoder reads the same 256 bytes and saves its own packet. Each decoder is only given the packet file, not the original data, so everything it needs must be inside the packet. The rebuilt bytes are saved in files starting with `decoded_`.

## Moving the codebook

```scilab
cb_new = "Huffman" + s + "huffman_codebook.csv";
if isfile("huffman_codebook.csv") then
    if isfile(cb_new) then deletefile(cb_new); end
    movefile("huffman_codebook.csv", cb_new);
end
```

`huffman_encode` also saves the codebook as `huffman_codebook.csv`, but it puts it in the main `3. Compress` folder. So we move it into the `Huffman` folder with the other Huffman files. If an old copy is already there, it is deleted first so the new one can take its place.

## Quick check

```scilab
orig = read_bytes(in_file);
mprintf("\n=== QUICK CHECK ===\n");
for m = 1:3
    d = read_bytes(dec(m));
    fi = fileinfo(pk(m));
    mprintf("%-8s packet %4d bytes   decoded equals input: %s\n", names(m), fi(1), string(isequal(orig, d)));
end
mprintf("Fixed-length baseline: 256 bytes\n");
```

For each method, the loop reads the decoded file into `d`. `isequal` gives `T` only if all 256 bytes match the original. `fileinfo` gives information about the packet file, and its first value `fi(1)` is the real packet size in bytes.

This is only a quick check. The full byte-by-byte comparison and SHA-256 checksums are in Section D.

## Huffman results

```
=== HUFFMAN ===
Distinct symbols K = 137, N = 256
Top 10 symbols by frequency:
  byte  freq  len  code
    82     6    6  000111
    96     6    6  001110
    86     5    6  001001
    92     5    6  001011
    24     4    6  000000
    54     4    6  000001
    60     4    6  000010
    64     4    6  000011
    68     4    6  000100
    69     4    6  000101
Prefix-free check : T
Kraft sum         : 1.000000 (<= 1 required)
Code length range : 6 to 8 bits
Payload bits      : 1762 (+6 padding bits)
Packet size       : 3 B header + 274 B codebook + 221 B payload = 498 bytes
```

- **Codes:** 137 different values, same as the analysis. Byte 82 appears 6 times and gets the 6-bit code `000111`. All codes are 6 to 8 bits, not much shorter than 8, because no value appears often (the top one is only 6 out of 256).
- **Prefix-free check = T:** no code is the start of another, so decoding is never confused.
- **Kraft sum = 1:** we add 2 to the power of minus each code length. It must be 1 or less for a prefix-free code. Exactly 1 means no code space is wasted.
- **Payload = 1762 bits** (about 6.88 bits per symbol). The best possible from the analysis was 1757.2 bits, so Huffman is less than 5 bits away. 6 padding bits fill the last byte, so the payload is 221 bytes.
- **Packet = 498 bytes.** The payload alone is smaller than 256 bytes, but the codebook (2 bytes for each of the 137 symbols = 274 bytes) and the 3-byte header make the packet almost double the input.

## RLE results

```
=== RLE ===
Runs (pairs)  : 245
Packet size   : 490 bytes (2 bytes per pair)
First pairs   : (82,1) (79,1) (64,1) (54,1) (56,2)
```

- **245 pairs x 2 bytes = 490 bytes.** The 245 runs match the analysis.
- **Why it is bigger:** almost every count is 1, like `(82,1)`, so one byte becomes two bytes. Only `(56,2)` breaks even.
- The temperature changes a little almost every hour, so there are only 11 repeats and the longest run is 2. RLE almost doubles the size.

## LZ78 results

```
=== LZ78 ===
Tokens T = 189, index width W = 8 bits, token = 16 bits
First ten dictionary entries (index: (parent, symbol) = phrase):
   1: (0,  82) = [82]
   2: (0,  79) = [79]
   3: (0,  64) = [64]
   4: (0,  54) = [54]
   5: (0,  56) = [56]
   6: (5,  57) = [56 57]
   7: (0,  51) = [51]
   8: (7,  46) = [51 46]
   9: (0,  44) = [44]
  10: (4,  48) = [54 48]
Final phrase      : none (input ended on a new phrase)
Payload bits      : 3024 (+0 padding bits)
Packet size       : 3 B header + 378 B payload = 381 bytes
```

- **Tokens:** 189 tokens, each with an 8-bit index and an 8-bit symbol = 16 bits. 8 bits is enough because every index is below 256.
- **Dictionary:** each entry is (parent, symbol), and parent 0 means an empty phrase. So entry 1 `(0, 82)` is just byte 82. Entry 6 `(5, 57)` is entry 5 (`[56]`) plus 57, giving `[56 57]`. This happens because the data starts `82, 79, 64, 54, 56, 56, 57`: the second 56 is already known, so it is joined with the next byte 57.
- **Final phrase = none:** the data ended exactly at the end of a token, so no extra token was needed.
- **Packet = 381 bytes:** 189 x 16 = 3024 bits = 378 bytes (no padding needed), plus the 3-byte header.
- **Why it is bigger:** each token covers only 256 / 189 = 1.35 bytes on average but costs 2 bytes. The data is too short and changes too much for long phrases to repeat.

## Quick check results

```
=== QUICK CHECK ===
huffman  packet  498 bytes   decoded equals input: T
rle      packet  490 bytes   decoded equals input: T
lz78     packet  381 bytes   decoded equals input: T
Fixed-length baseline: 256 bytes
```

All three show `T`, so every decoder rebuilt the 256 bytes exactly. All three methods are lossless.

Compared with the 256-byte baseline:
- **Huffman:** 498 bytes, about 94.5% bigger
- **RLE:** 490 bytes, about 91.4% bigger
- **LZ78:** 381 bytes, about 48.8% bigger (smallest of the three)

**Main point:** none of the methods made the data smaller. This matches the analysis, where the entropy (6.864 bits per symbol) showed the best saving was only about 14% even with no overhead. Huffman gets close to that limit, but its codebook is too big for 256 bytes. RLE fails because there are almost no runs. LZ78 does best, but the data is too short and varied for its dictionary to help.
