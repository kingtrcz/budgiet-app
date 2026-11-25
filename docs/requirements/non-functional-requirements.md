# Budgiet – Nemfunkcionális követelményspecifikáció

Verzió: 1.0-draft

Dátum: 2026.11.25.

Állapot: tervezet; nem igazolt teljesítés.

## 1. Hatókör és jelölések

A hat pénzügyi modul és az öt támogató egység minőségi követelményei. Must, Should, Could a MoSCoW prioritásai. A feltételes Must csak a felhőszinkron megvalósulásakor alkalmazandó. A tesztek tervezettek.

## 2. Követelmények és tervezett ellenőrzések

### 2.1. Teljesítmény

| Azonosító | Követelmény | Prioritás |
|---|---|---|
| NFR-PER-001 | Gyors alkalmazásindítás | Must |
| NFR-PER-002 | Gyors képernyőváltás | Must |
| NFR-PER-003 | Tranzakciók gyors mentése | Must |
| NFR-PER-004 | Egyenlegek automatikus aktualizálása | Must |
| NFR-PER-005 | Irányítópult gyors betöltése | Must |
| NFR-PER-006 | Tranzakciólista hatékony megjelenítése | Must |
| NFR-PER-007 | Szűrési műveletek gyors végrehajtása | Must |
| NFR-PER-008 | Elemzések gyors kiszámítása | Must |
| NFR-PER-009 | Pénzügyi előrejelzések gyors előállítása | Must |
| NFR-PER-010 | Felület blokkolásának elkerülése | Must |
| NFR-PER-011 | Folyamatos görgetés és animációk | Should |
| NFR-PER-012 | Nagyobb adatmennyiség kezelése | Should |



| Tesztazonosító | Ellenőrzés és elvárt eredmény |
|---|---|
| TC-PER-001 | Hidegindítás: ≤3 s |
| TC-PER-002 | Képernyőváltás: ≤300 ms |
| TC-PER-003 | Mentés: ≤500 ms |
| TC-PER-004 | Egyenleg aktualizálása: ≤500 ms |
| TC-PER-005 | Irányítópult: ≤1 s |
| TC-PER-006 | Szűrés: ≤500 ms |
| TC-PER-007 | Statisztikák: ≤1 s |
| TC-PER-008 | Előrejelzés: ≤2 s |
| TC-PER-009 | 10000 tranzakció: nincs összeomlás vagy tartós blokkolás |
| TC-PER-010 | Görgetés: nincs tartós akadozás |



### 2.2. Erőforrás-hatékonyság

| Azonosító | Követelmény | Prioritás |
|---|---|---|
| NFR-RES-001 | Hatékony memóriahasználat | Must |
| NFR-RES-002 | Szükségtelen lekérdezések elkerülése | Must |
| NFR-RES-003 | Szükségtelen újraszámítások elkerülése | Must |
| NFR-RES-004 | Hatékony helyi adattárolás | Must |
| NFR-RES-005 | Hálózati kérések minimalizálása | Must |
| NFR-RES-006 | Felesleges háttérfolyamatok elkerülése | Must |
| NFR-RES-007 | Grafikai erőforrások optimalizálása | Should |
| NFR-RES-008 | Akkumulátorhasználat optimalizálása | Should |



| Tesztazonosító | Ellenőrzés és elvárt eredmény |
|---|---|
| TC-RES-001 | Ismételt navigáció: nincs tartós memórianövekedés |
| TC-RES-002 | Lekérdezések: nincs indokolatlan ismétlés |
| TC-RES-003 | Offline használat: nincs szükségtelen hálózati kérés |
| TC-RES-004 | Háttérfolyamatok: nincs indokolatlan folyamatos tevékenység |



### 2.3. Megbízhatóság

| Azonosító | Követelmény | Prioritás |
|---|---|---|
| NFR-REL-001 | Stabil működés | Must |
| NFR-REL-002 | Váratlan hibák kezelése | Must |
| NFR-REL-003 | Érthető hibaüzenetek | Must |
| NFR-REL-004 | Mentett adatok megőrzése bezárás után | Must |
| NFR-REL-005 | Mentett adatok megőrzése újraindítás után | Must |
| NFR-REL-006 | Megszakított adatbázis-műveletek biztonságos kezelése | Must |
| NFR-REL-007 | Hálózati hibák kezelése adatvesztés nélkül | Must |
| NFR-REL-008 | Sikertelen műveletek biztonságos ismétlése | Must |
| NFR-REL-009 | Ismételt műveletek duplikációjának megelőzése | Must |
| NFR-REL-010 | Hiányos vagy érvénytelen adatok kezelése | Must |
| NFR-REL-011 | Diagnosztikai naplózás | Should |
| NFR-REL-012 | Helyreállítás biztonsági mentésből | Should |



