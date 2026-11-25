# Budgiet – Technológiai stack

Dátum: 2026.11.25.
Állapot: 1.0-draft – tervezett technológiák, kompatibilitási ellenőrzés előtt.

## 1. Cél és kiindulási feltételek

A technológiák kiválasztása a funkcionális és nemfunkcionális követelményekre, valamint az ADR-001-ben rögzített moduláris, rétegzett, offline-first architektúrára épül. A cél a tesztelhetőség, az adatintegritás, a karbantarthatóság és a fejlesztési idő közötti egyensúly.

## 2. Meglévő technológiai alapok

| Terület | Megoldás |
|---|---|
| Nyelv és keretrendszer | Dart, Flutter |
| Célplatform | Android, iOS |
| Natív platformnyelvek | Kotlin, Swift |
| Fejlesztési környezet | Windows, VS Code, Android Studio |
| Verziókezelés | Git, GitHub |
| Felülettervezés | Figma |
| Helyi adatbázis | SQLite, Drift |

A Flutter baseline Androidon ellenőrzött. Az iOS build és futtatás macOS/Xcode környezet hiányában nem igazolt.

## 3. Állapotkezelés és függőséginjektálás

| Alternatíva | Előny | Hátrány |
|---|---|---|
| setState | Egyszerű, beépített | Összetett megosztott állapotnál nehézkes |
| Provider | Egyszerű függőségátadás | Aszinkron állapotok több kézi kezelést igényelhetnek |
| Riverpod | Aszinkron állapotok, függőségek, teszthelyettesítés | Tanulási és konfigurációs többlet |
| BLoC | Explicit állapotátmenetek, tesztelhetőség | Több közvetítő kód lehet szükséges |

Választás: flutter_riverpod, kezdetben kódgenerálás nélkül. A prezentációs állapot és a függőségek összeállítása Riverpod segítségével történik. A domain üzleti logikája nem függhet a Riverpodtól. Külön get_it vagy Provider bevezetése nem tervezett. Lokális, átmeneti widgetállapothoz továbbra is használható setState.

## 4. Navigáció

| Alternatíva | Értékelés |
|---|---|
| Navigator | Beépített, összetett útvonalkezelésnél több kézi koordináció |
| go_router | Deklaratív útvonalak, átirányítás, beágyazott navigáció |
| auto_route | Összetett navigáció támogatása, jellemzően kódgenerálással |

Választás: go_router. Feladata a hitelesítésfüggő átirányítás, onboarding, fő navigáció és részletező képernyők kezelése. A navigációs védelem nem helyettesíti az adatelérési jogosultságok ellenőrzését.

## 5. Hitelesítés és biztonság

| Alternatíva | Értékelés |
|---|---|
| Saját backend | Nagyobb fejlesztési és üzemeltetési teher |
| Firebase Authentication | Kezelt hitelesítés, Flutter SDK, későbbi Firestore-integráció |
| Supabase Auth | Kezelt hitelesítés, Flutter SDK, eltérő backend-ökoszisztéma |

Választás: Firebase Authentication, e-mail és jelszó, firebase_core és firebase_auth. A felhasználói UID az elkülönített helyi adatbázishoz rendelés alapja. Az első hitelesítés hálózatot igényel; az offline hozzáférés csak elfogadott helyi munkamenettel történhet. A munkamenet lejárata, visszavonásának offline korlátai és adatbázis-életciklusa külön implementációs döntést igényelnek.

A Firebase SDK saját munkamenetkezelését használjuk; jelszót nem tárolunk, és tokeneket nem másolunk szükségtelenül saját tárolóba. A flutter_secure_storage csak indokolt alkalmazásspecifikus érzékeny értékekhez kerül bevezetésre. Az adatbázis-elkülönítés nem titkosítás. Az alkalmazásszintű adatbázis-titkosítás és az operációs rendszer biztonsági mentési szabályai nyitott kérdések.

## 6. Helyi adatkezelés

| Alternatíva | Értékelés |
|---|---|
| sqflite | Relációs SQLite, több kézi lekérdezés- és modellkezelés |
| Drift | Típusbiztos, reaktív relációs adatkezelés, migrációs támogatás |
| Hive | Nem relációs tárolási modell, összetett relációs lekérdezésekhez kevésbé alkalmas |

Választás: SQLite és Drift. A helyi adatbázis a pénzügyi adatok elsődleges forrása. Az összetett pénzügyi műveletek atomikus tranzakcióban futnak. A drift, drift_flutter, drift_dev és build_runner a tervezett eszközök; path és path_provider csak közvetlen használat esetén kerülnek a függőségek közé. A pontos séma, indexek, idegen kulcsok és migrációk külön tervezési lépés tárgyai.

