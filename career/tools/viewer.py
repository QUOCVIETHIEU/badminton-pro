"""Render the offline design reference. This file is never a game asset."""
from pathlib import Path
from html import escape
import csv
base=Path(__file__).resolve().parents[1]
def read(file):
    with (base/file).open() as f: return list(csv.DictReader(f))
events=read('data/events.csv')
refs={r['id']:r['inspiration'] for r in read('reference/events.csv')}
items=read('data/items.csv')
names={i['id']:i['name'] for i in items}
s=['''<!doctype html><html lang="vi"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Rally Court · Career</title>
<style>
*{box-sizing:border-box}body{margin:auto;max-width:1380px;padding:4vw;color:#edf5ff;background:#081527;font:15px/1.55 system-ui,sans-serif}
header{border-bottom:1px solid #314555;padding-bottom:20px}b,small{color:#cbff57}small{font-weight:bold;letter-spacing:2px}h1{font-size:clamp(38px,6vw,82px);letter-spacing:-.055em;line-height:1;margin:16px 0}p{color:#c0cede}button,input{font:inherit;border:1px solid #375169;border-radius:9px;color:inherit;padding:10px 15px;background:#102238}button{cursor:pointer}button.on{color:#04182a;background:#cdff60}nav{display:flex;gap:7px;overflow:auto;white-space:nowrap;padding:12px 0}aside{position:sticky;top:0;background:#081527;z-index:2;padding-bottom:12px}input{width:min(100%,420px)}output{margin-left:12px;color:#8ae1cd}section{overflow:auto}article{display:grid;grid-template-columns:repeat(auto-fill,minmax(266px,1fr));gap:15px}div{background:#13263d;border-radius:14px;padding:19px;overflow:hidden}h2{margin:8px 0;font-size:21px}svg{display:block;width:100%;height:132px;background:#0a192c;border-radius:10px;margin:8px 0}table{border-collapse:collapse;width:100%;white-space:nowrap;font-size:14px;font-variant-numeric:tabular-nums}td,th{text-align:left;padding:10px;border-bottom:1px solid #23394f}th{color:#85deca}tr:hover{background:#203952}td:first-child{color:#caff58}em{color:#88d3ff}footer{color:#97abc1;font-size:13px;margin-top:24px} [hidden]{display:none!important}
</style>
<header><small>RALLY COURT　 /　 OFFLINE CAREER　 01</small><h1>The Last Court</h1>Hạng 500　→　Đội tuyển quốc gia　→　Số 1 thế giới</header>
<aside><nav></nav><input type=search placeholder="Tìm theo tên, mã hoặc cấp…" aria-label="Tìm kiếm"><output></output></aside>''']
def start(label,note):
    s.append(f'<section data-title="{label}"><p>{note}</p>')
def table(headers,rows):
    s.append('<table><thead><tr>'+''.join('<th>'+h+'</th>' for h in headers.split('|'))+'</tr></thead><tbody>')
    for row in rows: s.append('<tr>'+''.join('<td>'+escape(str(a))+'</td>' for a in row)+'</tr>')
    s.append('</tbody></table></section>')
start('Hành trình','Mỗi chương có thoại thắng và thua. Tiền thưởng chương chỉ nhận một lần.')
s.append('<article>')
for r in read('data/chapters.csv'):
    s.append('''<div><small>{id}　/　{tier}　·　{target}</small><h2>{title}</h2><p>{scene}</p><b>+ ${bonus}</b> · {opponent}<p>✓ {win_line}</p><em>↻ {loss_line}</em></div>'''.format(**r))
s.append('</article></section>')
start('Giải đấu','Cấp đồ theo thứ tự vợt / giày / áo / phụ kiện. Chi phí đã gồm đi lại. Hạng 0 mở tự do. Kéo ngang để xem toàn bộ.')
table('Mã|Giải|Cấp|Tuần|Năm đầu / chu kỳ|Khu vực|Xong chương|Lv|Top|Cấp đồ|Fitness|Chi phí|Vô địch|Điểm|Lần đầu|Lần sau|Thể thức|Tham chiếu',(
 [r['id'],r['name'],r['tier'],r['week'],r['offset']+' / '+r['period'],r['scope'],r['chapter'],r['level'],r['max_rank'],' / '.join(r[k] for k in ('racket','shoes','kit','accessory')),r['fitness'],'$'+str(int(r['entry'])+int(r['travel'])),'$'+r['prize'],r['points'],names[r['first_item']],names[r['repeat_item']]+' × '+r['qty'],r['format']+' '+r['draw'],refs[r['id']]] for r in events))
