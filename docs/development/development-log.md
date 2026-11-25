# Budgiet – Fejlesztési napló

## A dokumentum célja

A dokumentum a Budgiet mobilalkalmazás fejlesztési folyamatának
nyomon követésére szolgál. Tartalmazza a fejlesztési lépéseket,
a műszaki döntéseket, az elvégzett ellenőrzéseket, valamint
a fejlesztés során felmerülő problémákat és azok megoldásait.

---

## 2026.11.25. – Projekt inicializálása

### Cél

A mobilalkalmazás fejlesztéséhez szükséges projektstruktúra,
verziókezelés és dokumentációs környezet kialakítása.

### Elvégzett feladatok

- A korábbi fejlesztési iterációtól elkülönített projekt
  munkakönyvtárának létrehozása.
- A tervezési és dokumentációs könyvtárstruktúra kialakítása.
- A Git telepítésének és felhasználói konfigurációjának
  ellenőrzése.
- A helyi Git repository inicializálása.
- A README.md projektismertető létrehozása.
- A gyökérszintű .gitignore fájl létrehozása.

### Fejlesztői környezet

| Tulajdonság | Érték |
|---|---|
| Operációs rendszer | Windows |
| Kódszerkesztő | Visual Studio Code |
| Parancssori környezet | PowerShell |
| Verziókezelő rendszer | Git |
| Git verziója | 2.50.0.windows.1 |
| Elsődleges Git ág | main |

### Műszaki döntések

- A projekt forráskódja és fejlesztői dokumentációja
  közös Git repositoryban kerül kezelésre.
- Az alkalmazás forráskódja, a tervezési állományok és
  a dokumentáció elkülönített könyvtárakban helyezkednek el.
- A fejlesztői dokumentáció Markdown formátumban készül.
- A dokumentáció nyelve magyar, a forráskódban alkalmazott
  elnevezések nyelve angol.
- A helyi adatbázisok, érzékeny konfigurációs állományok
  és ideiglenes fájlok kizárására .gitignore szabályok
  kerülnek alkalmazásra.

### Ellenőrzések

| Ellenőrzés | Eredmény |
|---|---|
| Projekt könyvtárstruktúrája | Sikeres |
| Git telepítése | Sikeres |
| Git felhasználói konfigurációja | Sikeres |
| Helyi repository inicializálása | Sikeres |
| README.md fájl létrehozása | Sikeres |
| .gitignore fájl létrehozása | Sikeres |

### Verziókezelés és távoli repository

A projekt verziókezeléséhez helyi Git repository és
privát GitHub repository került kialakításra.

| Tulajdonság | Érték |
|---|---|
| Repository neve | budgiet-app |
| Távoli szolgáltató | GitHub |
| Repository címe | https://github.com/kingtrcz/budgiet-app |
| Láthatóság | Private |
| Elsődleges ág | main |
| Távoli ág | origin/main |
| Kapcsolati protokoll | HTTPS |
| Első commit azonosítója | 89cb40f |
| Első commit állományainak száma | 16 |

A korábbi fejlesztési iteráció verziótörténetének
megőrzése érdekében új távoli repository került
létrehozásra.

Az üres projektkönyvtárak megőrzését .gitkeep fájlok
biztosítják. A commitüzenetek megfogalmazása a
Conventional Commits elnevezési konvenciót követi.

Az első commit a projekt könyvtárstruktúráját,
a kezdeti dokumentációt, a verziókezelési kizárási
szabályokat és az öt vizuális referenciaképet tartalmazza.

### Verziókezelési ellenőrzések

| Ellenőrzés | Eredmény |
|---|---|
| Commitra előkészített állományok ellenőrzése | Sikeres |
| Formázási hibák ellenőrzése | Nem jelzett hibát |
| Első commit létrehozása | Sikeres |
| Távoli repository létrehozása | Sikeres |
| Helyi és távoli repository összekapcsolása | Sikeres |
| Első feltöltés | Sikeres |
| Távoli ág követési kapcsolatának beállítása | Sikeres |
| Helyi és távoli commit egyezősége | Sikeres |

