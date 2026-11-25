# ADR-002 – Technológiai eszköztár kiválasztása

- Dátum: 2026.11.25.
- Állapot: Elfogadott tervezési döntés, implementációs ellenőrzés előtt.
- Kapcsolódó döntés: [ADR-001](ADR-001-application-architecture.md)

## Kontextus

A Budgiet Flutter-alapú, offline-first pénzügyi alkalmazás. A moduláris architektúrához reaktív állapotkezelés, deklaratív navigáció, relációs adatkezelés, felhasználói hitelesítés és pontos pénzügyi számítás szükséges. Az egyéni fejlesztés és a leadási határidő korlátozza a bevezethető komplexitást.

## Alternatívák

- Állapotkezelés: setState, Provider, Riverpod, BLoC.
- Navigáció: Navigator, GoRouter, AutoRoute.
- Hitelesítés: saját backend, Firebase Authentication, Supabase Auth.
- Helyi adatkezelés: sqflite, Drift, Hive.

## Döntés

Riverpodot alkalmazunk állapotkezelésre és függőséginjektálásra, kezdetben kódgenerálás nélkül. A navigáció GoRouter-alapú. A hitelesítéshez Firebase Authentication, a helyi relációs adatkezeléshez SQLite és Drift használata tervezett. A pénzösszegek egész számként, a pénznem legkisebb egységében tárolandók; a decimális számításokhoz decimal használata tervezett. Az azonosítók UUID v4 formátumúak.

A további csomagok és bevezetési feltételeik a [technológiai dokumentációban](../architecture/technology-stack.md) szerepelnek. A felhőszinkronizáció és a távoli push értesítések nem előfeltételei az elsődleges helyi pénzügyi funkcióknak.

## Indoklás

A választott eszközök csökkenthetik a saját infrastruktúra fejlesztésének terhét, támogatják az aszinkron és reaktív adatkezelést, valamint az üzleti logika elkülönítését. A Firebase Auth a későbbi Firestore-integrációhoz is illeszkedik. A Drift a relációs adatok és tranzakciók kezelését támogatja. A választás kvalitatív értékelés, nem benchmark.

## Következmények

- Külső csomagfüggőségek és azok karbantartási kockázatai jelennek meg.
- A Drift kódgenerálást és verziózott migrációkat igényel a választott megvalósításban.
- Az első online hitelesítés külső szolgáltatástól függ; a helyi munkamenet szabályait külön kell rögzíteni.
- Az adatbázis-elkülönítés nem jelent automatikus titkosítást.
- A csomagverziókat, licenceket, SDK- és platformkompatibilitást a bevezetéskor ellenőrizni kell.
- Az iOS build és futtatás Windows alatt továbbra sem igazolt.

## Felülvizsgálat

Kompatibilitási probléma, biztonsági kockázat vagy indokolatlan implementációs teher esetén a döntés felülvizsgálandó. A tényleges telepítési és tesztelési eredményeket a fejlesztési napló rögzíti.