| Tesztazonosító | Ellenőrzés és elvárt eredmény |
|---|---|
| TC-REL-001 | 30 perces használat: nincs váratlan leállás |
| TC-REL-002 | Érvénytelen bevitel: kezelt hiba |
| TC-REL-003 | Bezárás mentés után: adatok megmaradnak |
| TC-REL-004 | Eszközújraindítás: adatok megmaradnak |
| TC-REL-005 | Kényszerített leállítás mentés közben: nincs részleges művelet |
| TC-REL-006 | Hálózat megszakítása: nincs adatvesztés |
| TC-REL-007 | Mentés ismétlése: nincs duplikáció |
| TC-REL-008 | Mentés gomb ismétlése: egy esemény |
| TC-REL-009 | Üres adatbázis: stabil működés |
| TC-REL-010 | Szimulált adatbázishiba: kezelt hiba |



### 2.4. Adatintegritás

| Azonosító | Követelmény | Prioritás |
|---|---|---|
| NFR-INT-001 | Egyedi rekordazonosítók | Must |
| NFR-INT-002 | Hivatkozási integritás | Must |
| NFR-INT-003 | Kötelező mezők validálása | Must |
| NFR-INT-004 | Pénzügyi összegek pontos tárolása | Must |
| NFR-INT-005 | Egységes kerekítés | Must |
| NFR-INT-006 | Összetett műveletek atomikussága | Must |
| NFR-INT-007 | Sikertelen műveletek visszagörgetése | Must |
| NFR-INT-008 | Duplikált események megelőzése | Must |
| NFR-INT-009 | Egyenlegek és tranzakciók konzisztenciája | Must |
| NFR-INT-010 | Számított mutatók konzisztenciája | Must |
| NFR-INT-011 | Felhasználói adatok elkülönítése | Must |
| NFR-INT-012 | Történeti adatok megőrzése | Must |
| NFR-INT-013 | Módosítások visszakövethetősége | Must |
| NFR-INT-014 | Eredeti devizás adatok megőrzése | Must |
| NFR-INT-015 | Migráció során adatok megőrzése | Must |
| NFR-INT-016 | Szinkronizációs konzisztencia | Must (feltételes: felhőszinkron) |
| NFR-INT-017 | Konfliktusokból eredő adatvesztés megelőzése | Must (feltételes: felhőszinkron) |
| NFR-INT-018 | Törölt adatok nem szándékos visszaállításának megelőzése | Must (feltételes: felhőszinkron) |



| Tesztazonosító | Ellenőrzés és elvárt eredmény |
|---|---|
| TC-INT-001 | Ismétlődő ID: elutasítás |
| TC-INT-002 | Érvénytelen idegen kulcs: elutasítás |
| TC-INT-003 | Hiányzó kötelező mező: elutasítás |
| TC-INT-004 | Összeadás: pontos eredmény |
| TC-INT-005 | Eltérő minor unit: helyes tárolás és megjelenítés |
| TC-INT-006 | Átváltás: egységes kerekítés |
| TC-INT-007 | Átvezetés: konzisztens egyenlegek |
| TC-INT-008 | Sikertelen átvezetés: teljes rollback |
| TC-INT-009 | Ismételt jóváhagyás: nincs dupla elszámolás |
| TC-INT-010 | Szerkesztés: mutatók aktualizálódnak |
| TC-INT-011 | Törlés és visszaállítás: konzisztencia |
| TC-INT-012 | Felhasználóváltás: nincs keveredés |
| TC-INT-013 | Archiválás: történet megmarad |
| TC-INT-014 | Módosítás: visszakövethető |
| TC-INT-015 | Árfolyamváltozás: eredeti adatok változatlanok |
| TC-INT-016 | Migráció: adatok és kapcsolatok megmaradnak |
| TC-INT-017 | Ismételt szinkron: nincs duplikáció (feltételes: felhőszinkron) |
| TC-INT-018 | Konfliktus: nincs észrevétlen adatvesztés (feltételes: felhőszinkron) |
| TC-INT-019 | Törölt rekord: nem aktiválódik újra (feltételes: felhőszinkron) |



