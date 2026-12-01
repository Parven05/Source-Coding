clear; clc;
cd(get_absolute_file_path("prepare.sce"));

// Read the full original CSV
txt = mgetl("AirQualityUCI.csv");
txt(1) = [];                       // drop header

rows = 1:256;                      // selected rows: 10/03/2004 18:00 to 21/03/2004 09:00
x  = zeros(256,1);                 // temperatures
dt = emptystr(256,1);              // dates
tm = emptystr(256,1);              // times

for k = rows
    f = strsplit(txt(k), ";");
    dt(k) = f(1);                                   // column 1 = Date
    tm(k) = f(2);                                   // column 2 = Time
    x(k)  = strtod(strsubst(f(13), ",", "."));      // column 13 = T (deg C)
end

// Mapping rule: q = round(255*(x-xmin)/(xmax-xmin)), clipped to [0,255]
xmin = min(x);
xmax = max(x);

q = round(255 * (x - xmin) / (xmax - xmin));
q = max(min(q, 255), 0);
mprintf("xmin = %.1f, xmax = %.1f, unique = %d\n", xmin, xmax, length(unique(q)));

// Save the exact 256-byte payload (binary)
fd = mopen("data.bin", "wb");
mput(q', "uc", fd);
mclose(fd);

// Save the same data as a readable CSV
fid = mopen("data.csv", "wt");
mfprintf(fid, "index,date,time,temperature_C,byte\n");
for k = 1:256
    mfprintf(fid, "%d,%s,%s,%.1f,%d\n", k, dt(k), tm(k), x(k), q(k));
end
mclose(fid);
