# Budgiet – Rendszerarchitektúra

Verzió: 1.0-draft | Dátum: 2026.11.25. | Állapot: tervezett, nem implementált

## 1. Cél és korlátozások
A Flutter/Dart alkalmazás Android és iOS célplatformra készül Windows környezetben. A helyi SQLite-adatkezelést Drift biztosítja a tervek szerint. A pénzügyi pontosság, offline működés, felhasználói elkülönítés és tesztelhetőség elsődleges. Az iOS build és futtatás nem igazolt. A Cloud Firestore későbbi, másodlagos bővítés; MI-alapú tanácsadás nincs a jelenlegi hatókörben.

## 2. Architekturális döntés
Moduláris, rétegzett alkalmazás, Clean Architecture alapelvekkel, MVVM prezentációval, feature-first forráskód-szervezéssel, Repository mintával és dependency injection alkalmazásával. Egyetlen mobilalkalmazás, nem mikroszolgáltatás-rendszer. A KISS és YAGNI elvek alapján csak indokolt absztrakciókat vezetünk be. Lásd [ADR-001](../decisions/ADR-001-application-architecture.md).

## 3. Logikai felépítés
```mermaid
flowchart TD
 U[Felhasználó] --> V[Flutter View]
 V <--> VM[ViewModel / UI state]
 VM --> D[Domain műveletek és szabályok]
 VM --> R[Repository interfész]
 D --> R
 R -. futásidejű implementáció .-> I[Repository implementáció]
 I --> DAO[DAO / Drift]
 DAO <--> DB[(Felhasználói SQLite)]
 I --> P[Platform- és külső szolgáltatások]
 DB <-. későbbi szinkron .-> C[Cloud Firestore]
```
A nyilak futásidejű együttműködést jelölnek. A szaggatott felhőkapcsolat nem implementált funkció.

| Réteg | Felelősség |
|---|---|
| Presentation | Képernyők, widgetek, ViewModelek, UI-állapot és visszajelzés |
| Domain | Üzleti modellek, értékobjektumok, szabályok, use case-ek, számítások, repository interfészek |
| Data | Repository implementációk, lekérdezések, DAO-k és szükséges adatkonverziók |
| Infrastructure | SQLite/Drift technikai alapok, hitelesítési adapterek, biztonságos tárolás, platform API-k |

A Drifthez kapcsolódó DAO-k az adatkezelési réteg technológiafüggő komponensei. Nem szükséges minden réteghez külön Dart-csomag.

## 4. Forráskódszintű függőségek
```mermaid
flowchart TD
 Root[Composition root] --> P[Presentation]
 Root --> A[Data]
 Root --> I[Infrastructure]
 P --> D[Domain]
 A --> D
 A --> I
 I --> D
```
Az infrastruktúra Domain-függősége csak a Domain által definiált szerződések implementációjához szükséges, ahol indokolt. A Domain nem importál Flutter-widgeteket, Driftet vagy Firebase SDK-t. A composition root kapcsolja össze az implementációkat. A ViewModel egyszerű olvasásnál repository interfészt, összetett műveletnél use case-t használhat. A modulok nem importálják egymás ViewModeljeit.

## 5. Funkcionális modulok
| Modul | Felelősség és együttműködés |
|---|---|
| M01 Számlák | Számlák, pénznemek, tranzakciós egyenleghatások |
| M02 Tranzakciók | Számlák, kategóriák, árfolyamok, bevétel, kiadás, átvezetés |
| M03 Rendszeres események | Számlák, kategóriák, előfordulások, jóváhagyás és tranzakciórögzítés |
| M04 Költségkeretek | Tényleges tranzakciók, kategóriák, várható kiadások |
| M05 Megtakarítási célok | Számlák, egyenlegek, virtuális lefoglalások |
| M06 Elemzések | Összesítések, előrejelzés, szimuláció és determinisztikus tanácsok |
| S01 Hitelesítés | Felhasználói identitás és munkamenet |
| S02 Onboarding | Kezdeti beállítások, meglévő üzleti műveletek újrafelhasználása |
| S03 Beállítások | Pénznem, kategóriák, preferenciák |
| S04 Értesítések | Események, figyelmeztetések, olvasottság |
| S05 Offline adatkezelés | Tartós helyi tárolás, későbbi szinkron lehetősége |

```mermaid
flowchart TD
 A[M01 Számlaadatok] --> T[M02 Tranzakciók]
 T --> B[M04 Keretek]
 A --> G[M05 Célok]
 T --> G
 R[M03 Rendszeres események] --> T
 R --> B
 A --> E[M06 Elemzések]
 T --> E
 R --> E
 B --> E
 G --> E
```
Az ábra információs kapcsolatokat jelöl, nem importfüggőségeket. A számlaegyenlegek tranzakciós adatokra is támaszkodnak; a körkörös forráskódfüggőségeket közös szerződésekkel és koordináló műveletekkel kerüljük el.

## 6. Közös üzleti komponensek
Tervezett logikai komponensek: Money (egész minor unit), Currency (pénznem és pontosság), ExchangeRateService (árfolyam és kerekítés), BalanceCalculator, PeriodCalculator, ForecastCalculator, Clock. Az árfolyam reprezentációja és kerekítési szabályai még pontosítandók. A számítások ugyanazon üzleti szabályokat használják a modulokban; a szimuláció nem módosít valós pénzügyi adatokat. A komponensnevek nem végleges osztálynevek.