### Felmerült problémák

A Git alapértelmezett konfigurációja a magyar ékezetes
fájlneveket escape-szekvenciákkal jelenítette meg.
A probléma a core.quotepath helyi konfigurációs
beállítás módosításával került megoldásra.

Az eredetileg tervezett budgiet repositorynév már
foglalt volt, ezért az új távoli repository
budgiet-app néven került létrehozásra.

A fejlesztést akadályozó további probléma nem merült fel.

### Állapot

A projekt könyvtárstruktúrájának kialakítása és
a verziókezelés előkészítése befejeződött.

A következő fejlesztési szakasz a fejlesztői környezet
ellenőrzése és konfigurálása.

A mobilalkalmazás forráskódjának létrehozása még
nem kezdődött meg.

---

## 2026.11.25. – Fejlesztői környezet ellenőrzése

### Cél

A Budgiet mobilalkalmazás fejlesztéséhez szükséges
eszközök és környezeti konfigurációk ellenőrzése.

### Elvégzett feladatok

- Flutter és Dart SDK verzióinak ellenőrzése.
- Flutter release channel ellenőrzése.
- Flutter Doctor diagnosztika futtatása.
- Android SDK és Java-környezet ellenőrzése.
- Android Studio verziójának rögzítése.
- Visual Studio Code és bővítményeinek ellenőrzése.
- Elsődleges Android-emulátor elindítása.
- ADB környezeti konfiguráció javítása.
- Virtuális teszteszköz műszaki paramétereinek rögzítése.
- iOS fejlesztési és tesztelési korlátok meghatározása.
- Fejlesztői környezet dokumentálása.

### Műszaki döntések

- A meglévő Flutter SDK-verzió megtartása.
- A Flutter stable kiadási csatorna használata.
- Visual Studio Code használata elsődleges
  kódszerkesztőként.
- Pixel 7 virtuális eszköz használata elsődleges
  Android teszteszközként.
- Android használata elsődleges futtatási és
  tesztelési platformként.

### Felmerült problémák

DEV-ENV-001: az ADB közvetlen parancssori elérése
nem működött.

A probléma a felhasználói PATH környezeti változó
kiegészítésével megoldódott.

### Kapcsolódó dokumentáció

[Fejlesztői környezet](development-environment.md)

### Állapot

A fejlesztői környezet diagnosztikai ellenőrzése
befejeződött.

A következő fejlesztési lépés a Flutter-alkalmazás
inicializálása.

---

## 2026.11.25. – Flutter-projekt inicializálása

### Cél

A Budgiet mobilalkalmazás Flutter-alapú
alkalmazásprojektjének létrehozása és a generált
műszaki konfiguráció ellenőrzése.

### Elvégzett feladatok

- Flutter-projekt létrehozása az app könyvtárban.
- Android és iOS platformprojektek generálása.
- Könyvtárstruktúra ellenőrzése.
- Git repository integráció ellenőrzése.
- Projektkonfiguráció ellenőrzése.
- Függőségverziók ellenőrzése.
- Statikus kódelemzési konfiguráció vizsgálata.
- Verziókezelési kizárások ellenőrzése.
- Android buildkonfiguráció ellenőrzése.
- Android SDK- és NDK-verziók meghatározása.
- iOS platformkonfiguráció ellenőrzése.
- Gradle Wrapper állományok ellenőrzése.
- Generált alkalmazás forráskódjának vizsgálata.
- Generált widget teszt tartalmi ellenőrzése.
- Inicializálási dokumentáció elkészítése.

### Műszaki döntések

- Android és iOS célplatformok használata.
- Kotlin és Swift natív platformnyelvek alkalmazása.
- com.budgiet.budgiet alkalmazásazonosító használata.
- Flutter által biztosított SDK-alapértékek megtartása.
- Generált statikus kódelemzési szabályok megtartása.
- Generált verziókezelési kizárások megtartása.
- Az eredeti demonstrációs alkalmazás megőrzése
  az első működési ellenőrzéshez.
