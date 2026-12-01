This script takes 256 temperature readings from the CSV file and changes them into 256 whole numbers between 0 and 255. Then it saves those numbers in two files: a binary file (`data.bin`) that we compress later, and a CSV file (`data.csv`) that is easy to read and check.

Input: `AirQualityUCI.csv`
Output: `data.bin` (exactly 256 bytes) and `data.csv` (readable table)

## Reading the CSV

```scilab
txt = mgetl("AirQualityUCI.csv");
txt(1) = [];
```

`mgetl` reads the whole text file, and every line of the file becomes one item in `txt`. The first line only contains the column names (Date, Time, CO(GT) and so on), so `txt(1) = [];` deletes it. After that, `txt(1)` is the first real reading.

## Choosing the rows

```scilab
rows = 1:256;
x  = zeros(256,1);
dt = emptystr(256,1);
tm = emptystr(256,1);
```

We use the first 256 rows, which are hourly readings from 10/03/2004 18:00 to 21/03/2004 09:00. `x` is an empty list of 256 zeros for the temperatures. `dt` and `tm` are empty lists of text, where we keep the date and the time of each reading so they can be written to the CSV later.

## Getting the date, time and temperature from each row

```scilab
for k = rows
    f = strsplit(txt(k), ";");
    dt(k) = f(1);
    tm(k) = f(2);
    x(k)  = strtod(strsubst(f(13), ",", "."));
end
```

This loop runs 256 times, once for every row. Each line in the CSV is cut into pieces at every `;` using `strsplit`, and each piece is one column. The date is the 1st column, the time is the 2nd column and the temperature is the 13th column.

The file writes decimals with a comma (for example `13,6`), but Scilab needs a dot. So `strsubst` changes the comma into a dot, and `strtod` turns the text `"13.6"` into the real number 13.6. After the loop, `x` holds all 256 temperatures, and `dt` and `tm` hold their dates and times.

## Scaling the temperatures to 0-255

```scilab
xmin = min(x);
xmax = max(x);

q = round(255 * (x - xmin) / (xmax - xmin));
q = max(min(q, 255), 0);
```

One byte can only hold a whole number from 0 to 255, so the decimal temperatures must be converted. First we find the lowest temperature (6.1) and the highest (29.3). Then the formula `(x - xmin) / (xmax - xmin)` changes every temperature into a number between 0 and 1, where the lowest becomes 0 and the highest becomes 1. Multiplying by 255 stretches that to 0-255, and `round` makes it a whole number.

For example, 13.6 °C gives (13.6 - 6.1) / 23.2 = 0.323, then 0.323 x 255 = 82.4, which rounds to 82. So 13.6 °C becomes the byte 82.

The second line is just a safety step to make sure no value goes above 255 or below 0. With this formula it should never happen.

This step loses a tiny bit of detail. One step in `q` is about 0.09 °C, so two very close temperatures can become the same number.

## Checking the result

```scilab
mprintf("xmin=%.1f xmax=%.1f unique=%d\n", xmin, xmax, length(unique(q)));
```

This prints the lowest and highest temperature and how many different byte values were produced (`unique(q)` removes repeats and `length` counts what is left). You should see `xmin=6.1 xmax=29.3 unique=137`. If you do, the data was read correctly.

## Saving the bytes (data.bin)

```scilab
fd = mopen("data.bin", "wb");
mput(q', "uc", fd);
mclose(fd);
```

`mopen` creates the file in binary write mode (`"wb"`), and `fd` is the number we use to refer to that file. `mput` writes the numbers into it, and `"uc"` (unsigned char) means every number takes exactly 1 byte. The `'` after `q` flips the column into a row so it can be written. `mclose` closes the file so everything is saved properly.

The result is a file of exactly 256 bytes. If you open it in Notepad it looks like strange symbols, because it is binary data and not text. This is the file the compression programs use.

## Saving the readable CSV (data.csv)

```scilab
fid = mopen("data.csv", "wt");
mfprintf(fid, "index,date,time,temperature_C,byte\n");
for k = 1:256
    mfprintf(fid, "%d,%s,%s,%.1f,%d\n", k, dt(k), tm(k), x(k), q(k));
end
mclose(fid);
```

This saves the same data as a normal table you can open in Excel or Notepad. This time the file is opened in text mode (`"wt"`) because a CSV is text. It has its own file number `fid`, so it does not mix with `fd` from the binary file. Make sure the last line closes `fid`, otherwise the CSV may not be saved properly.

The first line written is the header. Then the loop writes one line for every reading: the row number (`%d`), the date and time (`%s` means text), the original temperature with one decimal (`%.1f`) and the byte value (`%d`).

The first lines of `data.csv` look like this:

```
index,date,time,temperature_C,byte
1,10/03/2004,18.00.00,13.6,82
2,10/03/2004,19.00.00,13.3,79
3,10/03/2004,20.00.00,11.9,64
```

The CSV is only for reading and for your report, because it shows how every temperature became its byte. The compression programs must still read the `.bin` file.