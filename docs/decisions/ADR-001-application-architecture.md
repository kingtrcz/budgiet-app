# ADR-001 – Alkalmazásarchitektúra

Dátum: 2026.11.25. | Állapot: tervezési döntés, implementációval még nem igazolt

## Kontextus
A Budgiet hat pénzügyi modulból és öt támogató funkcionális egységből áll. Kritikus a pénzügyi pontosság, az offline működés, a tesztelhetőség és az adatkezelés elkülönítése. A fejlesztés egyéni, időkorlátos, Flutter/Dart környezetben történik.

## Alternatívák
| Megközelítés | Előny | Korlát |
|---|---|---|
| Közvetlen widgetközpontú struktúra | Gyors indulás | Üzleti logika és UI összefonódása |
| MVC | Felelősségek elkülönítése | Reaktív UI-állapot külön tervezendő |
| MVVM | Deklaratív UI és tesztelhető állapot | Nem teljes rendszerarchitektúra |
| Rétegzett architektúra | Áttekinthető felelősségek | Függőségi irányokat külön szabályozni kell |
| Clean Architecture | Üzleti logika technológiai függetlensége | Szigorú alkalmazása túlzott absztrakciót okozhat |

A megközelítések eltérő hatókörűek, ezért nem kizárólagos alternatívák. A korábbi pontozás szubjektív tervezési segédlet, nem empirikus bizonyíték.

## Döntés
Moduláris rétegzett architektúra Clean Architecture alapelvekkel, MVVM prezentációval, feature-first szervezéssel, repository interfészekkel, dependency injectionnel és offline-first adatkezeléssel. A Domain független a Flutter és Drift konkrét implementációitól. Egyszerű lekérdezésekhez nem kötelező külön use case; összetett pénzügyi műveletekhez indokolt koordináló komponens és atomikus adatbázis-művelet. A feature-first szervezés közös adatbázis- és üzleti komponensekkel egészül ki.

## Következmények
Pozitív: önálló üzleti tesztelés, következetes számítások, elkülönített adatkezelés, későbbi bővíthetőség. Negatív: több komponens és szerződés, kezdeti tervezési költség, függőségi határok karbantartása. A felhőszinkronizáció integrálhatósága nem garantálja annak későbbi egyszerű implementációját.

## Ellenőrzés
Statikus elemzés, kódfelülvizsgálat, unit és adatbázistesztek, integrációs tesztek. Kapcsolódó követelmények: NFR-MAI-001–005, NFR-INT-006–007, NFR-OFF-001–002, NFR-SCA-009, NFR-TES-001–006. A konkrét technológiai csomagok és szakirodalmi hivatkozások ellenőrzése hátravan.

Kapcsolódó dokumentum: [Rendszerarchitektúra](../architecture/system-architecture.md).