## 7. Adatáramlás
Olvasás: View → ViewModel → repository interfész → implementáció → DAO → SQLite. A Drift reaktív lekérdezései a változásokat visszajuttatják a felületi állapotba.

```mermaid
sequenceDiagram
 participant V as View
 participant VM as ViewModel
 participant U as Use Case
 participant R as Repository
 participant DB as SQLite
 V->>VM: Mentés
 VM->>U: Művelet
 U->>U: Bemeneti ellenőrzés
 U->>R: Összetett mentés
 R->>DB: Adatbázis-tranzakció
 Note over R,DB: Aktuális adatoktól függő validáció és módosítás atomikusan
 alt Siker
 DB-->>R: Commit
 R-->>U: Siker
 U-->>VM: Eredmény
 VM-->>V: Visszajelzés és friss állapot
 else Hiba
 DB-->>R: Rollback
 R-->>U: Alkalmazási hiba
 U-->>VM: Hibaállapot
 VM-->>V: Érthető üzenet
 end
```
Átvezetés, rendszeres esemény jóváhagyása és megtakarítási lefoglalás esetén a kapcsolódó ellenőrzések és írások konzisztens tranzakciós határon belül történnek. Az egyenlegek tárolt vagy számított reprezentációjáról az adatmodellnél döntünk.

## 8. Offline-first stratégia
A helyi adatbázis az alkalmazás pénzügyi adatainak elsődleges futásidejű forrása. Érvényes helyi munkamenettel M01–M06, kézi árfolyamkezelés és alkalmazáson belüli értesítések offline is működnek. Automatikus árfolyamfrissítés, online regisztráció és későbbi szinkron hálózatfüggő. Hiányzó vagy elavult árfolyamot jelezni kell. UUID-k és adatkezelési határok támogatják a későbbi szinkront; konfliktuskezelés, törlési protokoll és szinkronmotor most nem készül automatikusan.

## 9. Hitelesítés és biztonság
```mermaid
flowchart TD
 A[Hitelesítési szolgáltatás] --> S[Munkamenet-kezelő]
 S --> M[Adatbázis-kezelő]
 M --> D[(Aktív felhasználó DB)]
 M -. zárva .-> E[(Másik felhasználó DB)]
```
| Azonosító | Szabály |
|---|---|
| ARCH-SEC-001 | Védett képernyő csak megfelelő munkamenettel érhető el. |
| ARCH-SEC-002 | Csak az aktív felhasználó pénzügyi adatbázisa használható. |
| ARCH-SEC-003 | Kijelentkezéskor a kapcsolat és a kapcsolódó feliratkozások lezárandók. |
| ARCH-SEC-004 | Felhasználóváltáskor a korábbi állapot és cache eldobandó; későn beérkező eredmények nem jelenhetnek meg. |
| ARCH-SEC-005 | Jelszó nem tárolható olvasható formában. |
| ARCH-SEC-006 | Érzékeny hitelesítési adatok biztonságos platformtárolóban kezelendők, ahol az SDK nem biztosít megfelelő kezelést. |
| ARCH-SEC-007 | Külső kommunikáció titkosított kapcsolaton történik. |
| ARCH-SEC-008 | Érzékeny pénzügyi adatok nem kerülhetnek diagnosztikai naplókba. |
Az elkülönítés nem egyenértékű titkosítással. A szolgáltató, offline munkamenet szabályai, titkosítás és adattörlés részletei nyitottak.

## 10. Hibakezelés
| Hiba | Kezelés |
|---|---|
| Validáció | Mezőszintű visszajelzés |
| Üzleti szabály | Érthető elutasítás |
| Adatbázis | Rollback, biztonságos hibaüzenet |
| Hálózat | Offline működés fenntartása, szükség szerint újrapróbálás |
| Hitelesítés | Újbóli hitelesítés, védett állapot lezárása |
| Váratlan | Biztonságos diagnosztika, nyers kivétel elrejtése |
Technikai hiba → alkalmazási hiba → ViewModel hibaállapot → felhasználói visszajelzés. A konkrét hibamodell később készül.

## 11. Minőségi követelmények és kockázatok
| NFR csoport | Tervezett támogatás |
|---|---|
| PER, RES | Helyi lekérdezések, célzott adatbetöltés, profilozás |
| REL, INT | Atomikus műveletek, egységes szabályok és hibakezelés |
| SEC, PRI | Munkamenet, elkülönítés, minimális adatkezelés |
| USA, ACC | Egységes UI-állapot és hozzáférhető komponensek |
| COM | Flutter közös kódbázis, platformtesztek |
| OFF | Elsődleges helyi adatforrás |
| MAI, SCA, TES | Moduláris rétegek, szerződések, független üzleti tesztek |
Fő kockázatok: túltervezés (csak indokolt absztrakció), körkörös függőség (interfészek), túlméretezett ViewModel (domain műveletek), eltérő számítások (közös szabályok), migrációs hibák (verziózott séma és tesztek), adatkeveredés (munkamenethez kötött életciklus), határidő (elsődleges funkciók).

## 12. Nyitott kérdések és igazolás
Állapotkezelés, navigáció, hitelesítési szolgáltató, DI konkrét megoldása, adatmodell, tranzakciós API és csomagverziók a következő tervezési lépésekben kerülnek meghatározásra. A diagramok logikai modellek, nem futó rendszerből generált ábrák. A megfelelőség implementációval és tesztekkel igazolandó. A szakirodalmi és hivatalos dokumentációs hivatkozások ellenőrzése hátravan.