### 2.5. Biztonság

| Azonosító | Követelmény | Prioritás |
|---|---|---|
| NFR-SEC-001 | Biztonságos hitelesítés | Must |
| NFR-SEC-002 | Hitelesítéshez kötött hozzáférés | Must |
| NFR-SEC-003 | Felhasználói adatok elkülönítése | Must |
| NFR-SEC-004 | Jogosulatlan hozzáférés megakadályozása | Must |
| NFR-SEC-005 | Olvasható jelszótárolás kizárása | Must |
| NFR-SEC-006 | Tokenek biztonságos tárolása | Must |
| NFR-SEC-007 | Biztonságos munkamenet | Must |
| NFR-SEC-008 | Kijelentkezés utáni hozzáférés tiltása | Must |
| NFR-SEC-009 | Bemenetvalidálás | Must |
| NFR-SEC-010 | SQL-injection elleni védelem | Must |
| NFR-SEC-011 | Titkosított hálózati kommunikáció | Must |
| NFR-SEC-012 | Érzékeny adatok naplózásának kizárása | Must |
| NFR-SEC-013 | Titkos kulcsok forráskódban tárolásának kizárása | Must |
| NFR-SEC-014 | Helyi adatbázis alkalmazásszintű titkosítása | Should |
| NFR-SEC-015 | Biometrikus feloldás | Could |
| NFR-SEC-016 | Automatikus zárolás inaktivitáskor | Should |
| NFR-SEC-017 | Függőségek biztonsági ellenőrzése | Must |
| NFR-SEC-018 | Távoli hozzáférési szabályok | Must (feltételes: felhőszinkron) |
| NFR-SEC-019 | Biztonságos jelszó-visszaállítás | Should |
| NFR-SEC-020 | Háttérbe helyezéskor érzékeny adatok védelme | Should |



| Tesztazonosító | Ellenőrzés és elvárt eredmény |
|---|---|
| TC-SEC-001 | Érvényes hitelesítés: engedélyezés |
| TC-SEC-002 | Érvénytelen hitelesítés: megtagadás |
| TC-SEC-003 | Védett képernyő hitelesítés nélkül: tiltás |
| TC-SEC-004 | Felhasználóváltás: korábbi adatok nem láthatók |
| TC-SEC-005 | Más felhasználó rekordja: tiltás |
| TC-SEC-006 | Kijelentkezés utáni visszanavigálás: tiltás |
| TC-SEC-007 | Helyi tárolás: nincs olvasható jelszó |
| TC-SEC-008 | Tokenek: biztonságos platformtárolás |
| TC-SEC-009 | SQL-bemenet: nincs jogosulatlan művelet |
| TC-SEC-010 | Érvénytelen bemenet: validációs hiba |
| TC-SEC-011 | Hálózat: titkosított kapcsolat |
| TC-SEC-012 | Naplók: nincs érzékeny adat |
| TC-SEC-013 | Git: nincs hitelesítési titok |
| TC-SEC-014 | Függőségek: nincs ismert kezeletlen kritikus sérülékenység |
| TC-SEC-015 | Jogosulatlan felhőhozzáférés: tiltás (feltételes: felhőszinkron) |



### 2.6. Adatvédelem

| Azonosító | Követelmény | Prioritás |
|---|---|---|
| NFR-PRI-001 | Adatminimalizálás | Must |
| NFR-PRI-002 | Célhoz kötött adatkezelés | Must |
| NFR-PRI-003 | Adatkezelési tájékoztató | Must |
| NFR-PRI-004 | Jogosulatlan adattovábbítás kizárása | Must |
| NFR-PRI-005 | Szükségtelen engedélyek mellőzése | Must |
| NFR-PRI-006 | Helyi tárolás átláthatósága | Must |
| NFR-PRI-007 | Érzékeny értesítési adatok védelme | Must |
| NFR-PRI-008 | Saját helyi adatok törlésének lehetősége | Must |
| NFR-PRI-009 | Adatexport | Should |
| NFR-PRI-010 | Szükségtelen követés mellőzése | Must |
| NFR-PRI-011 | Szintetikus vagy anonimizált tesztadatok | Must |
| NFR-PRI-012 | Felhőadatkezelés átláthatósága | Must (feltételes: felhőszinkron) |



