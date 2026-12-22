"""Import locally archived public ranking pages. Never ship the reference file."""
import csv, html, re, sys
from pathlib import Path
src, date = Path(sys.argv[1]), sys.argv[2]
out = Path(__file__).resolve().parents[1]/'reference'
codes=dict(zip('エクアドル Nepal ジャマイカ セルビア Mongolia リトアニア プエルトリコ ケニア カメルーン 北マリアナ諸島 ギリシャ キプロス ルーマニア 中立選手'.split(),'EC NP JM RS MN LT PR KE CM MP GR CY RO AIN'.split()))
rows = []
for div,slug,cn in [('MS','mens','ms'),('WS','womens','ws')]:
    chinese = (src/(cn+'.html')).read_text(encoding='gb18030',errors='replace')
    if date not in chinese: raise ValueError('Top 100 date mismatch')
    latin = {}
    for row in re.findall(r'<tr[^>]*>.*?</tr>',chinese,re.S):
        name = re.search(r'graytext smalltext">([^<]+)',row)
        if not name: continue
        cells = re.sub('<[^>]*>', ' ',row).split()
        latin[int(cells[0]),int(cells[-1])]=html.unescape(name[1]).strip()
    entries=[]
    for p in range(1,7):
        page=(src/f'{slug}{p}.html').read_text()
        if not re.search(f'value="{date}" +selected', page): raise ValueError('Page date mismatch')
        for tr in re.findall(r'<tr[^>]*>.*?</tr>',page,re.S):
            if 'bwf-rank-cell' not in tr: continue
            rank=int(re.search(r'bwf-rank-cell">(\d+)',tr)[1])
            if rank>500: continue
            points=int(re.search(r'bwf-points-cell">([0-9,]+)',tr)[1].replace(',',''))
            flag=re.search('24x18/([a-z-]+).png',tr)
            nation=re.search('bwf-country">([^<]+)',tr)[1]
            original=html.unescape(re.search('<strong>(.*?)</strong>',tr)[1]).strip()
            name=latin.get((rank,points),original)
            entries.append([date,div,rank,name,flag[1].upper() if flag else codes[nation],points,original,nation,p,'matched' if (rank,points) in latin else 'single'])
    if len(entries)<500 or len(set(tuple(e[:6]) for e in entries))!=len(entries): raise ValueError('Incomplete snapshot')
    if any(a[2]>b[2] or a[5]<b[5] for a,b in zip(entries,entries[1:])): raise ValueError('Order mismatch')
    print(div,len(entries),sum(e[-1]=='matched' for e in entries),entries[0],entries[-1],set(e[4] for e in entries if len(e[4])!=2))
    rows+=entries
with (out/f'rank-{date}.csv').open('w',newline='') as f:
    w=csv.writer(f,lineterminator='\n')
    w.writerow('date division rank name flag_code points source_name country_ja page top100_check'.split())
    w.writerows(rows)
