.pragma library
// Decks and Leitner logic for the Flashcards app.
var EN_NL = "house=huis;water=water;bread=brood;cheese=kaas;milk=melk;apple=appel;book=boek;table=tafel;chair=stoel;door=deur;window=raam;car=auto;bicycle=fiets;train=trein;boat=boot;tree=boom;flower=bloem;sun=zon;moon=maan;star=ster;rain=regen;snow=sneeuw;wind=wind;cloud=wolk;sea=zee;river=rivier;mountain=berg;forest=bos;street=straat;city=stad;village=dorp;school=school;teacher=leraar;friend=vriend;family=familie;mother=moeder;father=vader;brother=broer;sister=zus;child=kind;man=man;woman=vrouw;boy=jongen;girl=meisje;dog=hond;cat=kat;horse=paard;cow=koe;pig=varken;bird=vogel;fish=vis;mouse=muis;egg=ei;butter=boter;meat=vlees;soup=soep;coffee=koffie;tea=thee;beer=bier;wine=wijn;sugar=suiker;salt=zout;potato=aardappel;tomato=tomaat;onion=ui;carrot=wortel;cake=taart;breakfast=ontbijt;dinner=avondeten;day=dag;night=nacht;morning=ochtend;evening=avond;week=week;month=maand;year=jaar;today=vandaag;tomorrow=morgen;yesterday=gisteren;time=tijd;hour=uur;minute=minuut;money=geld;work=werk;hand=hand;head=hoofd;eye=oog;ear=oor;nose=neus;mouth=mond;heart=hart;foot=voet;arm=arm;leg=been;hair=haar;face=gezicht;to go=gaan;to come=komen;to eat=eten;to drink=drinken;to sleep=slapen;to read=lezen;to write=schrijven;to speak=spreken;to walk=lopen;to run=rennen;to see=zien;to hear=horen;to buy=kopen;to give=geven;to take=nemen;to know=weten;to help=helpen;to want=willen;to live=wonen;to open=openen;to close=sluiten;to ask=vragen;to think=denken;to play=spelen;to swim=zwemmen;to sit=zitten;to stand=staan;to laugh=lachen;big=groot;small=klein;good=goed;bad=slecht;new=nieuw;old=oud;hot=heet;cold=koud;happy=blij;sad=verdrietig;fast=snel;slow=langzaam;beautiful=mooi;difficult=moeilijk;easy=makkelijk;red=rood;blue=blauw;green=groen;yellow=geel;black=zwart;white=wit;please=alstublieft;hello=hallo;goodbye=tot ziens;yes=ja;no=nee"

var CAPS = "France=Paris;Germany=Berlin;Italy=Rome;Spain=Madrid;Portugal=Lisbon;Netherlands=Amsterdam;Belgium=Brussels;Switzerland=Bern;Austria=Vienna;Poland=Warsaw;Czechia=Prague;Hungary=Budapest;Greece=Athens;Sweden=Stockholm;Norway=Oslo;Denmark=Copenhagen;Finland=Helsinki;Iceland=Reykjavik;Ireland=Dublin;United Kingdom=London;Russia=Moscow;Ukraine=Kyiv;Romania=Bucharest;Bulgaria=Sofia;Serbia=Belgrade;Croatia=Zagreb;Turkey=Ankara;Egypt=Cairo;Morocco=Rabat;Algeria=Algiers;Tunisia=Tunis;Nigeria=Abuja;Ghana=Accra;Kenya=Nairobi;Ethiopia=Addis Ababa;Uganda=Kampala;South Africa=Pretoria;Senegal=Dakar;Angola=Luanda;Zimbabwe=Harare;Zambia=Lusaka;Mozambique=Maputo;Madagascar=Antananarivo;Sudan=Khartoum;Somalia=Mogadishu;Cameroon=Yaoundé;Canada=Ottawa;United States=Washington, D.C.;Mexico=Mexico City;Cuba=Havana;Jamaica=Kingston;Guatemala=Guatemala City;Panama=Panama City;Costa Rica=San José;Colombia=Bogotá;Venezuela=Caracas;Peru=Lima;Ecuador=Quito;Chile=Santiago;Argentina=Buenos Aires;Uruguay=Montevideo;Paraguay=Asunción;Brazil=Brasília;China=Beijing;Japan=Tokyo;South Korea=Seoul;North Korea=Pyongyang;Mongolia=Ulaanbaatar;India=New Delhi;Pakistan=Islamabad;Bangladesh=Dhaka;Nepal=Kathmandu;Afghanistan=Kabul;Iran=Tehran;Iraq=Baghdad;Saudi Arabia=Riyadh;Israel=Jerusalem;Jordan=Amman;Lebanon=Beirut;Syria=Damascus;Thailand=Bangkok;Vietnam=Hanoi;Laos=Vientiane;Cambodia=Phnom Penh;Myanmar=Naypyidaw;Malaysia=Kuala Lumpur;Indonesia=Jakarta;Philippines=Manila;Australia=Canberra;New Zealand=Wellington;Kazakhstan=Astana;Georgia=Tbilisi;Armenia=Yerevan;Slovakia=Bratislava;Slovenia=Ljubljana;Estonia=Tallinn;Latvia=Riga;Lithuania=Vilnius;Albania=Tirana;Malta=Valletta;Cyprus=Nicosia"

function build(prefix, s) {
    var out = [], parts = s.split(";")
    for (var i = 0; i < parts.length; i++) {
        var k = parts[i].indexOf("=")
        out.push({ k: prefix + i, f: parts[i].slice(0, k), b: parts[i].slice(k + 1) })
    }
    return out
}
var ENNL = build("e", EN_NL), CAPITALS = build("c", CAPS)
if (CAPITALS.length > 100) CAPITALS = CAPITALS.slice(0, 100)

var INTERVALS = [0, 1, 2, 4, 8, 16]        // days until a card in box 1..5 is due again (index = box)
function entry(prog, key) { return prog[key] || [0, 0] }   // [box 0=new, due day]

// pick a study queue: due cards (oldest first, capped) plus a few new cards
function queue(cards, prog, day, maxNew, maxDue) {
    var due = [], fresh = []
    for (var i = 0; i < cards.length; i++) {
        var e = prog[cards[i].k]
        if (!e || e[0] === 0) fresh.push(cards[i])
        else if (e[1] <= day) due.push(cards[i])
    }
    due.sort(function (a, b) { return prog[a.k][1] - prog[b.k][1] || prog[a.k][0] - prog[b.k][0] })
    return due.slice(0, maxDue).concat(fresh.slice(0, maxNew))
}

function counts(cards, prog, day) {
    var c = { fresh: 0, due: 0, boxes: [0, 0, 0, 0, 0] }
    for (var i = 0; i < cards.length; i++) {
        var e = prog[cards[i].k]
        if (!e || e[0] === 0) { c.fresh++; continue }
        c.boxes[e[0] - 1]++
        if (e[1] <= day) c.due++
    }
    return c
}

// Leitner: right = up one box, wrong = back to box 1 (due again today)
function grade(e, ok, day) {
    var box = e[0] || 0
    box = ok ? Math.min(5, box + 1) : 1
    return [box, ok ? day + INTERVALS[box] : day]
}

function dayNumber(d) { return Math.floor(Date.UTC(d.getFullYear(), d.getMonth(), d.getDate()) / 86400000) }
