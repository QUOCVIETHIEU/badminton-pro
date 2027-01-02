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
# The store sells no budget rackets: seven series from $750 to $7,750, each a
# step up in materials (see lib/racket_makes.dart). Prices by variant: Force,
# Line, Endure, so a series ends with its Force. Every racket costs $350 more
# than the one before it. Tier 0 is the club's loan.
racket_prices=[(0,)]+[tuple(750+350*(3*s+k) for k in (2,1,0)) for s in range(7)]
# Kits climb in the same way by $180 from $250, shoes by $220 from $360, but
# there the last variant is the best, so a series ends with its Endure.
gear_prices={'Kit':(250,180),'Shoes':(360,220)}
racket_rarities='Starter Rare Rare Epic Epic Elite Legendary Mythic'.split()
racket_base=[0,3,4,5,6,7,9,10]
# Force, Line, Endure of each series; the store builds its model by these pairs.
racket_palettes=[('334155/E2E8F0',),
 ('0B5A4C/6FE3C6','E4EAEC/19CFA9','DFE8E6/2FBF9D'),
 ('14307A/FF7A1A','FF8A2A/F1ECE2','1B3FA0/FF8F3A'),
 ('4A0818/FF3D5C','B9C2CC/FF5470','9A0F2E/FF6A80'),
 ('0A3F86/35C2FF','E6F5FB/6FD0FF','2A9BDC/A8E6FF'),
 ('23201F/E9B44C','D9B46A/F3D79A','B5280F/FFB21E'),
 ('241560/EBA58C','CDB8FF/C9A7FF','5A2FB0/FF8FB8'),
 ('101522/D8FE50','D5DBE2/D8FE4F','15181F/FFD166')]
