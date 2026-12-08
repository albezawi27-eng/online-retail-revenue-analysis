"""Convert UCI Online Retail II (online_retail_II.xlsx) into two CSVs, one per sheet.

The xlsx ships two sheets, "Year 2009-2010" and "Year 2010-2011". Each becomes one CSV with
the same eight columns in the same order, so both can be loaded into one MySQL table with
LOAD DATA LOCAL INFILE.

    python xlsx_to_csv.py /path/to/online_retail_II.xlsx /path/to/data

InvoiceDate is written as text 'YYYY-MM-DD HH:MM:SS' because the MySQL table stores dates as
text (same convention as the Olist project). Blank Customer ID stays blank; the load file
turns it into NULL.
"""
import csv, sys, datetime
from openpyxl import load_workbook

HEADER = ["Invoice", "StockCode", "Description", "Quantity", "InvoiceDate",
          "Price", "Customer ID", "Country"]
SHEETS = {"Year 2009-2010": "online_retail_II_2009_2010.csv",
          "Year 2010-2011": "online_retail_II_2010_2011.csv"}

def fmt_date(v):
    if isinstance(v, (datetime.datetime, datetime.date)):
        return v.strftime("%Y-%m-%d %H:%M:%S")
    return "" if v is None else str(v).strip()

def fmt_num(v):
    if v is None:
        return ""
    if isinstance(v, float):
        return ("%d" % v) if v == int(v) else repr(v)
    return str(v)

def main(xlsx, outdir):
    wb = load_workbook(xlsx, read_only=True, data_only=True)
    for sheet, name in SHEETS.items():
        ws = wb[sheet]
        path = f"{outdir}/{name}"
        n = 0
        with open(path, "w", newline="", encoding="utf-8") as f:
            w = csv.writer(f, quoting=csv.QUOTE_MINIMAL, lineterminator="\n")
            w.writerow(HEADER)
            for i, row in enumerate(ws.iter_rows(values_only=True)):
                if i == 0:
                    continue
                if row is None or all(c is None for c in row):
                    continue
                inv, code, desc, qty, dt, price, cust, country = row[:8]
                w.writerow([
                    "" if inv is None else str(inv).strip(),
                    "" if code is None else str(code).strip(),
                    "" if desc is None else str(desc).strip(),
                    fmt_num(qty),
                    fmt_date(dt),
                    fmt_num(price),
                    "" if cust is None else fmt_num(cust),
                    "" if country is None else str(country).strip(),
                ])
                n += 1
        print(f"{path}: {n} rows")
    wb.close()

if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