- Alkalmazásspecifikus függőségek telepítésének
  elhalasztása az architektúra kialakításáig.

### Felmerült problémák

DEV-INIT-001: a flutter create parancs
--ios-language paramétere elavult.

A figyelmeztetés nem befolyásolta a projekt
sikeres létrehozását, ezért újragenerálásra
nem volt szükség.

### Kapcsolódó dokumentáció

[Flutter-projekt inicializálása](project-initialization.md)

### Állapot

A Flutter-projekt inicializálása és műszaki
konfigurációjának ellenőrzése befejeződött.

A következő fejlesztési lépés a generált
alapalkalmazás fordítása, futtatása és tesztelése.

---

## 2026.11.25. – Alapalkalmazás futtatása és ellenőrzése

### Cél

A generált Flutter-alapalkalmazás
működőképességének igazolása és egy ellenőrzött
technikai kiindulási állapot kialakítása.

### Elvégzett feladatok

- Statikus kódelemzés.
- Automatizált widget teszt futtatása.
- Android debug APK előállítása.
- Android emulátoros telepítés és futtatás.
- Emulátoros megjelenítési probléma elhárítása.
- Manuális funkcionális tesztelés.
- Hot reload ellenőrzése.
- Hot restart ellenőrzése.
- Képernyőképek készítése.
- GitHub repository független klónozása.
- Függőségek helyreállítása a tiszta klónban.
- Statikus kódelemzés és widget teszt
  megismétlése a tiszta klónban.
- Android debug build előállítása
  a tiszta klónból.
- Tesztelési dokumentáció elkészítése.

### Eredmények

| Ellenőrzés | Eredmény |
|---|---|
| Statikus kódelemzés | Nincs jelzett probléma |
| Widget teszt | 1/1 sikeres |
| Első Android build | 102,2 másodperc |
| Debug APK mérete | 158 002 808 bájt |
| Emulátoros futtatás | Sikeres |
| Manuális funkcionális teszt | Sikeres |
| Hot reload | 255 ms |
| Hot restart | 2084 ms |
| Tiszta Git-klón build | 39,4 másodperc |
| Összesített baseline tesztek | 8/8 sikeres |

### Felmerült problémák

DEV-ENV-001:
Az aktuális PowerShell-munkamenet nem
örökölte az ADB elérési útvonalát.

A munkamenet PATH változójának aktualizálása
megoldotta a problémát.

DEV-RUN-001:
Az Android emulátor fekete képernyőt mutatott.

A képernyő ADB-n keresztül történő
felébresztése és feloldása megszüntette
a hibajelenséget.

A problémák elhárítása nem igényelt
alkalmazásszintű forráskód-módosítást.

### Műszaki döntések

- A Flutter alapértelmezett renderelési
  konfigurációjának megtartása.
- A generált függőségi konfiguráció
  változatlan megőrzése.
- A generált verziókezelési kizárások
  megtartása.
- A működő alapalkalmazás megőrzése
  ellenőrzött technikai kiindulási állapotként.

### Kapcsolódó dokumentáció

[Alapalkalmazás ellenőrzése](../testing/baseline-verification.md)

### Vizuális bizonyítékok

- docs/screenshots/baseline/baseline-initial.png
- docs/screenshots/baseline/baseline-counter.png

### Állapot

A generált Flutter-alapalkalmazás ellenőrzése
sikeresen befejeződött.

Az alkalmazás Android-platformra fordítható,
emulált eszközön futtatható, valamint a
verziókezelt forráskódból a vizsgált
fejlesztői környezetben újra előállítható.

Az iOS-platform tényleges futtatása
a Windows-alapú fejlesztői környezet miatt
továbbra sem került ellenőrzésre.

## 007. Funkcionális követelmények meghatározása

**Dátum:** 2026.11.25.
**Állapot:** A specifikáció első tervezete elkészült.

### Cél