| Tesztazonosító | Ellenőrzés és elvárt eredmény |
|---|---|
| TC-PRI-001 | Regisztráció: csak szükséges mezők |
| TC-PRI-002 | Tájékoztató: elérhető |
| TC-PRI-003 | Engedélyek: csak szükségesek |
| TC-PRI-004 | Értesítések: alapértelmezetten nincs érzékeny adat |
| TC-PRI-005 | Adattörlés: meghatározott adatok törlődnek |
| TC-PRI-006 | Más felhasználó adatai: változatlanok |
| TC-PRI-007 | Adatforgalom: nincs szükségtelen továbbítás |
| TC-PRI-008 | Tesztadatok: nincs valós személyes pénzügyi adat |
| TC-PRI-009 | Export: kizárólag saját adatok |



### 2.7. Használhatóság

| Azonosító | Követelmény | Prioritás |
|---|---|---|
| NFR-USA-001 | Intuitív felület | Must |
| NFR-USA-002 | Következetes navigáció | Must |
| NFR-USA-003 | Egységes vizuális megjelenés | Must |
| NFR-USA-004 | Következetes terminológia | Must |
| NFR-USA-005 | Gyakori műveletek gyors elérése | Must |
| NFR-USA-006 | Minimális adatbevitel | Must |
| NFR-USA-007 | Egyértelmű műveleti visszajelzés | Must |
| NFR-USA-008 | Betöltési állapotok | Must |
| NFR-USA-009 | Üres állapotok | Must |
| NFR-USA-010 | Érthető validáció és hibaüzenetek | Must |
| NFR-USA-011 | Visszafordíthatatlan műveletek megerősítése | Must |
| NFR-USA-012 | Véletlen adatvesztés megelőzése | Must |
| NFR-USA-013 | Egyértelmű pénzügyi vizualizáció | Must |
| NFR-USA-014 | Fokozatos megtanulhatóság | Must |
| NFR-USA-015 | Kontextusfüggő magyarázatok | Should |
| NFR-USA-016 | Egykezes használat | Should |
| NFR-USA-017 | Felesleges megszakítások kerülése | Should |
| NFR-USA-018 | Összetett információ fokozatos megjelenítése | Should |



| Tesztazonosító | Ellenőrzés és elvárt eredmény |
|---|---|
| TC-USA-001 | Gyorsrögzítés: ≤20 s |
| TC-USA-002 | Számla létrehozása: ≤60 s |
| TC-USA-003 | Keret létrehozása: ≤60 s |
| TC-USA-004 | Cél létrehozása: ≤60 s |
| TC-USA-005 | Jóváhagyás: ≤3 interakció |
| TC-USA-006 | Fő modul elérése: ≤3 navigációs interakció |
| TC-USA-007 | Mentés: egyértelmű visszajelzés |
| TC-USA-008 | Érvénytelen bevitel: javítható hiba |
| TC-USA-009 | Üres adatbázis: informatív állapot |
| TC-USA-010 | Betöltés: indokolt visszajelzés |
| TC-USA-011 | Betöltési hiba: érthető állapot |
| TC-USA-012 | Visszafordíthatatlan művelet: megerősítés |
| TC-USA-013 | Űrlap elhagyása: nincs észrevétlen adatvesztés |
| TC-USA-014 | Vizuális konzisztencia: egységes stílus |
| TC-USA-015 | Terminológia: következetes |
| TC-USA-016 | Felhasználói feladatok: ≥90% önálló teljesítés |



### 2.8. Hozzáférhetőség

| Azonosító | Követelmény | Prioritás |
|---|---|---|
| NFR-ACC-001 | Szövegkontraszt | Must |
| NFR-ACC-002 | Érintési felületek mérete | Must |
| NFR-ACC-003 | Rendszerszintű betűméret támogatása | Must |
| NFR-ACC-004 | Színtől független információ | Must |
| NFR-ACC-005 | Egyértelmű ikonok | Must |
| NFR-ACC-006 | Szemantikus címkék | Must |
| NFR-ACC-007 | Képernyőolvasó támogatása | Must |
| NFR-ACC-008 | Logikus fókuszsorrend | Must |
| NFR-ACC-009 | Nagyított szövegnél használható elrendezés | Must |
| NFR-ACC-010 | Diagramok szöveges értelmezhetősége | Must |
| NFR-ACC-011 | Csökkentett animáció | Should |
| NFR-ACC-012 | Összetett gesztusok alternatívája | Should |



