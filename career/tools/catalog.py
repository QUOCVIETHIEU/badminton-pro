"""Run with Python 3.10+. Outputs deterministic English game content, no network."""
import csv, itertools, math, random
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
DATA=ROOT/'data'
def write(path,columns,records):
    with path.open('w',newline='',encoding='utf-8') as stream:
        w=csv.writer(stream,lineterminator='\n')
        w.writerow(columns.split())
        w.writerows(records)

# Each character has an independent stage name, look and tactics. Use score
# distributions only, never copy a player's real identity to game assets.
cast=[]
styles='Retriever Counter Striker Sculptor Deceiver AllRound Rush Anchor'.split()
pools=[
('VN','An Bao Duy Hai Khoa Minh Son Vinh','Chi Dao Ha Lan Ly Mai Ngoc Thao','Cao Le Ho Pham Ngo Vo Tran Do'),
('ID','Ari Bayu Dimas Eka Fajar Jaya Raka Yoga','Ayu Citra Dewi Indah Lila Maya Sari Rini','Praba Sena Mahesa Kirana Nanda Aditya Aruna Kusuma'),
('JP','Ren Kaito Yuta Riku Aoi Shin Kento Toma','Aya Emi Nao Reina Hina Yuna Aki Sora','Kawase Morino Hoshino Araki Ono Fujino Mizuno Endo'),
('IN','Ajay Nikhil Rohan Anil Ravi Kiran Dev Aryan','Meera Ira Anika Mira Riya Priya Asha Tara','Rao Bose Roy Das Kapoor Jain Reddy Sen'),
('MY','Kai Jian Zhi Wen Jun Wei Jin Hao','Yin Lin Mei Jia Xin Min Ning Hui','Tan Lim Goh Chan Ho Low Foo Teh'),
('DK','Elias Mads Emil Rune Finn Lars Oskar Niels','Ida Liv Sofie Freja Astrid Lea Nora Alma','Dahl Lind Skov Dam Lund Berg Holm Birk'),
('FR','Remi Hugo Noe Jules Yan Paul Theo Marc','Ines Alice Lou Jade Elise Emma Nina Zoé','Roux Vidal Noel Legrand Aubry Meyer Faure Caron'),
('BR','Joao Davi Leo Caio Pedro Vitor Bruno Hugo','Rosa Julia Luana Lara Clara Ana Alice Rita','Lima Costa Neves Lago Ramos Mota Prado Rocha'),
('NG','Tobi Ade Chidi Emeka Kola Ayo Kunle Obi','Ada Nneka Tola Ijeoma Amara Ngozi Temi Chika','Adebayo Eze Nwosu Bello Okoro Umeh Lawal Musa'),
('AU','Adam Cal Liam Ari Noah Evan Blake Dean','April Eve Isla June Mia Lily Erin Rose','Wren Shaw Park West Lane King Mills Brooks'),
('KR','Junho Taeho Jiho Joon Minho Jaeho Seojun Doyun','Yuna Jimin Hana Yujin Hayun Haeun Nari Mira','Han Seo Kim Park Shin Na Song Ko'),
('CN','Yi Feng Rui Lei Cheng Tao Yuan Jun','Yu Xue Ling Na Xin Li Yan Fei','Luo He Zhang Huang Yang Xu Gu Qin')]
for div in ['MS','WS']:
    rng=random.Random('RC01'+div)
    names=[(cc,g+' '+s) for cc,m,w,last in pools for g,s in itertools.product((m if div=='MS' else w).split(),last.split())]
    rng.shuffle(names)
    scores=sorted([int(r['points']) for r in csv.DictReader(open(ROOT/'reference/rank-2026-12-22.csv')) if r['division']==div],reverse=True)
    for slot,(cc,name) in enumerate(names[:500],1):
        strength=(500-slot)/499
        rating=round(42+42*strength+14*strength**12)
        style=rng.choice(styles)
        cast.append([f'{div}{slot:03}',div,slot,name,cc,round(scores[slot-1]/10)*10,rating,style,
            'L' if rng.random()<.18 else 'R',rng.randint(162,194)-(7 if div=='WS' else 0),
            rng.randrange(2**31),rng.randint(1,12),rng.randint(1,8),rng.randint(1,6),rng.randint(1,9)])