A Budgiet funkcionális hatókörének, üzleti szabályainak, modulfüggőségeinek és tervezett elfogadási kritériumainak meghatározása a részletes műszaki tervezés és implementáció megkezdése előtt.

### Elvégzett feladatok

- Az alkalmazás funkcionális hatókörének meghatározása.
- A hat fő pénzügyi modul specifikálása.
- Az öt támogató funkcionális egység specifikálása.
- Egyedi követelményazonosítók kialakítása.
- MoSCoW-alapú prioritások meghatározása.
- Üzleti szabályok dokumentálása.
- Elfogadási tesztesetek előzetes meghatározása.
- Modulok közötti függőségek áttekintése.
- Előzetes követelménykonzisztencia-ellenőrzés.
- A szakdolgozati implementáció elsődleges hatókörének meghatározása.

### Meghatározott funkcionális egységek

| Azonosító | Megnevezés |
|---|---|
| M01 | Számlák kezelése |
| M02 | Tranzakciók kezelése |
| M03 | Rendszeres pénzügyi események |
| M04 | Költségkeretek kezelése |
| M05 | Megtakarítási célok |
| M06 | Elemzések és pénzügyi előrejelzések |
| S01 | Felhasználói fiók |
| S02 | Kezdeti beállítási asszisztens |
| S03 | Alkalmazásbeállítások |
| S04 | Értesítések |
| S05 | Offline működés és szinkronizáció |

### Eredmények

- 11 funkcionális egység.
- 263 funkcionális követelmény.
- 148 üzleti szabály.
- 184 tervezett elfogadási teszt.

### Meghozott döntések

- Mind a hat fő pénzügyi modul alapvető funkcionalitása az elsődleges fejlesztési hatókör része.
- A teljes termékvízió és a szakdolgozati implementáció hatóköre elkülönül.
- Az alkalmazás offline-first működése elsődleges követelmény.
- A Cloud Firestore-alapú szinkronizáció és a többeszközös működés másodlagos fejlesztési prioritást kap.
- A pénzügyi előrejelzések determinisztikus, eseményalapú számításokra épülnek.
- A pénzügyi tanácsadás szabályalapú mechanizmussal valósul meg.
- A mesterséges intelligencián alapuló funkcionalitás nem része az első implementációnak.

### Nyitott kérdések és korlátozások

A részletes árfolyamkezelési, időszakkezelési, hitelesítési, értesítési és szinkronizációs szabályok a további tervezés során pontosítandók.

A követelményspecifikáció 1.0-draft verziója nem igazolja a funkciók implementációját vagy az elfogadási tesztek sikeres végrehajtását.

Az egyedi követelmények implementációs hatóköre további pontosítást igényel.

### Létrehozott dokumentáció

- [Funkcionális követelményspecifikáció](../requirements/functional-requirements.md)

### Következő lépés

008. Nemfunkcionális követelmények meghatározása.

## 008. Nemfunkcionális követelmények meghatározása

**Dátum:** 2026.11.25.

**Állapot:** A specifikáció első tervezete elkészült.

### Cél

A Budgiet alkalmazás minőségi követelményeinek, működési feltételeinek és ellenőrzési kritériumainak meghatározása a rendszerarchitektúra kialakítása előtt.

### Elvégzett feladatok

- Nemfunkcionális követelménykategóriák meghatározása.
- Egyedi követelményazonosítók kialakítása.
- MoSCoW-alapú prioritások meghatározása.
- Előzetes teljesítménycélok meghatározása.
- Reprezentatív tesztadatmennyiségek meghatározása.
- Előzetes biztonsági fenyegetésmodell kialakítása.
- Használhatósági és hozzáférhetőségi kritériumok meghatározása.
- Platformkompatibilitási követelmények dokumentálása.
- Offline működési feltételek meghatározása.
- Kódminőségi és tesztelhetőségi követelmények meghatározása.
- Tervezett ellenőrzési módszerek dokumentálása.
- Követelménykonzisztencia-vizsgálat.
- A funkcionális követelmények összesítésében szereplő számlálási hiba javítása.

### Eredmények

