PRAGMA foreign_keys=ON;
BEGIN IMMEDIATE;
CREATE TABLE item(id TEXT PRIMARY KEY,category TEXT NOT NULL,name TEXT NOT NULL,tier INTEGER,rarity TEXT,price INTEGER CHECK(price>=0),power INTEGER,accuracy INTEGER,endurance INTEGER,recovery INTEGER,shape TEXT,colors TEXT,motif TEXT,detail INTEGER,speed INTEGER NOT NULL DEFAULT 0);
CREATE TABLE opponent(id TEXT PRIMARY KEY,division TEXT,slot INTEGER,alias TEXT,nation TEXT,start_points INTEGER,rating INTEGER,style TEXT,hand TEXT,height_cm INTEGER,face_seed INTEGER,jaw INTEGER,eyes INTEGER,brows INTEGER,hair INTEGER,UNIQUE(division,slot));
CREATE TABLE chapter(id INTEGER PRIMARY KEY,title TEXT,tier TEXT,target TEXT,opponent TEXT,scene TEXT,win_line TEXT,loss_line TEXT,bonus INTEGER);
CREATE TABLE event(id TEXT PRIMARY KEY,tier TEXT,name TEXT,week INTEGER CHECK(week BETWEEN 1 AND 52),period INTEGER,offset INTEGER,scope TEXT,format TEXT,draw INTEGER,q_ms INTEGER,q_ws INTEGER,chapter INTEGER,level INTEGER,max_rank INTEGER,racket INTEGER,shoes INTEGER,kit INTEGER,accessory INTEGER,fitness INTEGER,entry INTEGER,travel INTEGER,prize INTEGER,points INTEGER,first_item TEXT REFERENCES item,repeat_item TEXT REFERENCES item,qty INTEGER,venue TEXT);
CREATE TABLE profile(
 id TEXT PRIMARY KEY,display_name TEXT NOT NULL,nation TEXT NOT NULL,zone TEXT NOT NULL CHECK(zone IN ('AS','EU','AF','PA','OC')),
 division TEXT NOT NULL CHECK(division IN ('MS','WS')),appearance TEXT NOT NULL DEFAULT '{}',
 week_no INTEGER NOT NULL DEFAULT 1 CHECK(week_no>=1),completed INTEGER NOT NULL DEFAULT 0 CHECK(completed BETWEEN 0 AND 24),
 xp INTEGER NOT NULL DEFAULT 0 CHECK(xp>=0),fitness INTEGER NOT NULL DEFAULT 100 CHECK(fitness BETWEEN 0 AND 100),
 world_rank INTEGER NOT NULL DEFAULT 500 CHECK(world_rank>0),best_rank INTEGER NOT NULL DEFAULT 500,streak INTEGER NOT NULL DEFAULT 0,
 seed INTEGER NOT NULL,revision INTEGER NOT NULL DEFAULT 0,screen TEXT NOT NULL DEFAULT 'Home',content_version INTEGER NOT NULL DEFAULT 1,
 form INTEGER NOT NULL DEFAULT 0 CHECK(form BETWEEN 0 AND 5),
 resilience INTEGER NOT NULL DEFAULT 0 CHECK(resilience BETWEEN 0 AND 100));
CREATE TABLE ledger(
 owner TEXT REFERENCES profile ON DELETE CASCADE,token TEXT NOT NULL,week_no INTEGER NOT NULL,amount INTEGER NOT NULL,reason TEXT NOT NULL,
 PRIMARY KEY(owner,token));
CREATE VIEW balance AS SELECT owner,sum(amount) AS dollars FROM ledger GROUP BY owner;
CREATE TRIGGER positive_balance AFTER INSERT ON ledger
WHEN (SELECT dollars FROM balance WHERE owner=NEW.owner)<0
BEGIN SELECT RAISE(ABORT,'Insufficient funds'); END;
CREATE TABLE inventory(
 owner TEXT REFERENCES profile ON DELETE CASCADE,item TEXT REFERENCES item,qty INTEGER NOT NULL CHECK(qty>=0),equipped TEXT,
 PRIMARY KEY(owner,item),UNIQUE(owner,equipped),
 CHECK(equipped IS NULL OR (qty>0 AND equipped IN ('Racket','Shoes','Kit','Accessory'))));
