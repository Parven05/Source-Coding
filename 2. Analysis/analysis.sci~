clear; clc;
cd(get_absolute_file_path("analysis.sci"));

// Load the saved payload
fd = mopen("../1. Data/data.bin", "rb");
d  = mget(256, "uc", fd);
mclose(fd);
d = d(:);                      // column vector, 256 x 1
N = length(d);

// B1: frequency of each byte value (0..255)
freq = zeros(256, 1);
for k = 1:N
    freq(d(k) + 1) = freq(d(k) + 1) + 1;
end

// Entropy H = -sum p*log2(p), only for symbols that occur
p = freq(freq > 0) / N;
H = -sum(p .* log2(p));

// Run analysis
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

// Dominant values
[fs, idx] = gsort(freq, "g", "d");
mprintf("Distinct byte values : %d of 256\n", sum(freq > 0));
mprintf("Entropy              : %.4f bits/symbol\n", H);
mprintf("Entropy lower bound  : %.1f bits = %.1f bytes\n", H*N, H*N/8);
mprintf("Number of runs       : %d (longest run = %d)\n", runs, maxrun);
mprintf("Top 5 values:\n");
for k = 1:5
    mprintf("  byte %3d  count %d\n", idx(k)-1, fs(k));
end

// Save the full frequency table
fid = mopen("frequency_table.csv", "wt");
mfprintf(fid, "byte;count\n");
for v = 0:255
    if freq(v+1) > 0 then mfprintf(fid, "%d;%d\n", v, freq(v+1)); end
end
mclose(fid);

// Histogram of byte values
scf(0); clf();
bar(0:255, freq, 1);
xlabel("Byte value (0-255)");
ylabel("Count");
title("Histogram of 256 mapped temperature bytes");
xs2png(0, "histogram.png");

// B2: fixed-length baseline
mprintf("\nFixed - length baseline: %d symbols x 8 bits = %d bits = %d bytes\n", N, N*8, N);