| Tesztazonosító | Ellenőrzés és elvárt eredmény |
|---|---|
| TC-ACC-001 | Normál szöveg: ≥4,5:1 |
| TC-ACC-002 | Nagy szöveg: ≥3:1 |
| TC-ACC-003 | Android érintési cél: ≥48×48 dp |
| TC-ACC-004 | iOS érintési cél: ≥44×44 pt |
| TC-ACC-005 | 200% szövegnagyítás: nincs funkcionális veszteség |
| TC-ACC-006 | Színek nélkül: érthető jelentés |
| TC-ACC-007 | Szemantika: értelmezhető címkék |
| TC-ACC-008 | TalkBack: alapfolyamatok végrehajthatók |
| TC-ACC-009 | VoiceOver: alapfolyamatok végrehajthatók |
| TC-ACC-010 | Olvasási sorrend: logikus |
| TC-ACC-011 | Diagram: szöveges információ |
| TC-ACC-012 | Csökkentett animáció: nem szükséges animációk mérséklődnek |



### 2.9. Kompatibilitás

| Azonosító | Követelmény | Prioritás |
|---|---|---|
| NFR-COM-001 | Android támogatás | Must |
| NFR-COM-002 | iOS támogatás | Must |
| NFR-COM-003 | Közös keresztplatformos kód | Must |
| NFR-COM-004 | Eltérő képernyőméretek | Must |
| NFR-COM-005 | Eltérő képernyősűrűségek | Must |
| NFR-COM-006 | Rendszerszintű navigáció | Must |
| NFR-COM-007 | Virtuális billentyűzet kezelése | Must |
| NFR-COM-008 | Platformfüggő engedélyek | Must |
| NFR-COM-009 | Biztonságos kijelzőterületek | Must |
| NFR-COM-010 | Platformfüggő életciklus | Must |
| NFR-COM-011 | Táblagépes megjelenítés | Should |
| NFR-COM-012 | Fekvő tájolás optimalizálása | Could |



| Tesztazonosító | Ellenőrzés és elvárt eredmény |
|---|---|
| TC-COM-001 | Android build: sikeres |
| TC-COM-002 | Android telepítés és indítás: sikeres |
| TC-COM-003 | iOS build: sikeres |
| TC-COM-004 | iOS indítás: sikeres |
| TC-COM-005 | Minimális Android: alapfunkciók működnek |
| TC-COM-006 | Android 16: alapfunkciók működnek |
| TC-COM-007 | 320 dp: nincs túlcsordulás |
| TC-COM-008 | 430 dp: megfelelő elrendezés |
| TC-COM-009 | Billentyűzet: űrlap kezelhető |
| TC-COM-010 | Biztonságos terület: nincs kitakart elem |
| TC-COM-011 | Háttér és visszatérés: konzisztens állapot |
| TC-COM-012 | Visszanavigálás: megfelelő |
| TC-COM-013 | Képernyősűrűség: megfelelő megjelenés |
| TC-COM-014 | Táblagép: használható elrendezés |



### 2.10. Offline működés

| Azonosító | Követelmény | Prioritás |
|---|---|---|
| NFR-OFF-001 | Helyi adatbázis elsődleges adatforrás | Must |
| NFR-OFF-002 | Alapfunkciók hálózatfüggetlensége | Must |
| NFR-OFF-003 | Offline olvasás | Must |
| NFR-OFF-004 | Offline létrehozás | Must |
| NFR-OFF-005 | Offline módosítás | Must |
| NFR-OFF-006 | Offline törlés és archiválás | Must |
| NFR-OFF-007 | Offline számítások | Must |
| NFR-OFF-008 | Kapcsolat megszakadásának kezelése | Must |
| NFR-OFF-009 | Hálózatfüggő funkciók elérhetetlenségének jelzése | Must |
| NFR-OFF-010 | Korábban hitelesített felhasználó feltételes offline hozzáférése | Must |
| NFR-OFF-011 | Tárolt árfolyamok használata | Must |
| NFR-OFF-012 | Hiányzó vagy elavult árfolyam jelzése | Must |
| NFR-OFF-013 | Helyi módosítások tartós megőrzése | Must |
| NFR-OFF-014 | Felhő elérhetőségétől független helyi működés | Must |
| NFR-OFF-015 | Függő szinkronműveletek megőrzése | Must (feltételes: felhőszinkron) |
| NFR-OFF-016 | Szinkron folytatása kapcsolat helyreállásakor | Must (feltételes: felhőszinkron) |



