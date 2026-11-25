# Budgiet – Alapalkalmazás ellenőrzése

## 1. A dokumentum célja

A dokumentum a Budgiet mobilalkalmazás generált
Flutter-alapalkalmazásának ellenőrzését, a végrehajtott
teszteseteket, azok eredményeit és a tesztelés során
felmerült problémákat rögzíti.

Az ellenőrzés célja egy működőképes, verziókezelt
technikai kiindulási állapot (baseline) igazolása
az alkalmazásspecifikus fejlesztés megkezdése előtt.

Tesztelés dátuma: 2026.11.25.

## 2. Tesztelési környezet

| Tulajdonság | Érték |
|---|---|
| Operációs rendszer | Windows 11 26H2 |
| Flutter SDK | 3.50.1 |
| Dart SDK | 3.14.0 |
| Android Gradle Plugin | 9.3.1 |
| Gradle | 9.5.0 |
| ADB | 1.0.41 |
| Teszteszköz | Budgiet_Test_Pixel7_API36 |
| Eszközazonosító | emulator-5554 |
| Android-verzió | Android 16 |
| API-szint | 36 |
| Processzorarchitektúra | x86_64 |
| Képernyőfelbontás | 1080 × 2400 pixel |
| Buildtípus | Debug |
| Ellenőrzött Git-commit | 8316a31 |

A fejlesztői környezet részletes konfigurációját
a development-environment.md dokumentum tartalmazza.

## 3. Tesztelési módszerek

Az ellenőrzés során alkalmazott módszerek:

- Statikus kódelemzés.
- Automatizált widget tesztelés.
- Android buildellenőrzés.
- Emulátoros telepítési és futtatási ellenőrzés.
- Manuális funkcionális tesztelés.
- Fejlesztői újratöltési mechanizmusok ellenőrzése.
- Tiszta Git-klónból történő buildellenőrzés.

## 4. Tesztesetek

### BASE-001 – Statikus kódelemzés

Cél:
A generált Dart-forráskód statikus ellenőrzése.

Végrehajtott parancs:

```powershell
flutter analyze
```

Elvárt eredmény:
A kódelemzés nem jelez problémát.

Tényleges eredmény:

```text
Analyzing app...
No issues found! (ran in 41.6s)
```

Futási idő: 41,6 másodperc.

Státusz: PASS.

### BASE-002 – Automatizált widget teszt

Cél:
A generált számlálóalkalmazás alapvető
widgetműködésének ellenőrzése.

Tesztállomány:
test/widget_test.dart

Teszteset:
Counter increments smoke test

Végrehajtott parancs:

```powershell
flutter test --reporter expanded
```

Elvárt eredmény:

- Az alkalmazás widgetfája felépül.
- A számláló kezdeti értéke 0.
- A plusz gomb megnyomása után az érték 1.
- A korábbi érték eltűnik a felületről.

Tényleges eredmény:

```text
00:00 +0: Counter increments smoke test
00:00 +1: All tests passed!
```

Sikeres tesztek száma: 1.
Sikertelen tesztek száma: 0.

Státusz: PASS.

### BASE-003 – Android debug build

Cél:
A Flutter-alkalmazás Android-platformra történő
fordíthatóságának ellenőrzése.

Végrehajtott parancs:

```powershell
flutter build apk --debug
```

Elvárt eredmény:
A Gradle build sikeresen befejeződik,
és létrejön a debug APK.

Tényleges eredmény:

```text
Running Gradle task 'assembleDebug'... 102,2s
Built build\app\outputs\flutter-apk\app-debug.apk
```

| Tulajdonság | Érték |
|---|---|
| Buildidő | 102,2 másodperc |
| APK fájlneve | app-debug.apk |
| APK mérete | 158 002 808 bájt |
| APK mérete MiB-ban | 150,68 MiB |
| Fájl módosítási időpontja | 2026.11.25. 15:26:20 |

Státusz: PASS.

### BASE-004 – Telepítés és futtatás

Cél:
Az Android-alkalmazás telepíthetőségének
és emulátoros futtathatóságának ellenőrzése.

Végrehajtott parancs:

```powershell
flutter run -d emulator-5554
```

Elvárt eredmény:

- Az APK telepítése sikeres.
- A Flutter-alkalmazás elindul.
- A demonstrációs felhasználói felület megjelenik.
- A számláló kezdeti értéke 0.

Az első futtatási kísérlet során a build
29,8 másodperc, a telepítés 6,3 másodperc
alatt fejeződött be.

Az alkalmazás felhasználói felülete kezdetben
nem jelent meg, az emulátor fekete képernyőt
mutatott.

A hibajelenség az emulátor képernyőjének
felébresztését és feloldását követően megszűnt.