| Kategória | Követelmények | Tervezett ellenőrzések |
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

### Meghozott döntések

- A pénzügyi adatok pontossága és integritása elsődleges minőségi követelmény.
- A helyi adatbázis az alkalmazás elsődleges adatforrása.
- A felhőszinkronizációhoz kapcsolódó kritikus biztonsági és adatintegritási követelmények feltételesen kötelezőek.
- A teljesítménytesztek elsődleges adatmennyisége 2000 tranzakció.
- A nagyobb adatmennyiséggel végzett vizsgálatok 10 000 tranzakciót tartalmazó tesztadatbázison történnek.
- A teljesítményértékelés elsődleges mutatója az ismételt mérések mediánja.
- A felhasználói felület eltérő logikai képernyőméretekhez alkalmazkodik.
- A pénzügyi információk nem kizárólag színekkel kerülnek megkülönböztetésre.
- A kritikus üzleti logika automatizált tesztelése kötelező.
- Nem kerül meghatározásra kötelező százalékos kódlefedettségi cél.
- A rendszerarchitektúra kialakításakor a modularitás, karbantarthatóság és indokolt bővíthetőség alapvető szempont.

### Dokumentációs korrekció

A funkcionális követelményspecifikáció egyedi azonosítóinak PowerShell-alapú ellenőrzése a következő eredményt adta:

- Funkcionális követelmények: 263.
- Üzleti szabályok: 148.
- Tervezett elfogadási tesztek: 184.

A korábbi 138-as üzletiszabály-darabszám hibás összesítésből származott. A korrekció nem érinti az egyedi követelmények tartalmát.

### Nyitott kérdések és korlátozások

A teljesítménycélok előzetes értékek, teljesülésük még nem igazolt.

Az iOS-specifikus tesztek végrehajtásához megfelelő Apple fejlesztési és tesztkörnyezet szükséges.

A hitelesítés, az offline munkamenet, a helyi adattitkosítás és az árfolyamkezelés részletes műszaki szabályai a további tervezés során pontosítandók.

A hivatalos szabványhivatkozások ellenőrzése és a teljes követelmény–teszteset megfeleltetés még nem történt meg.

A dokumentáció 1.0-draft verziója nem igazolja a követelmények implementációját vagy a tervezett tesztek sikeres végrehajtását.

### Létrehozott dokumentáció

- [Nemfunkcionális követelményspecifikáció](../requirements/non-functional-requirements.md)

### Következő lépés

009. Rendszerarchitektúra kialakítása.

## 009. Rendszerarchitektúra kialakítása

**Dátum:** 2026.11.25.

**Állapot:** Az architekturális terv első verziója elkészült.

### Cél

A funkcionális és nemfunkcionális követelmények alapján olyan rendszerarchitektúra kialakítása, amely biztosítja az alkalmazás moduláris felépítését, karbantarthatóságát, tesztelhetőségét, offline működését és későbbi bővíthetőségét.

### Elvégzett feladatok

- Architekturális célok és korlátozások meghatározása.
- Alternatív architekturális megközelítések összehasonlítása.
- Architekturális minta kiválasztása.
- Magas szintű rendszerarchitektúra kialakítása.
- Logikai rétegek és felelősségi körök meghatározása.
- Forráskódszintű függőségi szabályok meghatározása.
- Funkcionális modulok közötti kapcsolatok feltérképezése.
- Közös üzleti komponensek azonosítása.
- Adatáramlási és tranzakciós folyamatok megtervezése.
- Offline-first adatkezelési stratégia meghatározása.
- Hitelesítési és biztonsági architektúra megtervezése.
- Egységes hibakezelési stratégia kialakítása.
- Architekturális kockázatok azonosítása.
- Architekturális döntések dokumentálása.

### Meghozott döntések