| Tesztazonosító | Ellenőrzés és elvárt eredmény |
|---|---|
| TC-OFF-001 | Offline indítás érvényes munkamenettel: adatok elérhetők |
| TC-OFF-002 | Számla létrehozása: helyi mentés |
| TC-OFF-003 | Tranzakció létrehozása: helyi mentés |
| TC-OFF-004 | Módosítás: konzisztencia |
| TC-OFF-005 | Törlés: megfelelő állapot |
| TC-OFF-006 | Rendszeres esemény: sikeres elszámolás |
| TC-OFF-007 | Keret: helyes számítás |
| TC-OFF-008 | Cél: helyes eredmény |
| TC-OFF-009 | Statisztika: helyes eredmény |
| TC-OFF-010 | Előrejelzés: helyes eredmény |
| TC-OFF-011 | Szimuláció: tényleges adatok változatlanok |
| TC-OFF-012 | Tárolt árfolyam: helyes átváltás |
| TC-OFF-013 | Hiányzó vagy elavult árfolyam: jelzés |
| TC-OFF-014 | Megszakadás mentéskor: mentés nem sérül |
| TC-OFF-015 | Külső szolgáltatás kiesése: helyi működés |
| TC-OFF-016 | Újraindítás: adatok megmaradnak |
| TC-OFF-017 | Újracsatlakozás: függő módosítások szinkronizálhatók (feltételes: felhőszinkron) |
| TC-OFF-018 | Ismételt megszakadás: nincs adatvesztés vagy duplikáció (feltételes: felhőszinkron) |



### 2.11. Karbantarthatóság

| Azonosító | Követelmény | Prioritás |
|---|---|---|
| NFR-MAI-001 | Moduláris struktúra | Must |
| NFR-MAI-002 | Felelősségi körök elkülönítése | Must |
| NFR-MAI-003 | UI és üzleti logika elkülönítése | Must |
| NFR-MAI-004 | Adatkezelés elkülönítése | Must |
| NFR-MAI-005 | Szoros függőségek minimalizálása | Must |
| NFR-MAI-006 | Újrafelhasználható komponensek | Must |
| NFR-MAI-007 | Üzleti logika duplikációjának kerülése | Must |
| NFR-MAI-008 | Kódolási konvenciók | Must |
| NFR-MAI-009 | Statikus elemzés | Must |
| NFR-MAI-010 | Elnevezési szabályok | Must |
| NFR-MAI-011 | Összetett logika dokumentálása | Must |
| NFR-MAI-012 | Technológiai döntések dokumentálása | Must |
| NFR-MAI-013 | Verziókezelés | Must |
| NFR-MAI-014 | Függőségverziók követhetősége | Must |
| NFR-MAI-015 | Sémaverziókezelés | Must |
| NFR-MAI-016 | Fejlesztési környezet reprodukálhatósága | Must |
| NFR-MAI-017 | Automatizált kódminőség-ellenőrzés | Should |
| NFR-MAI-018 | CI | Could |



| Tesztazonosító | Ellenőrzés és elvárt eredmény |
|---|---|
| TC-MAI-001 | Projektstruktúra: moduláris |
| TC-MAI-002 | Rétegfüggőségek: szabályosak |
| TC-MAI-003 | Üzleti logika: nincs szükségtelen duplikáció |
| TC-MAI-004 | Flutter analyze: nincs probléma |
| TC-MAI-005 | Formázás: egységes |
| TC-MAI-006 | Dokumentáció: döntések követhetők |
| TC-MAI-007 | Git: fejlesztési egységek követhetők |
| TC-MAI-008 | Függőségek: verziók dokumentáltak |
| TC-MAI-009 | Tiszta klón: sikeres build |
| TC-MAI-010 | Sémaváltás: migráció rendelkezésre áll |



### 2.12. Bővíthetőség

