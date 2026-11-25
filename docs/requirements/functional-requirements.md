# Budgiet – Funkcionális követelményspecifikáció

Verzió: 1.0-draft
Dátum: 2026.11.25.
Állapot: tervezet; implementáció és elfogadási tesztelés még nem történt.

## Cél és hatókör

Személyes pénzügyi nyilvántartás és döntéstámogatás Android és iOS platformon. Flutter/Dart, helyi SQLite/Drift, offline-first működés, felhasználónkénti adatelkülönítés. A hat pénzügyi modul alapfunkciói, hitelesítés, onboarding és alkalmazáson belüli értesítések az elsődleges cél. A Cloud Firestore és többeszközös szinkronizáció másodlagos; nem kötelező a szakdolgozati témakiírásban a felhasználó megerősítése szerint. AI, banki integráció, valódi utalás, OCR, befektetési és közös családi funkciók nem részei az első változatnak.

## Jelölések

FR: funkcionális követelmény; BR: üzleti szabály; TC: tervezett elfogadási teszt. Must/Should/Could a teljes termékvízió eredeti prioritása, nem automatikus szakdolgozati vállalás. Az egyedi implementációs hatókör még pontosítandó. A korábbi specifikációk tömörített rekonstrukciója, az M04 táblázatai a felhasználó által visszaadott szövegből származnak.

