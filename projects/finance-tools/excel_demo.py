"""Create a separate Excel instance and a sample finance workbook with xlwings."""
from datetime import datetime
from pathlib import Path
import xlwings as xw

def main():
    folder = Path(__file__).parent / 'generated'
    folder.mkdir(exist_ok=True)
    target = folder / f'finance-demo-{datetime.now():%Y%m%d-%H%M%S-%f}.xlsx'
    with xw.App(visible=False, add_book=False) as app:
        book = app.books.add()
        sheet = book.sheets[0]
        sheet.name = 'Monthly Finance'
        sheet.range('A1:D4').value = [
            ['Month', 'Revenue', 'Expense', 'Profit'],
            ['2026-01', 1000000, 600000, '=B2-C2'],
            ['2026-02', 1200000, 700000, '=B3-C3'],
            ['2026-03', 1400000, 750000, '=B4-C4'],
        ]
        sheet.range('A6:C6').value = [['Total', '=SUM(B2:B4)', '=SUM(C2:C4)']]
        sheet.range('D6').formula = '=SUM(D2:D4)'
        sheet.range('A1:D1').color = (31, 78, 121)
        sheet.range('A1:D1').api.Font.Color = 16777215
        sheet.range('B2:D6').number_format = '#,##0'
        sheet.autofit()
        app.calculate()
        total = sheet.range('D6').value
        if total != 1550000:
            raise RuntimeError(f'Unexpected Excel calculation: {total}')
        book.save(str(target))
        book.close()
    print(f'Excel calculation verified. Workbook: {target}')

if __name__ == '__main__':
    main()