| Azonosító | Követelmény | Prioritás |
|---|---|---|
| NFR-SCA-001 | Új modulok integrálhatósága | Must |
| NFR-SCA-002 | Modulok önálló továbbfejleszthetősége | Must |
| NFR-SCA-003 | Séma bővíthetősége | Must |
| NFR-SCA-004 | Növekvő adatmennyiség kezelése | Must |
| NFR-SCA-005 | Új pénznemek támogatása | Must |
| NFR-SCA-006 | Új elemzések integrálása | Must |
| NFR-SCA-007 | Új tanácsadási szabályok hozzáadása | Must |
| NFR-SCA-008 | Új UI-komponensek integrálása | Must |
| NFR-SCA-009 | Későbbi felhőszinkron integrálhatósága | Must |
| NFR-SCA-010 | Külső szolgáltatások cserélhetősége | Should |
| NFR-SCA-011 | Későbbi többnyelvűség | Should |
| NFR-SCA-012 | Új értesítési mechanizmusok | Should |



| Tesztazonosító | Ellenőrzés és elvárt eredmény |
|---|---|
| TC-SCA-001 | Új modul: nincs teljes átalakítás |
| TC-SCA-002 | Sémabővítés: adatok megmaradnak |
| TC-SCA-003 | 10000 tranzakció: stabil működés |
| TC-SCA-004 | Új pénznem: helyes tárolás és formázás |
| TC-SCA-005 | Új tanács: meglévő szabályok nem sérülnek |
| TC-SCA-006 | Új UI-komponens: komponensrendszer újrafelhasználható |
| TC-SCA-007 | Felhőintegráció: architektúra nem zárja ki |
| TC-SCA-008 | Szolgáltatás helyettesítése: üzleti logika működik |



### 2.13. Tesztelhetőség

| Azonosító | Követelmény | Prioritás |
|---|---|---|
| NFR-TES-001 | Üzleti logika önálló tesztelése | Must |
| NFR-TES-002 | Adatkezelés önálló tesztelése | Must |
| NFR-TES-003 | UI-komponensek tesztelése | Must |
| NFR-TES-004 | Modulintegráció tesztelése | Must |
| NFR-TES-005 | Kritikus számítások automatizált tesztelése | Must |
| NFR-TES-006 | Adatbázisműveletek automatizált tesztelése | Must |
| NFR-TES-007 | Reprodukálható tesztadatok | Must |
| NFR-TES-008 | Elkülönített tesztadatbázis | Must |
| NFR-TES-009 | Külső függőségek helyettesítése | Must |
| NFR-TES-010 | Időfüggő műveletek determinisztikus tesztelése | Must |
| NFR-TES-011 | Hálózati hibák szimulálása | Must |
| NFR-TES-012 | Követelmény és teszt összerendelése | Must |
| NFR-TES-013 | Teszteredmények dokumentálása | Must |
| NFR-TES-014 | Regressziós tesztelés | Must |
| NFR-TES-015 | Kódlefedettség mérhetősége | Should |
| NFR-TES-016 | Automatizált végponttól végpontig tesztelés | Should |



| Tesztazonosító | Ellenőrzés és elvárt eredmény |
|---|---|
| TC-TES-001 | Üzleti logika UI nélkül: tesztelhető |
| TC-TES-002 | Tesztadatbázis: felhasználói adatok változatlanok |
| TC-TES-003 | Widget teszt: működés ellenőrizhető |
| TC-TES-004 | Integráció: együttműködés ellenőrizhető |
| TC-TES-005 | Kritikus számítások: helyes eredmények |
| TC-TES-006 | Függőség helyettesítése: reprodukálható teszt |
| TC-TES-007 | Rögzített dátum: determinisztikus eredmény |
| TC-TES-008 | Hálózati hiba: ellenőrizhető kezelés |
| TC-TES-009 | Tesztadatok: azonos kiindulás |
| TC-TES-010 | Regresszió: korábbi működés nem sérül |
| TC-TES-011 | Követelmény és teszt: visszakövethető |
| TC-TES-012 | Lefedettség: mérhető |



## 3. Mérési és tervezési feltételek

### 3.1. Teljesítmény

Elsődleges környezet: Budgiet_Test_Pixel7_API36. Profile vagy release build, amennyiben a környezet támogatja; ellenkező esetben fizikai eszköz szükséges, vagy a mérés korlátozását dokumentálni kell. Legalább 10 ismétlés, medián célérték, minimum és maximum rögzítése. Az emulátoros eredmények nem általánosíthatók.

| Adattípus | Kis | Közepes | Nagy |
|---|---:|---:|---:|
| Számla | 3 | 8 | 20 |
| Tranzakció | 100 | 2000 | 10000 |
| Kategória | 15 | 40 | 100 |
| Rendszeres sorozat | 5 | 20 | 50 |
| Keret | 3 | 10 | 30 |
| Cél | 2 | 5 | 15 |