| Terület | Választott megközelítés |
|---|---|
| Rendszerarchitektúra | Moduláris, rétegzett architektúra |
| Architekturális alapelvek | Clean Architecture |
| Prezentációs réteg | MVVM |
| Forráskód szervezése | Feature-first |
| Adatkezelési minta | Repository pattern |
| Adatkezelési stratégia | Offline-first |
| Függőségkezelés | Dependency injection |
| Helyi adattárolás | SQLite, Drift |
| Felhasználói adatok elkülönítése | Felhasználónkénti helyi adatbázis |
| Üzleti logika | Elkülönített Dart-komponensek |
| Összetett pénzügyi műveletek | Atomikus adatbázis-tranzakciók |
| Pénzügyi tanácsadás | Determinisztikus, szabályalapú működés |

### Architekturális rétegek

1. Presentation Layer.
2. Domain Layer.
3. Data Layer.
4. Infrastructure Layer.

A Domain réteg nem függhet a konkrét felhasználói felületi és adatbázis-technológiáktól. A rétegek együttműködését meghatározott interfészek és az alkalmazás inicializálásáért felelős composition root biztosítja.

A Clean Architecture alapelveit a projekt méretéhez és komplexitásához igazítva alkalmazzuk, elkerülve az indokolatlan absztrakciókat.

### Architekturális döntési rekord

Létrejött az ADR-001, amely dokumentálja a választott alkalmazásarchitektúrát, a megvizsgált alternatívákat, a döntés indoklását és várható következményeit.

### Nyitott kérdések és korlátozások

- Az állapotkezelési és navigációs technológiák kiválasztása még nem történt meg.
- A konkrét dependency injection megoldás meghatározása hátravan.
- A hitelesítési szolgáltató és az offline munkamenet részletes szabályai még nem véglegesek.
- Az adatbázisséma kialakítása külön tervezési lépésben történik.
- A felhőszinkronizáció későbbi integrációs lehetőség, nem igazoltan működő funkció.
- Az architekturális összehasonlítás szakirodalmi hivatkozásainak ellenőrzése hátravan.
- A tervezett architektúra megfelelősége implementációval és teszteléssel igazolandó.

### Létrehozott dokumentáció

- [Rendszerarchitektúra](../architecture/system-architecture.md)
- [ADR-001 – Alkalmazásarchitektúra](../decisions/ADR-001-application-architecture.md)

### Következő lépés

010. Technológiai döntések és fejlesztési függőségek meghatározása.

## 010. Technológiai döntések és fejlesztési függőségek meghatározása

**Dátum:** 2026.11.25.

**Állapot:** A technológiai tervezés első verziója elkészült.

### Cél

A korábban meghatározott rendszerarchitektúrához, funkcionális és nemfunkcionális követelményekhez illeszkedő technológiai eszköztár kiválasztása, a fejlesztési komplexitás és a rendelkezésre álló idő figyelembevételével.

### Elvégzett feladatok

- A korábban kiválasztott technológiai alapok áttekintése.
- Állapotkezelési alternatívák összehasonlítása.
- Navigációs megoldások összehasonlítása.
- Hitelesítési szolgáltatások összehasonlítása.
- Helyi adatkezelési megoldások összehasonlítása.
- Pénzügyi adatok reprezentációjának meghatározása.
- Kiegészítő fejlesztési és tesztelési csomagok kiválasztása.
- Függőségek bevezetési sorrendjének meghatározása.
- Technológiai kompatibilitás ellenőrzési stratégiájának kialakítása.
- Technológiai döntések dokumentálása.

### Meghozott döntések

| Terület | Választott technológia |
|---|---|
| Programozási nyelv | Dart |
| Mobilalkalmazás-keretrendszer | Flutter |
| Állapotkezelés | Riverpod |
| Dependency injection | Riverpod |
| Navigáció | GoRouter |
| Hitelesítés | Firebase Authentication |
| Helyi adatbázis | SQLite |
| Adatbázis-kezelés | Drift |
| Adatbáziskód generálása | drift_dev, build_runner |
| Rekordazonosítók | UUID v4 |
| Pénzösszegek tárolása | INTEGER, minor units |
| Decimális számítások | decimal |
| Dátum- és pénznemformázás | intl |
| Tesztelhető időkezelés | clock |
| Diagramok | fl_chart |
| Biztonságos tárolás | flutter_secure_storage, szükség szerint |
| HTTP-kommunikáció | http |
| Helyi rendszerértesítések | flutter_local_notifications |
| Időzónák kezelése | timezone |
| Egység- és widgettesztelés | flutter_test |
| Teszthelyettesítők | mocktail |
| Integrációs tesztelés | integration_test |
| Statikus kódelemzés | flutter_lints |