for c,(group,shapes,weights,base) in enumerate([
 ('Racket',['Oval','Box','Isometric','Aero'],(3,2,1),100),
 ('Shoes',['Pivot','Glide','Flex','Dash'],(1,2,3),80),
 ('Kit',['Raglan','Chevron','Panel','Fade'],(1,1,2),60)]):
    for tier in range(8):
        for v in range(1 if tier==0 else 3):
            base=tier*3//2
            power=accuracy=stamina=speed=0
            if group=='Racket':
                base=racket_base[tier]
                power=base+(1+tier//3 if v==0 else tier//4 if v==2 else 0)
                accuracy=base+(1+tier//3 if v==1 else tier//4 if v==2 else 0)
            elif group=='Shoes':
                speed=base+(v if tier else 0)
            elif group=='Kit':
                stamina=base+(v if tier else 0)
            stats=[power,accuracy,stamina]
            key='RSK'[c]+str(tier)+str(v)
            shape=shapes[(tier+v)%4]
            price=round(base*[0,.55,1.5,3.6,9,24,60,140][tier]*(1+.06*v))
            rarity,palette=rarities[tier],palettes[tier]
            # Kits and shoes wear the colours of the racket of their series.
            if group in ('Kit','Shoes'):
                palette=racket_palettes[tier][v]
                start,step=gear_prices[group]
                price=start+step*(3*(tier-1)+v) if tier else 0
            if group=='Racket':
                price,rarity,palette=racket_prices[tier][v],racket_rarities[tier],racket_palettes[tier][v]
            items.append([key,group,series[tier]+' '+shape+' '+['Force','Line','Endure'][v] if tier else 'Yard '+shape,
                tier,rarity,price,*stats,0,shape,palette,['Arc','Slash','Orbit'][v],(tier*3+v+c)%9+1,speed])
# Above every series stands one racket, made once: the best of both figures,
# and never asked for by an event. One kit and one pair of shoes go with it.
items.append(['R80','Racket','Eclipse Noir',8,'Immortal',12000,14,14,0,0,'Aero','050507/FFF1C9','Arc',9,0])
items.append(['K80','Kit','Eclipse Noir',8,'Immortal',6000,0,0,14,0,'Panel','050507/FFF1C9','Arc',9,0])
items.append(['S80','Shoes','Eclipse Noir',8,'Immortal',7400,0,0,0,0,'Dash','050507/FFF1C9','Arc',9,14])
# Accessories: one design to each kind, all of them of the top classes, and
# style only. The shape is the kind the app builds (_Kind in lib/prop.dart).
# They climb by $110 from $120.
for n,(no,kind,name,palette) in enumerate(extras:=[
 (1,'grip','Tackline Overgrip','F2F7F5/35D3A4'),
 (2,'wristband','Torrent Wristbands','0D1C54/35A8FF'),
 (3,'headband','Halo Headband','15171D/F0274B'),
 (4,'towel','Drift Towel','F5EFE0/14284F'),
 (6,'flask','Basin Flask','131B33/D98A5E'),
 (7,'sleeves','Tendon Arm sleeves','272B37/A06BFF'),
 (8,'ankle','Anchor Ankle brace','2A2F3C/FF6A1F'),
 (9,'knee','Pillar Knee brace','171A22/24CDF0'),
 (10,'shoeBag','Dock Shoe bag','142550/E0A08C'),
 (11,'smartBand','Vital Smart band','0D0F13/C8F53C'),
 (12,'racketBag','Armory Backpack','0E3A44/D9A94E'),
 (5,'tourBag','Voyager Tour bag','F1F3F7/E8274A')]):
    items.append([f'X{no:02}','Accessory',name,5+n//4,rarities[5+n//4],120+110*n,0,0,0,0,kind,palette,'Mark',5,0])
# Came later, between the grip and the wristbands, so nothing else moved.
items.append(['X13','Accessory','Glacier Hand chalk',5,'Elite',180,0,0,0,0,'chalk','1A2029/9FD8FF','Mark',5,0])
# Drinks: one pack to each taste, not ranked either. They give energy, nothing
# else. The shape is the pack the app builds (lib/drink.dart).
for v,(label,pack,palette) in enumerate([
 ('Citrus','can','123012/D9F53A'),
 ('Mint','squeeze','0C3B3A/5CF2C4'),
 ('Berry','pouch','3A0D3E/FF4F9A'),
 ('Ginger','shot','26140A/FFA62E'),
 ('Polar','alloy','0E2C55/8FDCFF'),
 ('Ember','twist','120B0D/FF6A1F')]):
    items.append(['D'+str(v),'Drink',label+' Boost',v+1,rarities[v+1],[8,17,28,45,70,95][v],0,0,0,[10,18,25,30,40,50][v],pack,palette,'Drop',v+1,0])
write(DATA/'items.csv','id category name tier rarity price power accuracy endurance recovery shape colors motif detail speed',items)
# The road follows badminton_roadmap_spec.md: five acts from the local club
# to the World Games. Names are invented for the game and never copy a real
# federation event. Each tier keeps the id prefix it had in older catalogs so
# saved entries keep pointing at the same kind of event; new tiers take new
# prefixes. Columns: key, id prefix, unlock chapter (completed), rank ceiling,
# min R/S/K/A gear (the club's loan racket serves until the National Open), fee, travel, champion dollars, champion points, draw,
# qualifier field MS/WS. Strength of item rewards follows the list order.
tiers=[
# Act I, local.
('Club',0,0,0,'0000',0,0,40,0,8,0,0),
('District',1,1,0,'0000',5,0,85,0,16,0,0),
('Province',2,2,0,'0100',10,5,160,150,16,0,0),
# Act II, national juniors.
('ClubNationals',18,3,0,'0100',12,5,220,250,16,0,0),
('JuniorU17',19,4,0,'0110',15,10,280,300,32,0,0),
('JuniorU19',20,5,0,'0110',15,10,340,350,32,0,0),
# Act III, national seniors.
('National',3,6,0,'1111',15,10,400,500,32,0,0),
('NationalGames',21,7,0,'1211',0,15,460,600,32,0,0),
# Act IV, international challengers.
('Future',5,8,0,'1221',20,25,520,1700,32,0,0),
('Series',6,9,400,'2222',30,35,600,2500,32,0,0),
('Challenge',7,10,260,'2222',40,55,720,4000,32,0,0),
# Act V, Pro Tour and the majors.
('Lift100',8,11,160,'3322',55,80,900,5500,32,16,8),
('Lift300',9,12,95,'3332',85,120,1150,7000,32,16,8),
('Lift500',10,13,80,'4433',120,150,1500,9200,32,16,8),
('Lift750',11,14,48,'4443',160,210,2000,11000,32,0,0),
('Crown',12,15,60,'5544',220,300,2800,13500,48,0,0),
('Finals',16,16,16,'5544',0,200,3200,16000,8,0,0),
('Continental',13,17,40,'5554',30,200,3400,12000,32,0,0),
('Intercontinental',22,19,32,'6554',0,250,3600,12000,32,0,0),
('World',15,20,64,'6555',0,250,4000,16500,48,0,0),
('Games',17,21,16,'6655',0,0,5500,16500,32,0,0)]
TIER={t[0]:n for n,t in enumerate(tiers)}
events=[]; refs=[]
VI={}
def named(en,vi):
    VI[en]=vi
    return en
def add(kind,week,name,ref,zone='ALL',fmt='KO',period=1,offset=1,eid=None):
    order=TIER[kind]
    _,prefix,chapter,rank,gear,fee,travel,prize,pts,draw,qm,qw=tiers[order]
    # Asia counts as a 1000 event, Europe as a 500 event, the rest as a 300 event.
    if kind=='Continental': pts={'AS':13500,'EU':9200}.get(zone,7000)
    num=sum(e[1]==kind and e[6]==zone for e in events) if zone.startswith('N:') else sum(e[1]==kind and not e[6].startswith('N:') for e in events)
    eid=eid or f'T{prefix:02}-{num+1:02}'
    item=('RSKA'[(num+order)%4]+str(min(7,order//3+1))+str(num%3))
    # A racket is a prize only at the majors; before those it is bought.
    if item[0]=='R' and order<15: item='SKA'[num%3]+item[1:]
    # The one design of its kind: dearer ones at the later events.
    if item[0]=='A': item=f'X{extras[min(11,order*11//20+num%2)][0]:02}'
    # Entry follows the world ranking. The level, accessory and fitness
    # columns are kept for older saves and are 0.
    events.append([eid,kind,name,week,period,offset,zone,fmt,draw,qm,qw,chapter,0,rank,*map(int,gear[:3]),0,0,fee,travel,
                   round(prize*(1+.04*(num%4))),pts,item,'D'+str(min(5,order//4)),1+int(order>=11),['Timber','Pacific','Orchid','Ember'][num%4]])
    refs.append([eid,ref])

# Act I. Friendly names anyone can read: the club, the city, the metro area.
for n,(season,vi,week) in enumerate([('Spring','mùa Xuân',1),('Summer','mùa Hè',14),('Autumn','mùa Thu',27),('Winter','mùa Đông',40)]):
    add('Club',week,named(f'{season} Club Cup',f'Cúp CLB {vi}'),'Local club open')
for side,vi,week in [('North','phía Bắc',3),('South','phía Nam',16),('East','phía Đông',29),('West','phía Tây',42)]:
    add('District',week,named(f'City Cup {side}',f'Cúp Thành phố {vi}'),'City championships')
for name,vi,week in [('Metro Cup','Cúp Đô thị',5),('Metro Cup Autumn','Cúp Đô thị mùa Thu',31)]:
    add('Province',week,named(name,vi),'Metro championships')
# Act II and III, organised by the National League.
add('ClubNationals',8,named('Club Nationals','Giải CLB Toàn quốc'),'National club championships')
add('JuniorU17',11,named('Junior U17 Cup','Giải Trẻ U17'),'National junior championships U17')
add('JuniorU19',19,named('Junior U19 Cup','Giải Trẻ U19'),'National junior championships U19')
add('National',24,named('National Open','Giải Quốc gia Mở rộng'),'National championships')
add('NationalGames',35,named('National Games','Đại hội Thể thao Toàn quốc'),'National multi-sport games',period=4,offset=2)
# Badminton nations get their own domestic events: metro, club, open, games.
# Every name is invented and evokes the country, not a real tournament.
LOCAL={
 'GB':[('Thames Cup','Cúp Sông Thames'),('Shires Club League','Giải CLB Shires'),('Albion Open','Giải Mở rộng Albion'),('Lionheart Games','Đại hội Lionheart')],
 'DK':[('Harbour Cup','Cúp Bến Cảng'),('Viking Club League','Giải CLB Viking'),('Nordlys Open','Giải Mở rộng Nordlys'),('Midsummer Games','Đại hội Giữa Hè')],
 'FR':[('Seine Cup','Cúp Sông Seine'),('Hexagone Club League','Giải CLB Hexagone'),('Tricolore Open','Giải Mở rộng Tricolore'),('Riviera Games','Đại hội Riviera')],
 'CN':[('Yangtze Cup','Cúp Trường Giang'),('Dragon Club League','Giải CLB Rồng'),('Jade Dragon Open','Giải Mở rộng Ngọc Long'),('Great Wall Games','Đại hội Vạn Lý')],
 'JP':[('Sakura Cup','Cúp Hoa Anh Đào'),('Shogun Club League','Giải CLB Shogun'),('Rising Sun Open','Giải Mở rộng Mặt Trời Mọc'),('Fuji Games','Đại hội Phú Sĩ')],
 'KR':[('Han River Cup','Cúp Sông Hàn'),('Taebaek Club League','Giải CLB Taebaek'),('Morning Calm Open','Giải Mở rộng Bình Minh'),('Halla Games','Đại hội Halla')],
 'IN':[('Ganges Cup','Cúp Sông Hằng'),('Monsoon Club League','Giải CLB Gió Mùa'),('Peacock Open','Giải Mở rộng Chim Công'),('Himalaya Games','Đại hội Himalaya')],
 'ID':[('Java Cup','Cúp Java'),('Garuda Club League','Giải CLB Garuda'),('Archipelago Open','Giải Mở rộng Quần Đảo'),('Nusantara Games','Đại hội Nusantara')],
 'MY':[('Straits Cup','Cúp Eo Biển'),('Hibiscus Club League','Giải CLB Dâm Bụt'),('Tiger Open','Giải Mở rộng Mãnh Hổ'),('Rainforest Games','Đại hội Rừng Xanh')],
 'TH':[('Chao Phraya Cup','Cúp Chao Phraya'),('Siam Club League','Giải CLB Xiêm'),('Golden Elephant Open','Giải Mở rộng Voi Vàng'),('Orchid Games','Đại hội Hoa Lan')],
 'VN':[('Red River Cup','Cúp Sông Hồng'),('Mekong Club League','Giải CLB Mê Kông'),('Lotus Open','Giải Mở rộng Hoa Sen'),('Lac Hong Games','Đại hội Lạc Hồng')],
}
for nation,names in LOCAL.items():
    for (kind,week,period,offset),(en,vi) in zip([('Province',5,1,1),('ClubNationals',8,1,1),('National',24,1,1),('NationalGames',35,4,2)],names,strict=True):
        add(kind,week,named(en,vi),'National event, '+nation,'N:'+nation,period=period,offset=offset,eid=f'{nation}{tiers[TIER[kind]][1]:02}')
# Act IV and V. Regions name the international circuit.
REGIONS=[('Southeast Asia','Đông Nam Á'),('East Asia','Đông Á'),('South Asia','Nam Á'),('Northern Europe','Bắc Âu'),
 ('Western Europe','Tây Âu'),('Africa','châu Phi'),('North America','Bắc Mỹ'),('Oceania','châu Đại Dương'),
 ('Central Asia','Trung Á'),('Southern Europe','Nam Âu'),('Latin America','Mỹ Latinh'),('West Asia','Tây Á'),('Eastern Europe','Đông Âu')]
def regional(kind,weeks,en,vi,ref,start):
    for n,week in enumerate(weeks):
        r_en,r_vi=REGIONS[(start+n)%len(REGIONS)]
        add(kind,week,named(en.format(r_en),vi.format(r_vi)),ref)
regional('Future',[2,9,17,24,30,38,42,49],'{} Rookie Cup','Cúp Tân binh {}','Entry-level international',0)
regional('Series',[4,12,18,27,37,47],'{} Challenger 100','Challenger 100 {}','Regional challenger',2)
regional('Challenge',[7,14,21,29,39,46],'{} Challenger 200','Challenger 200 {}','Top challenger',4)
# The weeks are the game's recurring schedule, never live dates.
regional('Lift100',[6,11,16,23,30,35,41,47],'{} Open 100','Open 100 {}','Pro Tour gateway',1)
# The World Tour from 2027: 5 of 1000, 5 of 750, 9 of 500, 8 of 300, 8 of 100.
regional('Lift300',[3,7,12,19,24,34,39,43],'{} Open 300','Open 300 {}','Pro Tour open',0)
regional('Lift500',[4,9,18,25,32,37,40,46,48],'{} Masters 500','Masters 500 {}','Pro Tour masters',3)
regional('Lift750',[2,13,28,36,44],'{} Masters 750','Masters 750 {}','Pro Tour masters',5)
# Royal Classic 1000 is the oldest of the five and the one the road asks for.
for week,(en,vi) in zip([10,1,22,38,42],[('Royal Classic 1000','Royal Classic 1000'),('Pacific Masters 1000','Masters 1000 Thái Bình Dương'),
        ('Eastern Masters 1000','Masters 1000 phương Đông'),('Grand Masters 1000','Grand Masters 1000'),
        ('Nordic Masters 1000','Masters 1000 Bắc Âu')],strict=True):
    add('Crown',week,named(en,vi),'Pro Tour top level',fmt='GROUP48')
add('Finals',50,named('Tour Finals','Chung kết Pro Tour'),'Season finals',fmt='PODS')
for zone,en,vi in [('AS','Asia','châu Á'),('EU','Europe','châu Âu'),('AF','Africa','châu Phi'),('PA','Americas','châu Mỹ'),('OC','Oceania','châu Đại Dương')]:
    add('Continental',14,named(en+' Crown','Giải Vô địch '+vi),'Continental championships',zone)
    add('Continental',33,named(en+' Games','Đại hội '+vi),'Continental games',zone,period=4,offset=2)
add('Intercontinental',26,named('Intercontinental Cup','Cúp Liên lục địa'),'Intercontinental cup')
add('World',31,named('World Crown','Giải Vô địch Thế giới'),'World championships',fmt='GROUP48')
add('Games',29,named('World Games','Đại hội Thế giới'),'Multi-sport world games',fmt='GROUP32',period=4,offset=4)
assert len(set(e[2] for e in events))==len(events), 'event names must be unique'
assert len(set(e[0] for e in events))==len(events), 'event ids must be unique'
(ROOT/'tools/event_names.txt').write_text(''.join(f'{en}|{vi}\n' for en,vi in VI.items()),encoding='utf-8')
write(DATA/'events.csv','id tier name week period offset scope format draw q_ms q_ws chapter level max_rank racket shoes kit accessory fitness entry travel prize points first_item repeat_item qty venue',events)
write(ROOT/'reference/events.csv','id inspiration',refs)
print(len(events),'events,',len(items),'items,',len(cast),'characters')