Elsődleges adatmennyiség: közepes. A memória- és akkumulátorhatárértékek nyitottak.

### 3.2. Adatintegritás és biztonság

Pénzösszegek egész számként, pénznemenkénti minor unit szerint; árfolyam és kerekítés szabályai később pontosítandók. Összetett műveletek ACID tranzakciókban, idegen kulcsok érvényesítésével. Felhasználónként külön helyi adatbázis; váltáskor kapcsolat lezárása és állapot törlése. Ez önmagában nem titkosítás. Fenyegetések: jogosulatlan hozzáférés, elveszett eszköz, tokenkiszivárgás, SQL-injection, hálózati lehallgatás, naplózás, sérülékeny függőségek, hibás felhőszabályok. Védelem: hitelesítés, platformtároló, paraméterezett lekérdezés, TLS, naplózási korlátozás és hozzáférési szabályok.

Saját helyi adatok törlése Must; teljes fióktörlés alkalmazáson belüli kezdeményezése Should a jelenlegi prototípusban. Publikálás előtt jogi és áruházi követelmények ellenőrzendők. Felhőadatok törlése kötelező, ha ilyen tárolás megvalósul. GDPR-megfelelőség nincs igazolva.

### 3.3. Használhatóság és hozzáférhetőség

Gyorsrögzítés meglévő számlával és kategóriával. A feladatidők előzetes célok; fejlesztői ellenőrzés és tényleges felhasználói teszt elkülönítendő. Résztvevők és módszertan nyitott. Betöltési, üres, sikeres és hibaállapotok kezelése; offline állapot ettől független. Kontraszt és érintési célok a WCAG és platformajánlások alapján javasoltak; hivatalos hivatkozások ellenőrzendők.

### 3.4. Platformok és offline működés

Jelenlegi konfiguráció: Android min API 24, target/compile API 36; iOS deployment target 15.0. Android baseline igazolt, a kész alkalmazás nem. iOS build és futtatás macOS/Xcode hiányában nem igazolt. Tesztszélességek: 320, 360, 393, 430 logikai egység; opcionálisan 600 felett. Helyi adatforrás online is elsődleges. Első regisztráció és online hitelesítés hálózatfüggő; offline hozzáférés csak érvényes helyi munkamenettel. Pontos érvényességi szabályok nyitottak. Automatikus árfolyamfrissítés és felhőszinkron opcionális, kézi árfolyam offline használható.

### 3.5. Belső minőség és tesztelés

Separation of Concerns, SRP, DRY, KISS, YAGNI, low coupling, high cohesion, indokolt dependency inversion. Közös pénzügyi és időszakkezelési logika. Unit, adatbázis-, widget-, integrációs, manuális és teljesítménytesztek. Flutter analyze: nincs jelzett probléma; minden implementált automatizált teszt sikeres; pubspec.yaml és pubspec.lock verziókezelt. Nincs kötelező százalékos kódlefedettség. A felhő integrálhatósága architekturális ellenőrzés, nem működő szinkron igazolása.

## 4. Felülvizsgálat és korlátozások

Az átfedő követelmények közös ellenőrzéssel teljesíthetők. Minden alkalmazandó Must követelményhez később ellenőrzési módszert kell rendelni. A teljes megfeleltetési mátrix még nem készült el. Az iOS és opcionális funkciók tesztjei feltételesek; az elmaradt teszteket dokumentálni kell. A célértékek előzetesek, nem mérési eredmények.

## 5. Összesítés

| Kategória | Követelmény | Tervezett ellenőrzés |
|---|---:|---:|
| Teljesítmény | 12 | 10 |
| Erőforrás-hatékonyság | 8 | 4 |
| Megbízhatóság | 12 | 10 |
| Adatintegritás | 18 | 19 |
| Biztonság | 20 | 15 |
| Adatvédelem | 12 | 9 |
| Használhatóság | 18 | 16 |
| Hozzáférhetőség | 12 | 12 |
| Kompatibilitás | 12 | 14 |
| Offline működés | 16 | 18 |
| Karbantarthatóság | 18 | 10 |
| Bővíthetőség | 12 | 8 |
| Tesztelhetőség | 16 | 12 |
| **Összesen** | **186** | **157** |



Kapcsolódó dokumentum: [Funkcionális követelmények](functional-requirements.md).