Az alkalmazás ezt követően az alapértelmezett
renderelési konfigurációval is sikeresen elindult.

Kapcsolódó hibajegy: DEV-RUN-001.

Vizuális bizonyíték:

![Az alapalkalmazás kezdeti állapota](../screenshots/baseline/baseline-initial.png)

Státusz: PASS – hibajelenség elhárítása után.

### BASE-005 – Manuális funkcionális teszt

Cél:
A számláló működésének ellenőrzése
közvetlen felhasználói interakcióval.

| Lépés | Művelet | Elvárt érték | Tényleges érték |
|---|---|---|---|
| 1 | Kezdeti állapot | 0 | 0 |
| 2 | Plusz gomb megnyomása | 1 | 1 |
| 3 | Plusz gomb megnyomása | 2 | 2 |
| 4 | Plusz gomb megnyomása | 3 | 3 |
| 5 | Plusz gomb megnyomása | 4 | 4 |
| 6 | Plusz gomb megnyomása | 5 | 5 |

Vizuális bizonyíték:

![A számláló öt gombnyomás után](../screenshots/baseline/baseline-counter.png)

Státusz: PASS.

### BASE-006 – Hot reload ellenőrzése

Cél:
A Flutter újratöltési mechanizmusának
és a lokális alkalmazásállapot megőrzésének
ellenőrzése.

Kezdeti számlálóérték: 5.

Végrehajtás:
A flutter run munkamenetben az r billentyű
megnyomása.

Elvárt eredmény:
A számláló értéke változatlanul 5.

Tényleges terminálkimenet:

```text
Performing hot reload...
Reloaded 0 libraries in 255ms
(compile: 19 ms, reload: 0 ms, reassemble: 80 ms).
```

Tényleges számlálóérték: 5.

Futási idő: 255 ms.

A teszt során forráskód-módosítás nem történt,
ezért a művelet nem töltött újra módosított
Dart-könyvtárakat.

A teszt az újratöltési mechanizmust és az
állapotmegőrzést ellenőrizte, nem egy konkrét
forráskódváltozás érvényesülését.

Státusz: PASS.

### BASE-007 – Hot restart ellenőrzése

Cél:
A Dart-alkalmazás újraindításának és
a lokális állapot újrainicializálásának
ellenőrzése.

Kezdeti számlálóérték: 5.

Végrehajtás:
A flutter run munkamenetben az R billentyű
megnyomása.

Elvárt eredmény:
A számláló értéke visszaáll 0-ra.

Tényleges terminálkimenet:

```text
Performing hot restart...
Restarted application in 2 084ms.
```

Tényleges számlálóérték: 0.

Futási idő: 2084 ms.

Státusz: PASS.

### BASE-008 – Tiszta Git-klón ellenőrzése

Cél:
Annak igazolása, hogy a verziókezelt projekt
egy új munkakönyvtárban is helyreállítható
és Android-platformra fordítható.

Repository:
https://github.com/kingtrcz/budgiet-app.git

Branch: main.

Commit: 8316a31.

Tesztkönyvtár:
C:\Projects\Budgiet_Baseline_Verification

Végrehajtott parancsok:

```powershell
git clone https://github.com/kingtrcz/budgiet-app.git Budgiet_Baseline_Verification

cd Budgiet_Baseline_Verification

git status
git log -1 --oneline

cd app

flutter pub get
flutter analyze
flutter test --reporter expanded
flutter build apk --debug
```

Tényleges eredmények:

| Ellenőrzés | Eredmény |
|---|---|
| Repository klónozása | Sikeres |
| Git-objektumok száma | 130 |
| Letöltött adatmennyiség | 8,06 MiB |
| Klónozás utáni munkakönyvtár | Tiszta |
| Commitazonosság | Igazolt |
| Függőségek helyreállítása | Sikeres |
| Statikus kódelemzés | Nincs probléma |
| Kódelemzés futási ideje | 3,1 másodperc |
| Widget teszt | 1/1 sikeres |
| Android debug build | Sikeres |
| Buildidő | 39,4 másodperc |

A Flutter által generált verziókezelési
kizárások nem akadályozták a buildfolyamatot.

A függőségek helyreállítása során négy csomaghoz
érkezett újabb verzió elérhetőségére vonatkozó
tájékoztatás. A meglévő függőségek feloldása
sikeres volt, ezért frissítés nem történt.

Státusz: PASS.

## 5. Hibajegyek

### DEV-ENV-001 – ADB elérhetősége

Hibajelenség:
Az adb parancs nem volt közvetlenül futtatható
az aktuális PowerShell-munkamenetben.

Kiváltó ok:
A Windows felhasználói PATH változója
tartalmazta az Android platform-tools
könyvtárát, de az aktuális munkamenet
környezeti változója nem.