CREATE TRIGGER equip_insert BEFORE INSERT ON inventory WHEN NEW.equipped IS NOT NULL AND NEW.equipped<>(SELECT category FROM item WHERE id=NEW.item)
BEGIN SELECT RAISE(ABORT,'Wrong slot'); END;
CREATE TRIGGER equip_update BEFORE UPDATE ON inventory WHEN NEW.equipped IS NOT NULL AND NEW.equipped<>(SELECT category FROM item WHERE id=NEW.item)
BEGIN SELECT RAISE(ABORT,'Wrong slot'); END;
CREATE TRIGGER welcome AFTER INSERT ON profile BEGIN
 INSERT INTO ledger VALUES(NEW.id,'welcome',1,100,'Starting grant');
 INSERT INTO inventory SELECT NEW.id,id,1,category FROM item WHERE tier=0;
 INSERT INTO inventory VALUES(NEW.id,'D0',2,NULL);
END;
CREATE TABLE entry(
 owner TEXT REFERENCES profile ON DELETE CASCADE,week_no INTEGER,event TEXT NOT NULL REFERENCES event,
 state TEXT NOT NULL CHECK(state IN ('entered','drawn','playing','finished','paid','withdrawn')),
 draw_seed INTEGER NOT NULL,bracket_json TEXT NOT NULL DEFAULT '{}',result TEXT,
 PRIMARY KEY(owner,week_no));
CREATE TABLE checkpoint(
 owner TEXT,week_no INTEGER,match_id TEXT,seq INTEGER CHECK(seq>=0),engine_version INTEGER NOT NULL,
 state_json TEXT NOT NULL,created_ms INTEGER NOT NULL,
 PRIMARY KEY(owner,week_no,match_id,seq),FOREIGN KEY(owner,week_no) REFERENCES entry ON DELETE CASCADE);
CREATE TABLE result(
 owner TEXT REFERENCES profile ON DELETE CASCADE,athlete TEXT,week_no INTEGER,event TEXT REFERENCES event,
 place TEXT NOT NULL,world INTEGER NOT NULL CHECK(world>=0),race INTEGER NOT NULL CHECK(race>=0),
 PRIMARY KEY(owner,athlete,week_no));
CREATE INDEX expiry ON result(owner,week_no,athlete);
CREATE TABLE standing(
 owner TEXT REFERENCES profile ON DELETE CASCADE,athlete TEXT,rank INTEGER NOT NULL,points INTEGER NOT NULL,race INTEGER NOT NULL,
 form INTEGER NOT NULL DEFAULT 0,PRIMARY KEY(owner,athlete));
-- Who stands behind each place of a career's ranking, made up anew for it.
CREATE TABLE lineup(owner TEXT REFERENCES profile ON DELETE CASCADE,athlete TEXT,alias TEXT NOT NULL,nation TEXT NOT NULL,look INTEGER NOT NULL,height_cm INTEGER NOT NULL,PRIMARY KEY(owner,athlete));
CREATE TABLE journal(
 owner TEXT REFERENCES profile ON DELETE CASCADE,token TEXT,week_no INTEGER NOT NULL,kind TEXT NOT NULL,payload_json TEXT NOT NULL,
 PRIMARY KEY(owner,token));
CREATE VIEW loadout AS SELECT owner,sum(power) power,sum(accuracy) accuracy,sum(endurance) endurance,sum(speed) speed,
 max(CASE WHEN equipped='Racket' THEN tier END) racket,max(CASE WHEN equipped='Shoes' THEN tier END) shoes,
 max(CASE WHEN equipped='Kit' THEN tier END) kit,max(CASE WHEN equipped='Accessory' THEN tier END) accessory
 FROM inventory JOIN item ON item.id=inventory.item WHERE equipped IS NOT NULL GROUP BY owner;
CREATE VIEW calendar AS SELECT p.id AS owner,e.id AS event,e.name,e.tier,p.week_no,
 CASE WHEN p.completed<e.chapter THEN 'Story'
 WHEN 1+CAST(p.xp/200 AS INTEGER)<e.level THEN 'Level'
 WHEN e.max_rank>0 AND p.world_rank>e.max_rank THEN 'Ranking'
 WHEN l.racket<e.racket OR l.shoes<e.shoes OR l.kit<e.kit OR l.accessory<e.accessory THEN 'Equipment'
 WHEN p.fitness<e.fitness THEN 'Fitness'
 WHEN b.dollars<e.entry+e.travel THEN 'Funds'
 WHEN e.tier IN ('Finals','Games') THEN 'Check qualification'
 ELSE 'Eligible' END AS gate
 FROM profile p JOIN loadout l ON l.owner=p.id JOIN balance b ON b.owner=p.id JOIN event e
 ON (p.week_no-1)%52+1=e.week AND (CAST((p.week_no-1)/52 AS INTEGER)+1-e.offset)%e.period=0
 AND e.scope IN ('ALL',p.zone,p.division);
PRAGMA user_version=22;
COMMIT;
