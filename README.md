# Source Coding for a Real Telemetry Stream

A small monitoring device has to send 256 readings over a slow digital link. In this project we take real temperature readings, turn them into 256 bytes, and test three lossless compression methods (Huffman, RLE and LZ78) to find which one should be used.

## Table of contents

| Section | What we do | Readme |
|---|---|---|
| A. Data preparation | Map 256 real temperatures to bytes (0-255) | [prepare.md](1.%20Data/prepare.md) |
| B. Source analysis | Frequencies, entropy, runs, histogram, fixed-length baseline | [analysis.md](2.%20Analysis/analysis.md) |
| C. Source coding | Huffman, RLE and LZ78 encoders and decoders | [compress.md](3.%20Compress/compress.md) |
| D. Verification | Byte-by-byte check, SHA-256, two extra tests, packet sizes | [verify.md](4.%20Verify/verify.md) |
| E. Engineering decision | Recommend one method for the link | To be added |

## Data source

- **Dataset:** [Air Quality, UCI Machine Learning Repository](https://archive.ics.uci.edu/dataset/360/air+quality)
- **Channel:** temperature (column `T`) in °C
- **Rows used:** first 256 hourly readings, 10/03/2004 18:00 to 21/03/2004 09:00
- **License:** CC BY 4.0

## How to run

Run the scripts in this order in Scilab:

1. `1. Data/prepare.sce`
2. `2. Analysis/analysis.sce`
3. `3. Compress/compress.sce`
4. `4. Verify/verify.sce`

## Conclusion

All three methods are lossless, but on our real data every packet is bigger than the 256-byte fixed-length baseline. The temperature data has many different values and almost no repeats, so the overhead of each method costs more than it saves. Each method only wins on the kind of data it was made for, as the two extra tests show.
