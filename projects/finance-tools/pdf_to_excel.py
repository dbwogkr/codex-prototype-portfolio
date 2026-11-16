"""Extract text-based PDF tables with Tabula; never overwrite an existing output."""
import argparse
from pathlib import Path
from datetime import datetime
import tabula
import pandas as pd

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('pdf', type=Path)
    parser.add_argument('--pages', default='all')
    parser.add_argument('--mode', choices=['lattice', 'stream'], default='lattice')
    args = parser.parse_args()
    if not args.pdf.is_file() or args.pdf.suffix.lower() != '.pdf':
        parser.error('Provide an existing PDF file.')
    tables = tabula.read_pdf(str(args.pdf.resolve()), pages=args.pages, multiple_tables=True,
                            lattice=args.mode == 'lattice', stream=args.mode == 'stream')
    tables = [t for t in tables if not t.empty]
    if not tables:
        raise SystemExit('No tables found. Try --mode stream or select an area in Tabula. Scanned PDFs need OCR first.')
    output = Path(__file__).parent / 'converted' / f'{args.pdf.stem}-{datetime.now():%Y%m%d-%H%M%S-%f}'
    output.mkdir(parents=True, exist_ok=False)
    with pd.ExcelWriter(output / 'tables.xlsx', engine='openpyxl') as writer:
        for i, table in enumerate(tables, 1):
            table.to_csv(output / f'table-{i}.csv', index=False, encoding='utf-8-sig')
            table.to_excel(writer, sheet_name=f'Table{i}', index=False)
    print(f'{len(tables)} tables saved to {output}')

if __name__ == '__main__':
    main()