## 7. Pénzügyi reprezentáció

Az összegek SQLite INTEGER mezőben, a pénznem szabványos legkisebb egységében tárolandók. Példák: 125,50 EUR = 12550; 12500 HUF = 1250000; 1500 JPY = 1500. A pénznem kódja és tizedesjegyeinek száma meghatározza az értelmezést. A HUF készpénzes kerekítése ettől külön üzleti szabály.

A decimal csomag tervezett az árfolyam- és köztes decimális számításokhoz. A pontos kerekítési mód, árfolyam-tárolási forma, túlcsordulási határok és devizás visszatérítések szabályai az adatmodell és az üzleti logika kialakításakor rögzítendők. Pénzügyi számításokhoz bináris double nem használható elsődleges reprezentációként.

## 8. Tervezett függőségek

| Csomag | Típus | Szerep | Bevezetés |
|---|---|---|---|
| flutter_riverpod | runtime | Állapotkezelés, DI | Alapok |
| go_router | runtime | Navigáció | Alapok |
| drift | runtime | Adatkezelés | Adatbázis |
| drift_flutter | runtime | Flutter-adatbázis integráció | Adatbázis |
| drift_dev | dev | Adatbáziskód generálása | Adatbázis |
| build_runner | dev | Kódgenerálás | Adatbázis |
| path | runtime | Fájlútvonalak | Szükség szerint |
| path_provider | runtime | Alkalmazásspecifikus tárhely | Szükség szerint |
| uuid | runtime | UUID v4 rekordazonosítók | Üzleti alapok |
| decimal | runtime | Decimális számítások | Üzleti alapok |
| intl | runtime | Dátum- és pénznemformázás | Üzleti alapok |
| clock | runtime | Helyettesíthető időforrás | Üzleti alapok |
| firebase_core | runtime | Firebase inicializálás | Hitelesítés |
| firebase_auth | runtime | Hitelesítés | Hitelesítés |
| flutter_secure_storage | runtime | Érzékeny alkalmazásértékek | Szükség szerint |
| fl_chart | runtime | Pénzügyi diagramok | Elemzések |
| http | runtime | Külső API-k | Automatikus árfolyam esetén |
| flutter_local_notifications | runtime | Helyi rendszerértesítések | Másodlagos funkció |
| timezone | runtime | Időzónafüggő ütemezés | Értesítések esetén |
| flutter_test | SDK dev | Egység- és widgettesztek | Meglévő |
| mocktail | dev | Teszthelyettesítők | Szükség szerint |
| integration_test | SDK dev | Integrációs tesztek | Érintett folyamatok |
| flutter_lints | dev | Statikus elemzési szabályok | Meglévő |

A cloud_firestore, firebase_messaging és local_auth bevezetése későbbi prioritás. A belső értesítési központ, költségkeret-számítás, ismétlődés, előrejelzés, szimuláció és szabályalapú tanácsadás saját üzleti logikával készül.

## 9. Bevezetési és ellenőrzési stratégia

A csomagokat a tényleges felhasználásukhoz igazodva, kisebb csoportokban telepítjük. Ellenőrizendő az SDK- és platformkompatibilitás, a függőségfeloldás, a licenc, az ismert biztonsági problémák és a karbantartottság. Minden érintett blokk után statikus elemzés, teszt és szükség szerint Android build/futtatás következik. A pubspec.lock verziókezelendő. A tényleges csomagverziókat és ellenőrzési eredményeket a fejlesztési naplóban rögzítjük.

## 10. Dokumentációs kiindulópontok

Az alábbi hivatalos dokumentációs címek további ellenőrzéshez szolgálnak; ebben a dokumentációs lépésben nem történt teljes körű forrás-, verzió- vagy licencellenőrzés.

- Flutter architecture: https://docs.flutter.dev/app-architecture
- Riverpod: https://riverpod.dev/
- GoRouter: https://pub.dev/packages/go_router
- Firebase Authentication: https://firebase.google.com/docs/auth/flutter/start
- Drift: https://drift.simonbinder.eu/

## 11. Korlátozások

A választások kvalitatív szakmai értékelésen alapulnak, nem összehasonlító benchmarkon. Az új csomagok telepítése és kompatibilitási ellenőrzése még nem történt meg. A Firebase projekt, a felhőszinkronizáció és az adatbázis-titkosítás nem tekinthető megvalósítottnak. A másodlagos csomagok bevezetése a rendelkezésre álló idő és a funkciók prioritása alapján történik.
