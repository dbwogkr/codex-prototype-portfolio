"""Query a keyless OpenBB provider and export the observed data."""
import argparse
from datetime import datetime
from pathlib import Path
from openbb import obb

parser = argparse.ArgumentParser()
parser.add_argument('symbol', nargs='?', default='AAPL')
args = parser.parse_args()
result = obb.cboe.equity.quote(symbol=args.symbol, provider='cboe')
frame = result.to_dataframe()
if frame.empty:
    raise SystemExit('The provider returned no rows.')
folder = Path(__file__).parent / 'market-data'
folder.mkdir(exist_ok=True)
filename = folder / f'quote-{datetime.now():%Y%m%d-%H%M%S-%f}.csv'
frame.to_csv(filename, index=False, encoding='utf-8-sig')
print(frame.to_string(index=False))
print(f'Saved: {filename}')