start('Cửa hàng','Phác thảo thiết kế 2D. Lọc theo Racket, Shoes, Kit, Accessory hoặc Drink. Giá bằng tiền trong game.')
s.append('<article>')
for i in items:
    a,b=i['colors'].split('/')
    cat=i['category']
    mark={'Arc':'M134 50 Q154 74 167 45','Slash':'M136 63 L164 43','Orbit':'M142 50 A8 7 0 1 0 158 50 A8 7 0 1 0 142 50'}[i['motif']] if cat!='Drink' else 'M150 42q-15 21 0 21t0-21'
    if cat=='Racket':
        rx,ry={'Oval':(24,34),'Isometric':(26,29),'Box':(28,27),'Aero':(22,33)}[i['shape']]
        radius=12 if i['shape']=='Box' else 19 if i['shape']=='Isometric' else rx
        art=f'<g transform="rotate(60 150 66)"><path d="M150 50V129" stroke="#ccdbe5" stroke-width="4"/><path d="M150 103V136" stroke="#{a}" stroke-width="10"/><rect x="{150-rx}" y="{24-ry}" width="{2*rx}" height="{2*ry}" rx="{radius}" fill="url(#grid)" stroke="#{b}" stroke-width="5"/><path d="M134 0Q150 -12 166 0" stroke="#{a}" stroke-width="5" fill="none"/></g>'
    else:
        path={'Kit':'M122 16L104 24L80 51L102 68L115 56V114H185V56L198 68L220 51L196 24L178 16Q150 46 122 16Z','Shoes':'M78 40L110 48L138 32L180 66L216 76Q235 84 224 97H85Q65 90 78 40Z','Accessory':'M99 33Q150 12 201 33L191 95Q150 109 109 95Z','Drink':'M134 8H166V24L176 38V109H124V38L134 24Z'}[cat]
        art=f'<path d="{path}" fill="#{a}" stroke="#{b}" stroke-width="3"/><path d="{mark}" fill="none" stroke="#{b}" stroke-width="7"/>'
    art+=''.join(f'<path d="M{14+k*6} 114l3 -7" stroke="#{b}" stroke-width="3"/>' for k in range(int(i['detail'])))
    stats=f"Fitness +{i['recovery']}" if cat=='Drink' else f"Power {i['power']}　Aim {i['accuracy']}　Energy {i['endurance']}"
    s.append(f"""<div><small>{i['id']}　/　{i['category']}　·　{i['rarity']}</small><svg viewBox="0 0 300 126">{art}</svg><h2>{i['name']}</h2><b>${i['price']}</b> · {i['shape']} · {i['motif']}<p>{stats}</p></div>""")
s.append('</article></section>')
start('Đối thủ','Nhân vật hư cấu trong game. MS đơn nam, WS đơn nữ. Hạng là vị trí trước khi tạo hồ sơ.')
table('Mã|Hạng|Tên|Quốc gia|Điểm|Chỉ số|Lối chơi|Tay|cm',([r[k] for k in 'id slot alias nation start_points rating style hand height_cm'.split()] for r in read('data/opponents.csv')))
for div,title in [('MS','Đơn nam'),('WS','Đơn nữ')]:
    start(title,'Dữ liệu tham chiếu ngày 22/12/2026 · Badminton Station. Giữ tất cả trường hợp đồng hạng. 100 vị trí đầu đối chiếu điểm với BadmintonCN.')
    table('Hạng|Vận động viên|Đoàn|Điểm|Tên nguồn',([r[k] for k in 'rank name flag_code points source_name'.split()] for r in read('reference/rank-2026-12-22.csv') if r['division']==div))
s.append('''<footer>Rally Court · Design reference only · 2026</footer>
<svg style="position:absolute;width:0;height:0"><defs><pattern id="grid" width="5" height="5" patternUnits="userSpaceOnUse"><path d="M0 5V0H5" stroke="#96b2c8" stroke-width="1" fill="none"/></pattern></defs></svg>
<script>
const sections=[...document.querySelectorAll('section')], input=document.querySelector('input'),nav=document.querySelector('nav')
let rows=[]
function filter(){
 let n=0,query=input.value.trim().toLowerCase()
 for(const row of rows){row.hidden=!!query&&!row.textContent.toLowerCase().includes(query); if(!row.hidden)n++}
 document.querySelector('output').textContent=n+' / '+rows.length
}
sections.forEach((section,i)=>{
 const b=document.createElement('button'); b.textContent=section.dataset.title;nav.append(b)
 b.onclick=()=>{sections.forEach((x,j)=>x.hidden=i!==j); for(const x of nav.children)x.classList.toggle('on',x===b)
 rows=section.querySelectorAll('article>div,tbody>tr');input.value='';filter();window.scrollTo(0,0)}
})
input.oninput=filter; nav.firstChild.click()
</script></html>''')
(base/'index.html').write_text('\n'.join(s))
