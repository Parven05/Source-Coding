This script looks at the 256 bytes made by `prepare.sce` before we compress them. It counts how often each byte value appears, calculates the entropy, checks for repeated values in a row, draws a histogram, and works out the fixed-length baseline. These results help us guess which compression method will work.

Input: `data.bin` (the 256-byte payload)
Output: `frequency_table.csv`, `histogram.png`, and the results printed in the console

## Loading the bytes

```scilab
fd = mopen("../data/data.bin", "rb");
d  = mget(256, "uc", fd);
mclose(fd);
d = d(:);
N = length(d);
```

`mopen` opens the binary file in read mode (`"rb"`), and `mget` reads 256 numbers from it. `"uc"` (unsigned char) means every number is read as exactly 1 byte, so we get back the same 256 values from 0 to 255 that we saved. `mclose` closes the file. `d = d(:)` makes sure the data is one column, and `N` is the number of values, which is 256. The path `../data/data.bin` means "go up one folder, then into the data folder", because this script is saved inside the `analysis` folder.

## Counting how often each byte appears

```scilab
freq = zeros(256, 1);
for k = 1:N
    freq(d(k) + 1) = freq(d(k) + 1) + 1;
end
```

`freq` is a list of 256 counters, one for each possible byte value from 0 to 255, all starting at 0. The loop goes through the 256 data values one by one and adds 1 to the counter of the value it sees. We write `d(k) + 1` because Scilab lists start at position 1, not 0. So the counter for byte 0 is stored in position 1, the counter for byte 82 is in position 83, and so on.

## Entropy

```scilab
p = freq(freq > 0) / N;
H = -sum(p .* log2(p));
```

Entropy tells us the best average number of bits per symbol that any lossless method could reach, if we ignore overhead. First we keep only the byte values that really appear (`freq > 0`), because log2 of 0 does not exist. Dividing by `N` turns each count into a probability `p`. For example, a byte seen 6 times has p = 6/256. Then `H = -sum(p .* log2(p))` is the entropy formula. The dot in `.*` means we multiply the lists one item at a time.

A simple way to feel it: if the data was all the same value, the entropy would be 0 because nothing is surprising. If all 256 values appeared equally often, the entropy would be 8 bits, the same as the raw size. Our data is somewhere in between, but close to 8.

## Counting runs

```scilab
runs = 1; runlen = 1; maxrun = 1;
for k = 2:N
    if d(k) == d(k-1) then
        runlen = runlen + 1;
        if runlen > maxrun then maxrun = runlen; end
    else
        runs = runs + 1;
        runlen = 1;
    end
end
```

A run is a group of the same value repeated one after another, like `56, 56`. This matters because RLE only works well when runs are long. The loop starts at the second value and compares each value with the one before it. If they are the same, the current run gets longer (`runlen + 1`), and we remember the longest run seen so far in `maxrun`. If they are different, a new run starts, so `runs` goes up by 1 and `runlen` goes back to 1. At the end, `runs` is the total number of runs and `maxrun` is the longest one.

## Finding the most common values

```scilab
[fs, idx] = gsort(freq, "g", "d");
```

`gsort` sorts the counts from biggest to smallest (`"d"` means descending). It gives two things: `fs` is the sorted counts, and `idx` tells us which position each count came from. To turn a position back into a byte value, we subtract 1 (`idx(k) - 1`), which is the opposite of the `+ 1` we used when counting.

## Printing the results

```scilab
mprintf("Distinct byte values : %d of 256\n", sum(freq > 0));
mprintf("Entropy              : %.4f bits/symbol\n", H);
mprintf("Entropy lower bound  : %.1f bits = %.1f bytes\n", H*N, H*N/8);
mprintf("Number of runs       : %d (longest run = %d)\n", runs, maxrun);
mprintf("Top 5 values:\n");
for k = 1:5
    mprintf("  byte %3d  count %d\n", idx(k)-1, fs(k));
end
```

`sum(freq > 0)` counts how many byte values have a counter above 0, which is the number of different values. The entropy lower bound multiplies the entropy by 256 symbols to get the smallest possible size in bits, then divides by 8 to get bytes. The last loop prints the 5 most common values.

## Saving the frequency table

```scilab
fid = mopen("frequency_table.csv", "wt");
mfprintf(fid, "byte;count\n");
for v = 0:255
    if freq(v+1) > 0 then mfprintf(fid, "%d;%d\n", v, freq(v+1)); end
end
mclose(fid);
```

This writes a text file (`"wt"`) with two columns, the byte value and how many times it appears. It uses `;` as the separator. Only values that appear at least once are written, so the file has one header line and 137 data lines (138 lines in total). The counts add up to 256.

## Drawing the histogram

```scilab
scf(0); clf();
bar(0:255, freq, 1);
xlabel("Byte value (0-255)");
ylabel("Count");
title("Histogram of 256 mapped temperature bytes");
xs2png(0, "histogram.png");
```

`scf(0); clf();` opens figure number 0 and clears it. `bar(0:255, freq, 1)` draws one bar for each byte value from 0 to 255, where the height of the bar is how many times that value appears. The next three lines add the labels and the title. `xs2png` saves the figure as the picture `histogram.png`.

## The fixed-length baseline

```scilab
mprintf("\nFixed - length baseline: %d symbols x 8 bits = %d bits = %d bytes\n", N, N*8, N);
```

If we send every symbol as plain 8 bits with no compression, 256 symbols need 256 x 8 = 2048 bits, which is 256 bytes. Every compression method is compared against this number later.

## The output

```
Distinct byte values : 137 of 256
Entropy              : 6.8640 bits/symbol
Entropy lower bound  : 1757.2 bits = 219.6 bytes
Number of runs       : 245 (longest run = 2)
Top 5 values:
  byte  82  count 6
  byte  96  count 6
  byte  86  count 5
  byte  92  count 5
  byte  24  count 4

Fixed - length baseline: 256 symbols x 8 bits = 2048 bits = 256 bytes
```

Only 137 of the 256 possible byte values appear, so many values never show up. The entropy is 6.864 bits per symbol, which is not far below the 8 bits of the raw data. The best any lossless method could do is about 1757 bits, or 219.6 bytes, which is only about 14% smaller than 256 bytes, and that is before adding any overhead such as a codebook or headers.

There are 245 runs in 256 values, so only 11 values repeat the one before them, and the longest run is just 2. The most common bytes are 82 and 96 (6 times each), which are about 13.6 °C and 14.8 °C. After them come 86 and 92 (5 times each). The fifth place, byte 24, is shared with several other bytes that also appear 4 times, so it only shows up because it comes first in the list. A byte that appears only 6 times out of 256 is about 2%, so no single value dominates the data.

## The histogram

<p align="center">
  <img width="610" height="460" alt="histogram" src="https://github.com/user-attachments/assets/0487f928-a40f-4a19-8001-e1572f46121f" />
</p>

The x-axis is the byte value from 0 to 255 and the y-axis is how many times that value appears. The highest bars reach 6, and those are bytes 82 and 96. Most bars are only 1 or 2 high, which agrees with the table: 70 of the 137 values appear just once.

The bars are mostly grouped in the middle, roughly between byte 40 and byte 130, which is the common temperature range of about 10 to 18 °C. On the right side there are only a few short bars, which are the rare hot readings. The left side has a few cold readings too. So the data is spread over a wide range with no strong peak, which is the pattern of data that is hard to compress.

Two small notes about the picture. The numbers on the x-axis are squeezed together and hard to read, because Scilab tries to label every value from 0 to 255. This is only a looks problem and does not change the data. The bars are drawn in black and blue by Scilab's default style, and the colours have no meaning.