Diagnosztikai intézkedés:
Az ADB közvetlen elérési útvonallal történő
futtatása és a PATH változók összehasonlítása.

Megoldás:

```powershell
$env:Path += ";$env:LOCALAPPDATA\Android\sdk\platform-tools"
adb --version
```

Eredmény:
Az ADB közvetlen futtathatósága helyreállt.

Státusz:
Megoldva az aktuális munkamenetben.

A fejlesztői környezet teljes újraindítása
utáni PATH-öröklődés külön nem került
ellenőrzésre.

### DEV-RUN-001 – Fekete emulátorképernyő

Hibajelenség:
Az Android emulátor fekete képernyőt mutatott,
annak ellenére, hogy az alkalmazás buildelése
és telepítése sikeresen megtörtént.

Diagnosztikai intézkedések:

1. Az alkalmazás indítása alapértelmezett
   renderelési konfigurációval.
2. Diagnosztikai indítás az Impeller
   renderelőmotor kikapcsolásával.
3. ADB-kapcsolat ellenőrzése.
4. Android rendszerindítás állapotának
   ellenőrzése.
5. A képernyő felébresztése és feloldása.

Az Impeller kikapcsolása nem szüntette meg
a hibajelenséget. A Flutter emellett
elavulási figyelmeztetést adott a
--no-enable-impeller paraméter használatára.

Rendszerállapot ellenőrzése:

```text
sys.boot_completed: 1
init.svc.bootanim: stopped
```

A hibajelenséget megszüntető parancsok:

```powershell
adb -s emulator-5554 shell input keyevent KEYCODE_WAKEUP
adb -s emulator-5554 shell wm dismiss-keyguard
```

Valószínű kiváltó ok:
Az emulált készülék alvó vagy zárolt állapota.

A két parancs együttes végrehajtása miatt
a pontos kiváltó ok nem különíthető el.

Eredmény:
A felhasználói felület megjelent,
és az alkalmazás működőképessé vált.

Forráskód-módosítás: nem történt.
Platformkonfiguráció módosítása: nem történt.
Emulátoradatok törlése: nem történt.

Az alkalmazás végső ellenőrzése az
alapértelmezett renderelési konfigurációval
történt.

Státusz: lezárva, a hibajelenség megszűnt.

## 6. Összesített teszteredmények

| Azonosító | Teszteset | Eredmény |
|---|---|---|
| BASE-001 | Statikus kódelemzés | PASS |
| BASE-002 | Automatizált widget teszt | PASS |
| BASE-003 | Android debug build | PASS |
| BASE-004 | Telepítés és futtatás | PASS – javítás után |
| BASE-005 | Manuális funkcionális teszt | PASS |
| BASE-006 | Hot reload | PASS |
| BASE-007 | Hot restart | PASS |
| BASE-008 | Tiszta Git-klón ellenőrzése | PASS |

Tervezett tesztesetek száma: 8.
Végül sikeres tesztesetek száma: 8.
Sikertelen végállapotú tesztesetek száma: 0.
Végső sikerességi arány: 100%.

## 7. Az ellenőrzés korlátai

A tesztelés a generált Flutter-alapalkalmazásra
vonatkozik, nem a Budgiet későbbi
alkalmazásspecifikus funkcióira.

Az Android-alkalmazás ellenőrzése egyetlen
Android 16 alapú emulált eszközön történt.

Fizikai Android-eszközön történő tesztelés,
korábbi Android-verziók ellenőrzése és
iOS-platformon történő futtatás nem történt.

A tiszta Git-klón ellenőrzése ugyanazon
fejlesztői számítógépen történt, a meglévő
SDK-k és globális gyorsítótárak használatával.

A teszt a forráskódból történő újbóli
buildelhetőséget igazolja, nem a létrejövő
bináris állományok bitazonosságát.

A rögzített futási idők tájékoztató jellegűek,
nem kontrollált teljesítménymérések eredményei.

A tesztelés nem tartalmazott release buildet,
biztonsági tesztelést vagy teljesítménytesztelést.

## 8. Következtetés

A generált Flutter-alapalkalmazás statikus
kódelemzése, automatizált widget tesztje,
Android-buildje, emulátoros futtatása és
manuális funkcionális tesztje sikeresen
teljesült.

A fejlesztői újratöltési mechanizmusok
megfelelően működtek.

A verziókezelt projekt tiszta Git-klónból
történő újbóli előállíthatósága a vizsgált
fejlesztői környezetben igazolt.

A tesztelt alapalkalmazás megfelelő technikai
kiindulási állapotot biztosít a Budgiet
alkalmazásspecifikus fejlesztéséhez.