write(DATA/'opponents.csv','id division slot alias nation start_points rating style hand height_cm face_seed jaw eyes brows hair',cast)

# item id, category, name, tier, finish, power, accuracy, stamina, recovery,
# shape, colors, motif, detail and speed. Each category has one job: rackets
# give power (shuttle speed) and accuracy, shoes give speed, kits give stamina
# and drinks restore energy during a match. Accessories are cosmetic.
items=[]
series=['Yard','Mica','Kite','Gale','Fjord','Comet','Vesper','Solstice']
rarities='Starter Common Uncommon Rare Epic Elite Legendary Mythic'.split()
palettes=['334155/E2E8F0','045D67/7FFFD4','203358/FAB55C','711B46/FF92A9','005C95/A3EEFF','8F290D/FFDB66','251954/DAB6FF','101522/D8FE50']
for c,(group,shapes,weights,base) in enumerate([
 ('Racket',['Oval','Box','Isometric','Aero'],(3,2,1),100),
 ('Shoes',['Pivot','Glide','Flex','Dash'],(1,2,3),80),
 ('Kit',['Raglan','Chevron','Panel','Fade'],(1,1,2),60),
 ('Accessory',['Band','Wrap','Sleeve','Tape'],(1,2,1),40)]):
    for tier in range(8):
        for v in range(1 if tier==0 else 3):
            base=tier*3//2
            power=accuracy=stamina=speed=0
            if group=='Racket':
                power=base+(1+tier//3 if v==0 else tier//4 if v==2 else 0)
                accuracy=base+(1+tier//3 if v==1 else tier//4 if v==2 else 0)
            elif group=='Shoes':
                speed=base+(v if tier else 0)
            elif group=='Kit':
                stamina=base+(v if tier else 0)
            stats=[power,accuracy,stamina]
            key='RSKA'[c]+str(tier)+str(v)
            shape=shapes[(tier+v)%4]
            price=round(base*[0,.55,1.5,3.6,9,24,60,140][tier]*(1+.06*v))
            items.append([key,group,series[tier]+' '+shape+' '+['Force','Line','Endure'][v] if tier else 'Yard '+shape,
                tier,rarities[tier],price,*stats,0,shape,palettes[tier],['Arc','Slash','Orbit'][v],(tier*3+v+c)%9+1,speed])
for v,label in enumerate(['Citrus','Mint','Berry','Ginger','Polar','Ember']):
    items.append(['D'+str(v),'Drink',label+' Boost',v+1,rarities[v+1],[8,17,28,45,70,95][v],0,0,0,[10,18,25,30,40,50][v],'Bottle',palettes[v+1],'Drop',v+1,0])
write(DATA/'items.csv','id category name tier rarity price power accuracy endurance recovery shape colors motif detail speed',items)
# Tier, unlock chapter (completed), unused level, rank ceiling, min R/S/K/A, fitness,
# fee, travel, champion dollars, champion points, draw, qualifier field MS/WS.
# Late prizes and tier 4+ prices were rebalanced on 2026-12-22 against a
# full route simulation (test/career_route_test.dart).
tiers=[
('Club',0,1,0,'0000',20,0,0,40,0,8,0,0),
('District',1,2,0,'1000',30,5,0,85,0,16,0,0),
('Province',2,3,0,'1100',35,10,5,160,150,16,0,0),
('National',3,5,0,'1110',45,15,10,300,500,32,0,0),
('Trials',4,6,0,'2111',55,0,0,390,400,8,0,0),
('Future',5,8,0,'2211',45,20,25,450,1700,32,0,0),
('Series',6,10,400,'2221',50,30,35,560,2500,32,0,0),
('Challenge',7,13,260,'3222',55,40,55,700,4000,32,0,0),
('Lift100',8,16,160,'3322',55,55,80,900,5500,32,16,8),
('Lift300',10,20,95,'3332',60,85,120,1150,7000,32,16,8),
('Lift500',12,25,80,'4433',65,120,150,1500,9200,32,16,8),
('Lift750',14,30,48,'4443',70,160,210,2000,11000,32,0,0),
('Crown',16,35,40,'5544',75,220,300,2800,12000,32,0,0),
('Continental',9,18,120,'3322',60,30,70,1000,7000,32,0,0),
('Nations',11,21,85,'3332',60,0,0,1200,0,16,0,0),
('World',17,38,64,'5554',75,0,250,3800,14500,64,0,0),
('Finals',18,40,16,'6555',80,0,200,4500,14000,8,0,0),
('Games',19,42,16,'6655',85,0,0,5500,14500,32,0,0)]
events=[]; refs=[]
def add(tier,week,name,ref,zone='ALL',fmt='KO',period=1,offset=1):
    kind,chapter,level,rank,gear,health,fee,travel,prize,pts,draw,qm,qw=tiers[tier]
    num=sum(e[1]==kind for e in events)
    eid=f'T{tier:02}-{num+1:02}'
    item=('RSKA'[(num+tier)%4]+str(min(7,tier//2+1))+str(num%3))
    # Entry follows the world ranking, as on the BWF tour. The level,
    # accessory and fitness columns are kept for older saves and are 0:
    # accessories are cosmetic and there is no weekly fitness.
    events.append([eid,kind,name,week,period,offset,zone,fmt,draw,qm,qw,chapter,0,rank,*gear[:3],0,0,fee,travel,
                   round(prize*(1+.04*(num%4))),pts,item,'D'+str(min(5,tier//3)),1+int(tier>=10),['Timber','Pacific','Orchid','Ember'][num%4]])
    refs.append([eid,ref])
# Event names say what the event is: a club night by month, a province by
# region, a world region on the international tour, a continent, the world.
# Every name has a Vietnamese form for the in-game lexicon (event_names.txt).
VI={}
def named(en,vi):
    VI[en]=vi
    return en
MONTHS='January February March April May June July August September October November December'.split()
REGIONS=[('Southeast Asia','Đông Nam Á'),('East Asia','Đông Á'),('South Asia','Nam Á'),('Northern Europe','Bắc Âu'),
 ('Western Europe','Tây Âu'),('Africa','châu Phi'),('North America','Bắc Mỹ'),('Oceania','châu Đại Dương'),
 ('Central Asia','Trung Á'),('Southern Europe','Nam Âu'),('Latin America','Mỹ Latinh'),('West Asia','Tây Á'),('Eastern Europe','Đông Âu')]
for week in [1,6,11,16,21,26,31,36,41,46,51]:
    month=(week-1)*12//52+1
    add(0,week,named(f'{MONTHS[month-1]} Club Cup',f'Cúp CLB tháng {month}'),'Local club open')
for leg,week in enumerate([3,13,23,33,43],1):
    add(1,week,named(f'District Cup Leg {leg}',f'Cúp Quận/Huyện chặng {leg}'),'District championships')
for week,(en,vi) in zip([5,15,25,35,45,12,29,40],[('North Province Open','Giải Tỉnh miền Bắc'),('South Province Open','Giải Tỉnh miền Nam'),
        ('Central Province Open','Giải Tỉnh miền Trung'),('Coastal Province Open','Giải Tỉnh Duyên hải'),('Highland Province Open','Giải Tỉnh Tây Nguyên'),
        ('Delta Province Open','Giải Tỉnh Đồng bằng'),('Capital City Open','Giải Thủ đô'),('Mountain Province Open','Giải Tỉnh Miền núi')],strict=True):
    add(2,week,named(en,vi),'Provincial championships')
for week,(en,vi) in zip([8,20,32,44],[('National Spring Championships','Giải Quốc gia mùa Xuân'),('National Cup','Cúp Quốc gia'),
        ('National Autumn Championships','Giải Quốc gia mùa Thu'),('National Championships','Giải Vô địch Quốc gia')],strict=True):
    add(3,week,named(en,vi),'National championships')
for n,week in enumerate([10,22,34,48],1):
    add(4,week,named(f'National Team Trials Round {n}',f'Tuyển chọn Đội tuyển Quốc gia đợt {n}'),'National team selection trials',fmt='PODS')
def regional(tier,weeks,en,vi,ref,start):
    for n,week in enumerate(weeks):
        r_en,r_vi=REGIONS[(start+n)%len(REGIONS)]
        add(tier,week,named(en.format(r_en),vi.format(r_vi)),ref)
regional(5,[2,9,17,24,30,38,42,49],'{} Futures','Giải Triển vọng {}','BWF Future Series',0)
regional(6,[4,12,18,27,37,47],'{} International','Giải Quốc tế {}','BWF International Series',2)
regional(7,[7,14,21,29,39,46],'{} Challenge','Giải Thử thách {}','BWF International Challenge',4)
# The weeks are the game's recurring schedule, never live dates.
regional(8,[6,11,16,23,30,35,41,47],'{} Tour 100','Tour 100 {}','BWF Super 100',1)
regional(9,[3,7,12,15,19,24,27,34,39,43,48],'{} Tour 300','Tour 300 {}','BWF Super 300',0)
regional(10,[4,10,18,25,32,37,42,46],'{} Tour 500','Tour 500 {}','BWF Super 500',3)
regional(11,[2,13,28,36,40,44],'{} Tour 750','Tour 750 {}','BWF Super 750',5)
regional(12,[1,9,22,38],'{} Tour 1000','Tour 1000 {}','BWF Super 1000',0)
for zone,en,vi,ref in [('AS','Asia','châu Á','Badminton Asia Championships'),('EU','Europe','châu Âu','European Championships'),
        ('AF','Africa','châu Phi','African Championships'),('PA','Americas','châu Mỹ','Pan Am Championships'),('OC','Oceania','châu Đại Dương','Oceania Championships')]:
    add(13,14,named(en+' Championships','Giải Vô địch '+vi),ref,zone)
    add(13,33,named(en+' Games','Đại hội Thể thao '+vi),dict(AS='Asian Games',EU='European Games',AF='African Games',PA='Pan American Games',OC='Pacific Games')[zone],zone,period=4,offset=2)
    add(14,8,named(en+' Team Championships','Giải Đồng đội '+vi),ref.replace('Championships','Team Championships'),zone,'TEAM')
add(14,20,named('World Mixed Team Cup','Cúp Đồng đội Hỗn hợp Thế giới'),'Sudirman Cup',fmt='MIXED_TEAM',period=2)
add(14,20,named("World Men's Team Cup",'Cúp Đồng đội Nam Thế giới'),'Thomas Cup','MS','TEAM',2,2)
add(14,20,named("World Women's Team Cup",'Cúp Đồng đội Nữ Thế giới'),'Uber Cup','WS','TEAM',2,2)
add(15,31,named('World Championships','Giải Vô địch Thế giới'),'BWF World Championships')
add(16,50,named('World Tour Finals','Chung kết Tour Thế giới'),'BWF World Tour Finals',fmt='PODS')
add(17,29,named('World Games','Đại hội Thể thao Thế giới'),'Olympic Games badminton',fmt='GROUP32',period=4,offset=4)
assert len(set(e[2] for e in events))==len(events), 'event names must be unique'
(ROOT/'tools/event_names.txt').write_text(''.join(f'{en}|{vi}\n' for en,vi in VI.items()),encoding='utf-8')
write(DATA/'events.csv','id tier name week period offset scope format draw q_ms q_ws chapter level max_rank racket shoes kit accessory fitness entry travel prize points first_item repeat_item qty venue',events)
write(ROOT/'reference/events.csv','id inspiration',refs)
print(len(events),'events,',len(items),'items,',len(cast),'characters')