## Függőségek
S01/S05 → M01 → M02 → M03/M04/M05 → M06. S02–S04 keresztmetszeti funkciók.
## M01 – Számlák
### Funkcionális követelmények
| Azonosító | Követelmény | Prioritás |
|---|---|---|
| FR-M01-001 | Számla létrehozása | Must |
| FR-M01-002 | Több számla kezelése | Must |
| FR-M01-003 | Számlatípus | Must |
| FR-M01-004 | Elnevezés | Must |
| FR-M01-005 | Pénznem | Must |
| FR-M01-006 | Kezdőegyenleg | Must |
| FR-M01-007 | Számlák megjelenítése | Must |
| FR-M01-008 | Szerkesztés | Must |
| FR-M01-009 | Automatikus egyenleg | Must |
| FR-M01-010 | Számlatörténet | Must |
| FR-M01-011 | Naplózott egyenlegkorrekció | Must |
| FR-M01-012 | Nulla egyenlegű számla archiválása | Must |
| FR-M01-013 | Archivált számlák megtekintése | Must |
| FR-M01-014 | Újraaktiválás | Should |
| FR-M01-015 | Hitelkeret | Must |
| FR-M01-016 | Tartozás | Must |
| FR-M01-017 | Elérhető hitelkeret | Must |
| FR-M01-018 | Több pénznem összesítése | Must |
| FR-M01-019 | Kézi árfolyam | Must |
| FR-M01-020 | Automatikus árfolyam | Should |
| FR-M01-021 | Vizuális testreszabás | Could |
| FR-M01-022 | Sorrend módosítása | Could |
### Üzleti szabályok
| Azonosító | Szabály |
|---|---|
| BR-M01-001 | Több számla megengedett |
| BR-M01-002 | Számlánként egy pénznem |
| BR-M01-003 | Egyedi azonosító |
| BR-M01-004 | Egyenleg a nyitóérték és teljesített események alapján |
| BR-M01-005 | Korrekció visszakövethető |
| BR-M01-006 | Archiválás csak nulla egyenleggel |
| BR-M01-007 | Történet megmarad |
| BR-M01-008 | Archivált számlára nincs új tranzakció |
| BR-M01-009 | Eltérő pénznemek közvetlenül nem összegezhetők |
| BR-M01-010 | Árfolyamos összesítés |
| BR-M01-011 | Hitelkeret nem saját eszköz |
| BR-M01-012 | Felhasználói adatelkülönítés |
### Tervezett elfogadási tesztek
| Azonosító | Ellenőrzés és elvárt eredmény |
|---|---|
| TC-M01-001 | Érvényes számla menthető |
| TC-M01-002 | Hiányzó kötelező adat elutasítva |
| TC-M01-003 | Több számla kezelhető |
| TC-M01-004 | Nyitóegyenleg helyes |
| TC-M01-005 | Bevétel növeli egyenleget |
| TC-M01-006 | Kiadás csökkenti egyenleget |
| TC-M01-007 | Átvezetés helyes |
| TC-M01-008 | Korrekció naplózott |
| TC-M01-009 | Nem nulla egyenleg archiválása elutasítva |
| TC-M01-010 | Nulla egyenleg archiválható |
| TC-M01-011 | Történet elérhető |
| TC-M01-012 | Archivált számlára új tranzakció elutasítva |
| TC-M01-013 | Hitelvásárlás növeli tartozást |
| TC-M01-014 | Törlesztés csökkenti tartozást |
| TC-M01-015 | Elérhető hitelkeret helyes |
| TC-M01-016 | Devizaösszesítés helyes |
| TC-M01-017 | Más felhasználó adatai nem elérhetők |
## M02 – Tranzakciók
### Funkcionális követelmények
| Azonosító | Követelmény | Prioritás |
|---|---|---|
| FR-M02-001 | Bevétel | Must |
| FR-M02-002 | Kiadás | Must |
| FR-M02-003 | Átvezetés | Must |
| FR-M02-004 | Gyorsrögzítés | Must |
| FR-M02-005 | Részletes rögzítés | Must |
| FR-M02-006 | Számlaválasztás | Must |
| FR-M02-007 | Összeg | Must |
| FR-M02-008 | Dátum | Must |
| FR-M02-009 | Név és megjegyzés | Must |
| FR-M02-010 | Devizás tranzakció | Must |
| FR-M02-011 | Előre definiált kategóriák | Must |
| FR-M02-012 | Kétszintű kategóriák | Must |
| FR-M02-013 | Egyéni kategória | Must |
| FR-M02-014 | Kategória szerkesztése | Must |
| FR-M02-015 | Összeg több kategóriára bontása | Should |
| FR-M02-016 | Kategória archiválása | Should |
| FR-M02-017 | Tranzakciólista | Must |
| FR-M02-018 | Részletek | Must |
| FR-M02-019 | Szerkesztés | Must |
| FR-M02-020 | Módosítás naplózása | Must |
| FR-M02-021 | Visszavonható törlés | Must |
| FR-M02-022 | Visszaállítás | Must |
| FR-M02-023 | Időszakszűrés | Must |
| FR-M02-024 | Számlaszűrés | Must |
| FR-M02-025 | Kategóriaszűrés | Must |
| FR-M02-026 | Keresés | Should |
| FR-M02-027 | Rendezés | Should |
| FR-M02-028 | Teljes visszatérítés | Must |
| FR-M02-029 | Részleges visszatérítés | Must |
| FR-M02-030 | Eredeti tranzakció kapcsolata | Must |
| FR-M02-031 | Negatív egyenleg figyelmeztetés | Must |
| FR-M02-032 | Tervezett tranzakció | Must |
| FR-M02-033 | Teljesítettként jelölés | Must |
| FR-M02-034 | Eredeti és terhelt devizaösszeg | Must |
### Üzleti szabályok
| Azonosító | Szabály |
|---|---|
| BR-M02-001 | Egyedi azonosító |
| BR-M02-002 | Pozitív összeg, előjel típus alapján |
| BR-M02-003 | Bevétel és kiadás egy számlához tartozik |
| BR-M02-004 | Átvezetés két különböző számla között |
| BR-M02-005 | Átvezetés nem bevétel vagy kiadás |
| BR-M02-006 | Atomi átvezetés |
| BR-M02-007 | Csak teljesített nem törölt esemény hat egyenlegre |
| BR-M02-008 | Szerkesztés után helyes egyenleg |
| BR-M02-009 | Naplózott módosítás |
| BR-M02-010 | Logikai törlés |
| BR-M02-011 | Törölt rekord kizárva |
| BR-M02-012 | Visszatérítés eredetihez kapcsolódik |
| BR-M02-013 | Visszatérítés összege nem haladja meg eredetit összehasonlítható pénznemben |
| BR-M02-014 | Negatív egyenleg figyelmeztet, nem tilt |
| BR-M02-015 | Legfeljebb két kategóriaszint |
| BR-M02-016 | Részösszegek összege egyezik teljes összeggel |
| BR-M02-017 | Eredeti és terhelt összeg megőrzése |
| BR-M02-018 | Csak saját számlák |
| BR-M02-019 | Archivált számlára nincs új tranzakció |
| BR-M02-020 | Egész minor unit tárolás |
### Tervezett elfogadási tesztek
| Azonosító | Ellenőrzés és elvárt eredmény |
|---|---|
| TC-M02-001 | Bevétel helyes |
| TC-M02-002 | Kiadás helyes |
| TC-M02-003 | Nulla vagy negatív összeg elutasítva |
| TC-M02-004 | Azonos devizás átvezetés helyes |
| TC-M02-005 | Azonos számla elutasítva |
| TC-M02-006 | Hiba esetén rollback |
| TC-M02-007 | Szerkesztés aktualizálja egyenleget |
| TC-M02-008 | Módosítás naplózott |
| TC-M02-009 | Törlés korrigálja egyenleget |
| TC-M02-010 | Visszaállítás helyes |
| TC-M02-011 | Tervezett esemény nem hat egyenlegre |
| TC-M02-012 | Teljesítés hat egyenlegre |
| TC-M02-013 | Negatív egyenleg figyelmeztetés |
| TC-M02-014 | Teljes visszatérítés helyes |
| TC-M02-015 | Részleges visszatérítés helyes |
| TC-M02-016 | Túlzott visszatérítés elutasítva |
| TC-M02-017 | Érvényes felosztás menthető |
| TC-M02-018 | Hibás felosztás elutasítva |
| TC-M02-019 | Harmadik kategóriaszint elutasítva |
| TC-M02-020 | Devizaösszegek megmaradnak |
| TC-M02-021 | Későbbi árfolyam nem írja át tranzakciót |
| TC-M02-022 | Adatelkülönítés |
## M03 – Rendszeres események
### Funkcionális követelmények
| Azonosító | Követelmény | Prioritás |
|---|---|---|
| FR-M03-001 | Rendszeres bevétel | Must |
| FR-M03-002 | Rendszeres kiadás | Must |
| FR-M03-003 | Név | Must |
| FR-M03-004 | Számla | Must |
| FR-M03-005 | Kategória | Must |
| FR-M03-006 | Gyakoriság | Must |
| FR-M03-007 | Első esedékesség | Must |
| FR-M03-008 | Záródátum | Should |
| FR-M03-009 | Határozatlan idő | Must |
| FR-M03-010 | Fix összeg | Must |
| FR-M03-011 | Becsült összeg | Must |
| FR-M03-012 | Szabály szerkesztése | Must |
| FR-M03-013 | Szüneteltetés | Should |
| FR-M03-014 | Lezárás | Must |
| FR-M03-015 | Előfordulások meghatározása | Must |
| FR-M03-016 | Következő esedékesség | Must |
| FR-M03-017 | Esedékes események | Must |
| FR-M03-018 | Lejárt események | Must |
| FR-M03-019 | Gyors jóváhagyás | Must |
| FR-M03-020 | Tényleges összeg módosítása | Must |
| FR-M03-021 | Tényleges dátum | Must |
| FR-M03-022 | Részleges teljesítés | Must |
| FR-M03-023 | Fennmaradó összeg | Must |
| FR-M03-024 | Egy előfordulás szerkesztése | Must |
| FR-M03-025 | Kihagyás | Must |
| FR-M03-026 | Jövőbeli sorozat módosítása | Must |
| FR-M03-027 | Történet | Must |
| FR-M03-028 | Alkalmazáson belüli értesítés | Must |
| FR-M03-029 | Rendszerszintű értesítés | Should |
| FR-M03-030 | Előzetes emlékeztető | Should |
| FR-M03-031 | Előrejelzés bemenete | Must |
| FR-M03-032 | Költségkeret előrejelzés bemenete | Must |
### Üzleti szabályok
| Azonosító | Szabály |
|---|---|
| BR-M03-001 | Egyedi szabályazonosító |
| BR-M03-002 | Előfordulás szabályhoz kapcsolódik |
| BR-M03-003 | Nincs duplikáció |
| BR-M03-004 | Esedékesség nem módosít egyenleget |
| BR-M03-005 | Felhasználói megerősítés szükséges |
| BR-M03-006 | Lejárt esemény függőben marad |
| BR-M03-007 | Becsült összeg eltérhet |
| BR-M03-008 | Fix összeg korrigálható |
| BR-M03-009 | Több részfizetés lehetséges |
| BR-M03-010 | Csak tényleges teljesítés hat egyenlegre |
| BR-M03-011 | Fennmaradó összeg nem negatív |
| BR-M03-012 | Egyedi módosítás nem írja át sorozatot |
| BR-M03-013 | Jövőbeli módosítás nem írja át teljesített múltat |
| BR-M03-014 | Lezárás megőrzi történetet |
| BR-M03-015 | Kihagyás nem hat egyenlegre |
| BR-M03-016 | Teljesített összeg nem szerepel újra előrejelzésben |
| BR-M03-017 | Offline működés |
| BR-M03-018 | Megerősítés és tranzakció atomi |
### Tervezett elfogadási tesztek
| Azonosító | Ellenőrzés és elvárt eredmény |
|---|---|
| TC-M03-001 | Bevételi szabály létrejön |
| TC-M03-002 | Kiadási szabály létrejön |
| TC-M03-003 | Havi ismétlés helyes |
| TC-M03-004 | Éves ismétlés helyes |
| TC-M03-005 | Hónap 31. napja kezelhető |
| TC-M03-006 | Szökőév kezelhető |
| TC-M03-007 | Nincs duplikáció |
| TC-M03-008 | Esedékesség nem hat egyenlegre |
| TC-M03-009 | Lejárt esemény függő |
| TC-M03-010 | Jóváhagyás tranzakciót hoz létre |
| TC-M03-011 | Becsült összeg korrigálható |
| TC-M03-012 | Részfizetés helyes |
| TC-M03-013 | Több részfizetés helyes |
| TC-M03-014 | Maradék teljesítése lezár |
| TC-M03-015 | Egyedi módosítás helyes |
| TC-M03-016 | Jövőbeli módosítás megőrzi múltat |
| TC-M03-017 | Kihagyás nem hat egyenlegre |
| TC-M03-018 | Lezárás után nincs új előfordulás |
| TC-M03-019 | Esedékességi értesítés |
| TC-M03-020 | Nincs kettős előrejelzés |
| TC-M03-021 | Offline működés |
| TC-M03-022 | Atomi rollback |
## M04 – Költségkeretek
### Funkcionális követelmények
| Azonosító | Követelmény | Prioritás |
|---|---|---|
| FR-M04-001 | Összesített költségkeret létrehozása | Must |
| FR-M04-002 | Kategóriaalapú költségkeret létrehozása | Must |
| FR-M04-003 | Költségkeret elnevezése | Must |
| FR-M04-004 | Keretösszeg meghatározása | Must |
| FR-M04-005 | Költségkeret pénznemének kiválasztása | Must |
| FR-M04-006 | Költségkeret időszakának meghatározása | Must |
| FR-M04-007 | Kezdődátum meghatározása | Must |
| FR-M04-008 | Főkategóriához tartozó keret létrehozása | Must |
| FR-M04-009 | Alkategóriához tartozó keret létrehozása | Must |
| FR-M04-010 | Több, egyidejűleg aktív költségkeret kezelése | Must |
| FR-M04-011 | Költségkeret szerkesztése | Must |
| FR-M04-012 | Költségkeret lezárása | Must |
| FR-M04-013 | Költségkeret szüneteltetése | Could |
| FR-M04-014 | Felhasznált keret automatikus kiszámítása | Must |
| FR-M04-015 | Fennmaradó keret megjelenítése | Must |
| FR-M04-016 | Kihasználtsági százalék kiszámítása | Must |
| FR-M04-017 | Költségkeret túllépésének megjelenítése | Must |
| FR-M04-018 | Kerethez tartozó tranzakciók megtekintése | Must |
| FR-M04-019 | Tranzakciómódosítások automatikus figyelembevétele | Must |
| FR-M04-020 | Visszatérítések figyelembevétele | Must |
| FR-M04-021 | Eltérő pénznemű kiadások átszámítása | Must |
| FR-M04-022 | Átfedő költségkeretek kezelése | Must |
| FR-M04-023 | Következő költségkeret-időszak automatikus meghatározása | Must |
| FR-M04-024 | Korábbi időszakok adatainak megőrzése | Must |
| FR-M04-025 | Korábbi időszakok megtekintése | Must |
| FR-M04-026 | Pozitív fennmaradó keret továbbvitele | Should |
| FR-M04-027 | Keretátvitel engedélyezése vagy tiltása | Should |
| FR-M04-028 | Időszakok összehasonlítása | Should |
| FR-M04-029 | Várható kiadások figyelembevétele | Must |
| FR-M04-030 | Előrejelzett keretkihasználtság kiszámítása | Must |
| FR-M04-031 | Várható kerettúllépés jelzése | Must |
| FR-M04-032 | Figyelmeztetési küszöbérték meghatározása | Must |
| FR-M04-033 | Küszöbérték elérésének jelzése | Must |
| FR-M04-034 | Rendszerszintű költségkeret-értesítés | Should |
### Üzleti szabályok
| Azonosító | Szabály |
|---|---|
| BR-M04-001 | Minden költségkeret egyedi azonosítóval rendelkezik. |
| BR-M04-002 | A költségkeret alapösszege pozitív érték. |
| BR-M04-003 | Egy költségkeret pontosan egy pénznemhez tartozik. |
| BR-M04-004 | A költségkeret meghatározott időszakra vonatkozik. |
| BR-M04-005 | Egy felhasználó több aktív költségkerettel rendelkezhet. |
| BR-M04-006 | Az aktuális keretfelhasználást kizárólag teljesített, nem törölt kiadások és az alkalmazandó visszatérítések határozzák meg. |
| BR-M04-007 | Saját számlák közötti átvezetés nem minősül keretfelhasználásnak. |
| BR-M04-008 | Egyenlegkorrekció önmagában nem minősül fogyasztási kiadásnak. |
| BR-M04-009 | Főkategória keretébe a hozzá tartozó alkategóriák kiadásai is beleszámítanak. |
| BR-M04-010 | Egy tranzakció több különböző költségkeretet is érinthet. |
| BR-M04-011 | Egy tranzakció vagy részösszeg ugyanazon költségkereten belül nem számolható el kétszer. |
| BR-M04-012 | Több kategóriára bontott tranzakció esetén a releváns részösszeg számít bele a kategóriakeretbe. |
| BR-M04-013 | A költségkeret túllépése nem akadályozza meg a tranzakció rögzítését. |
| BR-M04-014 | Eltérő pénznemű kiadás esetén pénznemátváltás szükséges. |
| BR-M04-015 | Keretátvitel esetén kizárólag pozitív fennmaradó összeg vihető tovább. |
| BR-M04-016 | Új időszak létrejötte nem eredményezheti a korábbi időszak adatainak elvesztését. |
| BR-M04-017 | A tervezett kiadások nem növelik a tényleges keretfelhasználást. |
| BR-M04-018 | Az előrejelzésben a még nem teljesített várható kiadások szerepelnek. |
| BR-M04-019 | Egy már teljesített kiadás nem számolható el ismét várható kiadásként. |
| BR-M04-020 | A költségkeretek alapvető működése internetkapcsolat nélkül is biztosított. |
### Tervezett elfogadási tesztek
| Azonosító | Ellenőrzés és elvárt eredmény |
|---|---|
| TC-M04-001 | Összesített keret létrehozása — Sikeres mentés |
| TC-M04-002 | Kategóriaalapú keret létrehozása — Sikeres mentés |
| TC-M04-003 | Nulla vagy negatív alapkeret — Mentés elutasítása |
| TC-M04-004 | Releváns kiadás rögzítése — Keretfelhasználás növekszik |
| TC-M04-005 | Nem releváns kategóriájú kiadás — Kategóriakeret változatlan |
| TC-M04-006 | Bevétel rögzítése — Keretfelhasználás változatlan |
| TC-M04-007 | Számlák közötti átvezetés — Keretfelhasználás változatlan |
| TC-M04-008 | Egyenlegkorrekció — Keretfelhasználás változatlan |
| TC-M04-009 | Tranzakció szerkesztése — Keretfelhasználás aktualizálódik |
| TC-M04-010 | Tranzakció törlése — Kapcsolódó keretfelhasználás megszűnik |
| TC-M04-011 | Visszatérítés rögzítése — Nettó keretfelhasználás helyes |
| TC-M04-012 | Alkategóriához tartozó kiadás — Főkategória kerete is aktualizálódik |
| TC-M04-013 | Átfedő költségkeretek — Minden érintett keret helyesen változik |
| TC-M04-014 | Több kategóriára bontott tranzakció — Releváns részösszegek elszámolása helyes |
| TC-M04-015 | Devizás kiadás — Átszámított keretfelhasználás helyes |
| TC-M04-016 | Kerettúllépés — Figyelmeztetés, tranzakció menthető |
| TC-M04-017 | Új költségkeret-időszak — Új időszak megfelelően létrejön |
| TC-M04-018 | Pozitív keretmaradvány átvitele — Következő keret növekszik |
| TC-M04-019 | Negatív keretmaradvány — Nincs továbbvitel |
| TC-M04-020 | Korábbi időszak megtekintése — Történeti adatok elérhetők |
| TC-M04-021 | Tervezett kiadás rögzítése — Csak az előrejelzés változik |
| TC-M04-022 | Tervezett kiadás teljesítése — Nincs kétszeres elszámolás |
| TC-M04-023 | Várható kerettúllépés — Előrejelzési figyelmeztetés |
| TC-M04-024 | Figyelmeztetési küszöb elérése — Megfelelő jelzés jelenik meg |
| TC-M04-025 | Offline keretfelhasználás — Számítás helyesen működik |
## M05 – Megtakarítási célok
### Funkcionális követelmények
| Azonosító | Követelmény | Prioritás |
|---|---|---|
| FR-M05-001 | Cél létrehozása | Must |
| FR-M05-002 | Név | Must |
| FR-M05-003 | Célösszeg | Must |
| FR-M05-004 | Pénznem | Must |
| FR-M05-005 | Határidő | Must |
| FR-M05-006 | Határidő nélküli cél | Should |
| FR-M05-007 | Több cél | Must |
| FR-M05-008 | Szerkesztés | Must |
| FR-M05-009 | Lezárás | Must |
| FR-M05-010 | Történet | Must |
| FR-M05-011 | Vizuális testreszabás | Could |
| FR-M05-012 | Forrásszámla | Must |
| FR-M05-013 | Kézi hozzárendelés | Must |
| FR-M05-014 | Több forrásszámla | Must |
| FR-M05-015 | Részleges visszavonás | Must |
| FR-M05-016 | Teljes visszavonás | Must |
| FR-M05-017 | Hozzárendelési történet | Must |
| FR-M05-018 | Szabad egyenleg | Must |
| FR-M05-019 | Túlfoglalás tiltása | Must |
| FR-M05-020 | Devizás hozzárendelés | Must |
| FR-M05-021 | Megtakarított összeg | Must |
| FR-M05-022 | Hátralévő összeg | Must |
| FR-M05-023 | Előrehaladás százalék | Must |
| FR-M05-024 | Hátralévő idő | Must |
| FR-M05-025 | Szükséges havi megtakarítás | Must |
| FR-M05-026 | Cél elérése | Must |
| FR-M05-027 | Lejárt cél | Must |
| FR-M05-028 | Történeti grafikon | Should |
| FR-M05-029 | Megvalósíthatóság bemenete | Must |
| FR-M05-030 | Mérföldkő értesítés | Should |
### Üzleti szabályok
| Azonosító | Szabály |
|---|---|
| BR-M05-001 | Egyedi azonosító |
| BR-M05-002 | Pozitív célösszeg |
| BR-M05-003 | Célonként egy pénznem |
| BR-M05-004 | Több cél |
| BR-M05-005 | Több forrásszámla |
| BR-M05-006 | Egy pénz egy cél |
| BR-M05-007 | Hozzárendelés nem módosít egyenleget |
| BR-M05-008 | Nem bevétel, kiadás vagy átvezetés |
| BR-M05-009 | Hozzárendelés legfeljebb szabad egyenleg |
| BR-M05-010 | Részleges és teljes visszavonás |
| BR-M05-011 | Visszavonás felszabadít |
| BR-M05-012 | Naplózás |
| BR-M05-013 | Hitelkeret nem forrás |
| BR-M05-014 | Devizaátváltás |
| BR-M05-015 | Lezárás megőrzi történetet |
| BR-M05-016 | Cél elérése nem mozgat pénzt |
| BR-M05-017 | Lejárat nem töröl |
| BR-M05-018 | Offline működés |
| BR-M05-019 | Atomi ellenőrzés és hozzárendelés |
| BR-M05-020 | Csak saját számlák |
### Tervezett elfogadási tesztek
| Azonosító | Ellenőrzés és elvárt eredmény |
|---|---|
| TC-M05-001 | Cél létrejön |
| TC-M05-002 | Hibás célösszeg elutasítva |
| TC-M05-003 | Több cél kezelhető |
| TC-M05-004 | Hozzárendelés sikeres |
| TC-M05-005 | Egyenleg változatlan |
| TC-M05-006 | Szabad egyenleg csökken |
| TC-M05-007 | Túlfoglalás elutasítva |
| TC-M05-008 | Nincs kettős foglalás |
| TC-M05-009 | Részleges visszavonás helyes |
| TC-M05-010 | Teljes visszavonás helyes |
| TC-M05-011 | Történet elérhető |
| TC-M05-012 | Több forrás kezelhető |
| TC-M05-013 | Devizaátváltás helyes |
| TC-M05-014 | Hitelkeret elutasítva |
| TC-M05-015 | Előrehaladás helyes |
| TC-M05-016 | Havi szükséglet helyes |
| TC-M05-017 | Cél elérése jelzett |
| TC-M05-018 | Lejárat jelzett |
| TC-M05-019 | Lezárás megőrzi történetet |
| TC-M05-020 | Offline működés |
| TC-M05-021 | Rollback |
| TC-M05-022 | Adatelkülönítés |
## M06 – Elemzések
### Funkcionális követelmények
| Azonosító | Követelmény | Prioritás |
|---|---|---|
| FR-M06-001 | Összesített nettó pénzügyi egyenleg | Must |
| FR-M06-002 | Szabad pénzeszközök | Must |
| FR-M06-003 | Elkülönített megtakarítások | Must |
| FR-M06-004 | Időszaki bevételek | Must |
| FR-M06-005 | Időszaki kiadások | Must |
| FR-M06-006 | Nettó pénzforgalom | Must |
| FR-M06-007 | Közelgő események | Must |
| FR-M06-008 | Keretállapot | Must |
| FR-M06-009 | Célállapot | Must |
| FR-M06-010 | Figyelmeztetések | Must |
| FR-M06-011 | Irányítópult testreszabása | Could |
| FR-M06-012 | Bevételi elemzés | Must |
| FR-M06-013 | Kiadási elemzés | Must |
| FR-M06-014 | Kategóriaelemzés | Must |
| FR-M06-015 | Számlaelemzés | Must |
| FR-M06-016 | Trendek | Must |
| FR-M06-017 | Egyéni időszak | Must |
| FR-M06-018 | Időszakok összehasonlítása | Should |
| FR-M06-019 | Grafikonok | Must |
| FR-M06-020 | Megtakarítási ráta | Should |
| FR-M06-021 | Alapul szolgáló tranzakciók | Should |
| FR-M06-022 | Számlaegyenleg előrejelzése | Must |
| FR-M06-023 | Összesített előrejelzés | Must |
| FR-M06-024 | Tervezett bevételek | Must |
| FR-M06-025 | Tervezett kiadások | Must |
| FR-M06-026 | Rendszeres események | Must |
| FR-M06-027 | Részleges teljesítés maradéka | Must |
| FR-M06-028 | Negatív egyenleg felismerése | Must |
| FR-M06-029 | Előrejelzési grafikon | Must |
| FR-M06-030 | Cél megvalósíthatósága | Must |
| FR-M06-031 | Időtáv választása | Should |
| FR-M06-032 | Automatikus figyelmeztetés | Must |
| FR-M06-033 | Várható kerettúllépés | Must |
| FR-M06-034 | Fedezethiány | Must |
| FR-M06-035 | Cél elmaradása | Must |
| FR-M06-036 | Indoklás | Must |
| FR-M06-037 | Súlyosság | Should |
| FR-M06-038 | Trendalapú tanács | Should |
| FR-M06-039 | Hipotetikus bevétel | Must |
| FR-M06-040 | Hipotetikus kiadás | Must |
| FR-M06-041 | Rendszeres kiadás változása | Should |
| FR-M06-042 | Szimulált egyenleghatás | Must |
| FR-M06-043 | Eredeti és szimulált összehasonlítása | Must |
| FR-M06-044 | Szimuláció tényleges adatok módosítása nélkül | Must |
| FR-M06-045 | Forgatókönyvek mentése | Could |
### Üzleti szabályok
| Azonosító | Szabály |
|---|---|
| BR-M06-001 | Csak teljesített nem törölt események a tényleges statisztikában |
| BR-M06-002 | Átvezetés nem bevétel vagy kiadás |
| BR-M06-003 | Visszatérítés eredetihez kapcsolódik |
| BR-M06-004 | Hozzárendelés nem kiadás |
| BR-M06-005 | Hitelkeret nem saját pénz |
| BR-M06-006 | Tartozás csökkenti nettó egyenleget |
| BR-M06-007 | Közös elszámolási pénznem |
| BR-M06-008 | Kategóriafelosztás figyelembevétele |
| BR-M06-009 | Nincs kettős elszámolás |
| BR-M06-010 | Tényleges és várható elkülönül |
| BR-M06-011 | Aktuális egyenleg a kiindulópont |
| BR-M06-012 | Csak nem teljesített várható események hozzáadása |
| BR-M06-013 | Részleges teljesítésnél csak maradék |
| BR-M06-014 | Becslés jelölése |
| BR-M06-015 | Tanács visszavezethető adatokra |
| BR-M06-016 | Determinisztikus szabályok |
| BR-M06-017 | Szimuláció nem módosít tényleges adatot |
| BR-M06-018 | Módosítás után aktualizálás |
| BR-M06-019 | Hiányzó adatoknál nincs megalapozatlan eredmény |
| BR-M06-020 | Offline számítás |
### Tervezett elfogadási tesztek
| Azonosító | Ellenőrzés és elvárt eredmény |
|---|---|
| TC-M06-001 | Számlaösszesítés helyes |
| TC-M06-002 | Tartozás csökkenti nettó egyenleget |
| TC-M06-003 | Nincs kettős megtakarítás-elszámolás |
| TC-M06-004 | Bevétel helyes |
| TC-M06-005 | Nettó kiadás helyes |
| TC-M06-006 | Átvezetés kizárva |
| TC-M06-007 | Visszatérítés korrigál |
| TC-M06-008 | Kategóriaösszesítés helyes |
| TC-M06-009 | Időszakszűrés helyes |
| TC-M06-010 | Devizaösszesítés helyes |
| TC-M06-011 | Nulla bevételnél nincs nullával osztás |
| TC-M06-012 | Módosítás után aktualizálás |
| TC-M06-013 | Tervezett bevétel növeli előrejelzést |
| TC-M06-014 | Tervezett kiadás csökkenti előrejelzést |
| TC-M06-015 | Rendszeres esemény megfelelő időpontban |
| TC-M06-016 | Csak maradék előrejelzése |
| TC-M06-017 | Teljesítés után nincs duplikáció |
| TC-M06-018 | Negatív egyenleg jelzése |
| TC-M06-019 | Kerettúllépés jelzése |
| TC-M06-020 | Cél finanszírozhatatlanságának jelzése |
| TC-M06-021 | Azonos bemenet azonos eredmény |
| TC-M06-022 | Megszűnt feltétel aktualizálása |
| TC-M06-023 | Hipotetikus kiadás helyes |
| TC-M06-024 | Hipotetikus bevétel helyes |
| TC-M06-025 | Tényleges adatok változatlanok |
| TC-M06-026 | Üres állapot hibamentes |
| TC-M06-027 | Offline előrejelzés |
| TC-M06-028 | Adatelkülönítés |
## S01 – Felhasználói fiók
### Funkcionális követelmények
| Azonosító | Követelmény | Prioritás |
|---|---|---|
| FR-S01-001 | Regisztráció | Must |
| FR-S01-002 | Bejelentkezés | Must |
| FR-S01-003 | Kijelentkezés | Must |
| FR-S01-004 | Jelszó visszaállítása | Should |
| FR-S01-005 | Munkamenet megőrzése | Must |
| FR-S01-006 | Adatelkülönítés | Must |
| FR-S01-007 | Profil megtekintése | Must |
| FR-S01-008 | Profil szerkesztése | Should |
| FR-S01-009 | Fióktörlés kezdeményezése | Should |
| FR-S01-010 | Biometrikus feloldás | Could |
### Üzleti szabályok
| Azonosító | Szabály |
|---|---|
| BR-S01-001 | Egyedi felhasználóazonosító |
| BR-S01-002 | Csak saját adatok |
| BR-S01-003 | Jelszó nem tárolható olvashatóan |
| BR-S01-004 | Kijelentkezés után nincs pénzügyi hozzáférés |
| BR-S01-005 | Korábban hitelesített felhasználó offline hozzáférése |
| BR-S01-006 | Törlés megerősítése |
| BR-S01-007 | Felhasználóváltáskor nincs adatkeveredés |
### Tervezett elfogadási tesztek
| Azonosító | Ellenőrzés és elvárt eredmény |
|---|---|
| TC-S01-001 | Regisztráció sikeres |
| TC-S01-002 | Belépés sikeres |
| TC-S01-003 | Hibás adatok elutasítva |
| TC-S01-004 | Kijelentkezés lezár hozzáférést |
| TC-S01-005 | Munkamenet helyreáll |
| TC-S01-006 | Felhasználóváltás elkülönül |
| TC-S01-007 | Más adatai nem elérhetők |
| TC-S01-008 | Offline hozzáférés engedélyezett |
## S02 – Beállítási asszisztens
### Funkcionális követelmények
| Azonosító | Követelmény | Prioritás |
|---|---|---|
| FR-S02-001 | Első használatkor asszisztens | Must |
| FR-S02-002 | Cél bemutatása | Must |
| FR-S02-003 | Alapértelmezett pénznem | Must |
| FR-S02-004 | Első számla | Must |
| FR-S02-005 | Kezdőegyenleg | Must |
| FR-S02-006 | Rendszeres események | Should |
| FR-S02-007 | Kezdeti keret | Should |
| FR-S02-008 | Kezdeti cél | Should |
| FR-S02-009 | Opcionális lépések kihagyása | Must |
| FR-S02-010 | Visszalépés | Must |
| FR-S02-011 | Folyamatállapot megőrzése | Should |
| FR-S02-012 | Befejezés nyilvántartása | Must |
### Üzleti szabályok
| Azonosító | Szabály |
|---|---|
| BR-S02-001 | Felhasználónkénti állapot |
| BR-S02-002 | Opcionális lépés kihagyható |
| BR-S02-003 | Közös validáció |
| BR-S02-004 | Adatok később módosíthatók |
| BR-S02-005 | Nincs párhuzamos nyilvántartás |
| BR-S02-006 | Befejezés után nem indul automatikusan |
### Tervezett elfogadási tesztek
| Azonosító | Ellenőrzés és elvárt eredmény |
|---|---|
| TC-S02-001 | Első belépéskor megjelenik |
| TC-S02-002 | Pénznem menthető |
| TC-S02-003 | Számla M01-ben megjelenik |
| TC-S02-004 | Hibás adat elutasítva |
| TC-S02-005 | Opcionális lépés kihagyható |
| TC-S02-006 | Visszalépés működik |
| TC-S02-007 | Befejezés után irányítópult |
| TC-S02-008 | Újraindításkor nem ismétlődik |
## S03 – Beállítások
### Funkcionális követelmények
| Azonosító | Követelmény | Prioritás |
|---|---|---|
| FR-S03-001 | Elszámolási pénznem módosítása | Must |
| FR-S03-002 | Kategóriakezelés | Must |
| FR-S03-003 | Egyéni kategória | Must |
| FR-S03-004 | Kategória szerkesztése | Must |
| FR-S03-005 | Kategória archiválása | Must |
| FR-S03-006 | Értesítési preferenciák | Must |
| FR-S03-007 | Alapértelmezett küszöbök | Should |
| FR-S03-008 | Alapértelmezett előrejelzési időtáv | Should |
| FR-S03-009 | Verzióinformáció | Must |
| FR-S03-010 | Adatvédelmi információ | Must |
### Üzleti szabályok
| Azonosító | Szabály |
|---|---|
| BR-S03-001 | Felhasználónkénti beállítások |
| BR-S03-002 | Számlapénznem nem változik |
| BR-S03-003 | Történeti összegek nem változnak |
| BR-S03-004 | Archivált kategória története megmarad |
| BR-S03-005 | Értesítési preferenciák érvényesülnek |
| BR-S03-006 | Nincs adatvesztés |
### Tervezett elfogadási tesztek
| Azonosító | Ellenőrzés és elvárt eredmény |
|---|---|
| TC-S03-001 | Pénznem módosítása aktualizál összesítést |
| TC-S03-002 | Eredeti összegek változatlanok |
| TC-S03-003 | Egyéni kategória választható |
| TC-S03-004 | Archivált kategória nem választható új eseményhez |
| TC-S03-005 | Történet megmarad |
| TC-S03-006 | Beállítás újraindítás után megmarad |
| TC-S03-007 | Kikapcsolt értesítés nem jelenik meg |
## S04 – Értesítések
### Funkcionális követelmények
| Azonosító | Követelmény | Prioritás |
|---|---|---|
| FR-S04-001 | Alkalmazáson belüli értesítés | Must |
| FR-S04-002 | Értesítési központ | Must |
| FR-S04-003 | Olvasatlan jelzés | Must |
| FR-S04-004 | Olvasottként jelölés | Must |
| FR-S04-005 | Rendszeres emlékeztető | Must |
| FR-S04-006 | Lejárt esemény jelzése | Must |
| FR-S04-007 | Keretfigyelmeztetés | Must |
| FR-S04-008 | Fedezethiány jelzése | Must |
| FR-S04-009 | Célfigyelmeztetés | Should |
| FR-S04-010 | Kapcsolódó funkció megnyitása | Must |
| FR-S04-011 | Helyi rendszerszintű értesítés | Should |
| FR-S04-012 | Engedélyek kezelése | Must |
| FR-S04-013 | Duplikáció kiszűrése | Must |
| FR-S04-014 | Távoli push | Could |
### Üzleti szabályok
| Azonosító | Szabály |
|---|---|
| BR-S04-001 | Egyedi azonosító |
| BR-S04-002 | Felhasználóhoz tartozik |
| BR-S04-003 | Nem módosít egyenleget |
| BR-S04-004 | Megnyitás nem teljesít eseményt |
| BR-S04-005 | Teljesítés megerősítést igényel |
| BR-S04-006 | Felesleges ismétlődés tiltása |
| BR-S04-007 | Engedélyek tiszteletben tartása |
| BR-S04-008 | Tiltás nem akadályoz alapfunkciót |
| BR-S04-009 | Zárolt képernyőn alapértelmezetten nincs érzékeny összeg |
### Tervezett elfogadási tesztek
| Azonosító | Ellenőrzés és elvárt eredmény |
|---|---|
| TC-S04-001 | Esedékesség emlékeztetőt hoz létre |
| TC-S04-002 | Küszöb figyelmeztet |
| TC-S04-003 | Fedezethiány jelzett |
| TC-S04-004 | Kapcsolódó funkció elérhető |
| TC-S04-005 | Olvasási állapot frissül |
| TC-S04-006 | Nincs duplikáció |
| TC-S04-007 | Engedély megtagadása mellett alapfunkció működik |
| TC-S04-008 | Megnyitás nem változtat egyenleget |
| TC-S04-009 | Felhasználóváltás elkülönül |
## S05 – Offline és szinkronizáció
### Funkcionális követelmények
| Azonosító | Követelmény | Prioritás |
|---|---|---|
| FR-S05-001 | Helyi tárolás | Must |
| FR-S05-002 | Offline lekérdezés | Must |
| FR-S05-003 | Offline létrehozás | Must |
| FR-S05-004 | Offline módosítás | Must |
| FR-S05-005 | Offline törlés vagy archiválás | Must |
| FR-S05-006 | Offline számítás | Must |
| FR-S05-007 | Adatmegőrzés újraindítás után | Must |
| FR-S05-008 | Kapcsolathiány kezelése | Must |
| FR-S05-009 | Tárolt árfolyam offline használata | Must |
| FR-S05-010 | Hiányzó vagy elavult árfolyam jelzése | Must |
| FR-S05-011 | Módosítások szinkronnyilvántartása | Should |
| FR-S05-012 | Távoli tárolás | Should |
| FR-S05-013 | Helyi módosítás továbbítása | Should |
| FR-S05-014 | Távoli módosítás átvétele | Should |
| FR-S05-015 | Több eszköz azonos fiókkal | Should |
| FR-S05-016 | Újrapróbálás | Should |
| FR-S05-017 | Szinkronállapot | Should |
| FR-S05-018 | Konfliktuskezelés | Should |
| FR-S05-019 | Törlések szinkronja | Should |
| FR-S05-020 | Távoli helyreállítás | Should |
### Üzleti szabályok
| Azonosító | Szabály |
|---|---|
| BR-S05-001 | Helyi adatbázis elsődleges adatforrás |
| BR-S05-002 | Offline műveletek |
| BR-S05-003 | Globálisan egyedi azonosítók |
| BR-S05-004 | Sikertelen szinkron nem veszít adatot |
| BR-S05-005 | Ismétlés nem duplikál |
| BR-S05-006 | Távoli adatelkülönítés |
| BR-S05-007 | Rekordkonzisztencia |
| BR-S05-008 | Nincs többszörös tranzakció |
| BR-S05-009 | Nincs észrevétlen adatvesztés konfliktusnál |
| BR-S05-010 | Törölt rekord nem támad fel |
### Tervezett elfogadási tesztek
| Azonosító | Ellenőrzés és elvárt eredmény |
|---|---|
| TC-S05-001 | Offline létrehozás sikeres |
| TC-S05-002 | Offline módosítás sikeres |
| TC-S05-003 | Offline törlés szabályos |
| TC-S05-004 | Offline számítás helyes |
| TC-S05-005 | Újraindítás után adat megmarad |
| TC-S05-006 | Kapcsolat nélkül alapfunkció működik |
| TC-S05-007 | Tárolt árfolyam használható |
| TC-S05-008 | Hiányzó árfolyam jelzett |
| TC-S05-009 | Kapcsolat helyreállásakor szinkronizálható |
| TC-S05-010 | Hiba esetén helyi adat megmarad |
| TC-S05-011 | Ismétlés nem duplikál |
| TC-S05-012 | Két eszköz adatai konvergálnak |
| TC-S05-013 | Konfliktusszabály érvényesül |
| TC-S05-014 | Törölt rekord nem tér vissza |
| TC-S05-015 | Távoli adatelkülönítés |
| TC-S05-016 | Összetett művelet konzisztens |
## Üzleti modellek és nyitott kérdések
Számlatípusok: bankszámla, készpénz, digitális pénztárca, megtakarítási számla, hitelkártya, egyéb. Hitelkeret nem saját pénz; elérhető hitelkeret és túllépés pontos képlete tisztázandó.
Rendszeres események: javasolt napi, heti, kétheti, havi, negyedéves, féléves, éves gyakoriság. Hónapvégi ismétlés az eredeti napot megtartva a rövidebb hónap utolsó napjára esik. Fennmaradó összeg = max(0, várható összeg − teljesítések). Túlfizetés és lejárt esemény előrejelzési dátuma nyitott.
Költségkeret: heti, kétheti, havi, éves. Felhasználás = teljesített releváns kiadás − alkalmazandó visszatérítés. Teljes keret = alapkeret + átvitel; maradék = teljes keret − felhasználás; kihasználtság = felhasználás / teljes keret × 100. Pozitív átvitel opcionális. Előrejelzés = tényleges + még várható kiadás. Időszakhatárok, késői korrekciók és árfolyamok pontosítandók.
Megtakarítás: szabad egyenleg = egyenleg − aktív hozzárendelések. Új foglalás nem haladhatja meg a szabad egyenleget. Kiadás miatti fedezethiánynál figyelmeztetés javasolt, automatikus törlés nélkül. Célmaradék = max(0, célösszeg − megtakarított összeg). Havi szükséglet = célmaradék / hátralévő hónapok. Lezárás, devizaértékelés, túlteljesítés és kerekítés pontosítandó.
Elemzés: nettó pénzforgalom = bevétel − nettó kiadás; megtakarítási ráta pozitív bevételnél = nettó pénzforgalom / bevétel × 100. Előrejelzés = aktuális egyenleg + várható bevételek − várható kiadások; számlaszinten átvezetések is. Szimuláció elkülönített hipotetikus bemenetekkel. Szabályok: keretküszöb, várható kerettúllépés, negatív egyenleg, cél elmaradása, lejárt esemény, megtakarítási fedezethiány, negatív pénzforgalom, növekvő kiadási trend.
## Felülvizsgálat
Nyitott: M02 kategóriaarchiválás Should, S03 Must; egységesítendő. Közös árfolyamkezelés, visszatérítések időszaka, hitelesítési munkamenet, értesítési csatornák és szinkronkonfliktusok részletes szabályai később rögzítendők. A szinkronizáció nem kötelező; a helyi működés kötelező. Az eredeti témakiírás közvetlenül nem ellenőrzött.
## Implementációs állapot
263 funkcionális követelmény, 184 tervezett teszt. A dokumentum nem igazolja azok megvalósítását vagy sikeres végrehajtását. A hat fő modul alapfunkciói elsődlegesek; az egyedi FR-szintű szakdolgozati hatókör még nincs teljesen lezárva.