### Függőségek kezelése

A külső csomagok bevezetése fokozatosan, a tényleges implementációs igények alapján történik. A csomagok telepítése előtt ellenőrizni kell azok SDK- és platformkompatibilitását, licencfeltételeit és ismert biztonsági problémáit.

A ténylegesen feloldott függőségverziókat a verziókezelés alatt álló pubspec.lock fájl rögzíti.

A Riverpod esetében kezdetben nem alkalmazunk kódgenerálást. A Drift adatbázisréteg esetében kódgenerálás alkalmazása tervezett.

### Későbbi fejlesztési prioritások

- Cloud Firestore alapú felhőszinkronizáció.
- Firebase Cloud Messaging alapú távoli értesítések.
- Biometrikus hitelesítés.

Ezek nem képezik az elsődleges helyi pénzügyi funkciók működésének előfeltételét.

### Architekturális döntési rekord

Létrejött az ADR-002, amely dokumentálja a technológiai alternatívákat, a választott megoldásokat, azok indoklását és következményeit.

### Nyitott kérdések és korlátozások

- Az új függőségek telepítése és kompatibilitási ellenőrzése még nem történt meg.
- A konkrét csomagverziók a telepítés során kerülnek meghatározásra.
- A Firebase-projekt létrehozása és konfigurálása hátravan.
- Az offline munkamenet részletes biztonsági szabályai még nem véglegesek.
- Az adatbázis-titkosítás megvalósítása még nem eldöntött.
- Az árfolyamok tárolási és kerekítési szabályait az adatmodell kialakításakor szükséges pontosítani.
- Az iOS build és futtatás továbbra sem igazolt.
- A technológiai összehasonlítás kvalitatív értékelésen, nem teljesítménymérésen alapul.
- A szakirodalmi és technológiai források teljes körű ellenőrzése hátravan.

### Létrehozott dokumentáció

- [Technológiai stack](../architecture/technology-stack.md)
- [ADR-002 – Technológiai eszköztár kiválasztása](../decisions/ADR-002-technology-selection.md)

### Következő lépés

011. Adatmodell és adatbázisséma kialakítása.

## 011. Adatmodell és adatbázisséma kialakítása

**Dátum:** 2026.11.25.

**Állapot:** Logikai célmodell dokumentálva; fizikai implementáció hátravan.

### Eredmény

- 23 célentitás, ebből 2 opcionális szimulációs tábla; mezőszintű adatszótár, kulcsok, kapcsolatok, indexjavaslatok.
- Esemény és egyenleghatás elkülönítése, számított egyenlegek, INTEGER minor units, Decimal árfolyam, half-up kerekítés.
- Történeti revíziók, rendszeres előfordulások és keretkonfigurációk pillanatképei.
- Felhasználónkénti adatbázis, FK-ellenőrzés, atomikus műveletek és verziózott migráció.
- 20 tervezett kritikus adatbázis-teszt; végrehajtás még nem történt.

### Dokumentumok

- [Adatmodell](../database/data-model.md)
- [ER-diagram](../database/erd.md)
- [ADR-003](../decisions/ADR-003-database-design.md)

### Korlátozások

A Mermaid megjelenítés, Drift-séma, indexhatékonyság és migráció még nem ellenőrzött. A devizás visszatérítések, történeti keretértékelés, lezárt célérték, offline biztonság és szinkronizáció részletes szabályai nyitottak. A célmodell nem azonos az első fizikai sémával.

### Következő lépés

012–013. Alkalmazásstruktúra, navigáció és implementációs sorrend.