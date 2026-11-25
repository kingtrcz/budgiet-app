# Budgiet – Flutter-projekt inicializálása

## 1. A dokumentum célja

A dokumentum a Budgiet mobilalkalmazás Flutter-projektjének
létrehozását, kezdeti konfigurációját, platformspecifikus
beállításait és az inicializálás során végzett
ellenőrzéseket rögzíti.

Inicializálás dátuma: 2026.11.25.

## 2. Inicializálási paraméterek

| Tulajdonság | Érték |
|---|---|
| Alkalmazás neve | Budgiet |
| Flutter-projekt neve | budgiet |
| Projektkönyvtár | app/ |
| Szervezeti azonosító | com.budgiet |
| Alkalmazásazonosító | com.budgiet.budgiet |
| Projektsablon | Application |
| Célplatformok | Android, iOS |
| Android natív nyelv | Kotlin |
| iOS natív nyelv | Swift |
| Elsődleges programozási nyelv | Dart |
| Flutter SDK | 3.50.1 |
| Dart SDK | 3.14.0 |

## 3. Projektgenerálás

A Flutter-projekt a repository gyökérkönyvtárából
az alábbi PowerShell-paranccsal került létrehozásra:

```powershell
flutter create `
    --project-name budgiet `
    --org com.budgiet `
    --description "Personal finance management mobile application." `
    --template app `
    --platforms android,ios `
    --android-language kotlin `
    --ios-language swift `
    app
```

A projektgenerálás sikeresen megtörtént.
A Flutter 75 fájl létrehozását jelentette,
és feloldotta a projekt kezdeti függőségeit.

A generálás során az ios-language paraméterre
elavulási figyelmeztetés érkezett.
A használt Flutter-verzió minden esetben Swift
nyelvet alkalmaz az iOS-specifikus kódhoz.

A figyelmeztetés nem akadályozta a projektgenerálást.

## 4. Könyvtárstruktúra

```text
Budgiet/
├── app/
│   ├── android/
│   ├── ios/
│   ├── lib/
│   │   └── main.dart
│   ├── test/
│   │   └── widget_test.dart
│   ├── .gitignore
│   ├── .metadata
│   ├── analysis_options.yaml
│   ├── pubspec.yaml
│   ├── pubspec.lock
│   └── README.md
├── design/
├── docs/
├── .gitignore
└── README.md
```

A fenti struktúra a főbb verziókezelésre szánt
könyvtárakat és állományokat mutatja.

Az alkalmazáskönyvtár a közös Budgiet Git repository
része. Külön beágyazott repository nem jött létre.

## 5. Projektkonfiguráció

| Tulajdonság | Érték |
|---|---|
| Projekt neve | budgiet |
| Projekt leírása | Personal finance management mobile application. |
| Kezdeti verzió | 1.0.0 |
| Buildszám | 1 |
| Dart SDK-követelmény | ^3.14.0 |
| Pub.dev publikálás | Letiltva |
| Material Design ikonok | Engedélyezve |

A projekt kezdeti konfigurációja a Flutter által
generált alapértelmezett beállításokon alapul.

## 6. Függőségek

### 6.1. Futásidejű függőségek

| Csomag | Verziókövetelmény | Feloldott verzió |
|---|---|---|
| flutter | SDK | SDK része |
| material_ui | ^1.1.0 | 1.11.1 |
| cupertino_icons | ^1.0.8 | 1.0.9 |

### 6.2. Fejlesztési függőségek

| Csomag | Verziókövetelmény | Feloldott verzió |
|---|---|---|
| flutter_test | SDK | SDK része |
| flutter_lints | ^6.0.0 | 6.0.0 |

A függőségek ellenőrzése a flutter pub deps
--style=compact paranccsal történt.

A teljes feloldott függőségi struktúrát és
a csomagverziókat a pubspec.lock állomány rögzíti.

Az inicializálás során további alkalmazásspecifikus
függőségek nem kerültek telepítésre.

## 7. Statikus kódelemzési konfiguráció

A projekt a flutter_lints csomag ajánlott
szabálykészletét használja.

Az analysis_options.yaml állomány tartalma alapján
a build, android és ios könyvtárak kizárásra kerülnek
a Dart statikus kódelemzéséből.

Az inicializálás során egyedi lint szabályok
nem kerültek bevezetésre.

## 8. Android-konfiguráció

### 8.1. Buildrendszer

| Tulajdonság | Érték |
|---|---|
| Buildrendszer | Gradle |
| Konfigurációs nyelv | Kotlin DSL |
| Gradle | 9.5.0 |
| Android Gradle Plugin | 9.3.1 |
| Deklarált Kotlin pluginverzió | 2.4.20 |
| Java source compatibility | 17 |
| Java target compatibility | 17 |
| Kotlin JVM target | 17 |
| AndroidX | Engedélyezve |
| Gradle maximális heapméret | 8 GB |

### 8.2. SDK-konfiguráció

| Paraméter | Érték |
|---|---|
| compileSdk | 36 |
| minSdk | 24 |
| targetSdk | 36 |
| ndkVersion | 28.2.13676358 |

Az SDK- és NDK-verziókat a projekt a Flutter
Gradle plugin konfigurációjából örökli.

A számszerű értékek ellenőrzése a telepített
Flutter SDK FlutterExtension.kt állománya
alapján történt.

A minSdk értéke Android 7.0 rendszernek,
a compileSdk és targetSdk értéke Android 16
rendszernek felel meg.

A tényleges platformkompatibilitás igazolása
a későbbi tesztelési szakasz feladata.

### 8.3. Alkalmazáskonfiguráció

| Tulajdonság | Érték |
|---|---|
| Namespace | com.budgiet.budgiet |
| Application ID | com.budgiet.budgiet |
| Megjelenítési név | budgiet |
| Fő Activity | MainActivity |
| Launch mode | singleTop |
| Flutter embedding | 2 |
| Hardveres gyorsítás | Engedélyezve |
| Indítóikon | Generált Flutter-ikon |

A fő Android manifest nem tartalmaz explicit
uses-permission deklarációkat.

### 8.4. Gradle Wrapper

Az alábbi állományok rendelkezésre állnak:

- gradlew
- gradlew.bat
- gradle-wrapper.jar
- gradle-wrapper.properties

A Flutter által generált Android-specifikus
.gitignore kizárja a Wrapper futtatóállományait
és a gradle-wrapper.jar fájlt.

A gradle-wrapper.properties verziókezelésre
szánt állomány.

A tiszta Git-klónból történő reprodukálható
buildelés ellenőrzése későbbi feladat.

### 8.5. Alkalmazásaláírás

A generált konfiguráció a release build esetében
ideiglenesen a debug aláírást alkalmazza.

A végleges release aláírás kialakítása
a kiadás előkészítésének része.

A keystore állományokat és a key.properties
konfigurációs fájlt a verziókezelési szabályok
kizárják.

## 9. iOS-konfiguráció

| Tulajdonság | Érték |
|---|---|
| Megjelenítési név | Budgiet |
| Bundle name | budgiet |
| Bundle identifier | com.budgiet.budgiet |
| Minimális iOS-verzió | 15.0 |
| Swift nyelvi verzióbeállítás | 5.0 |
| Tesztcsomag azonosítója | com.budgiet.budgiet.RunnerTests |
| Launch storyboard | LaunchScreen |
| Main storyboard | Main |
| Álló tájolás | Engedélyezve |
| Fekvő tájolás | Engedélyezve |
| Több egyidejű scene | Letiltva |

Az iOS-konfiguráció ellenőrzése a generált
Info.plist és project.pbxproj állományok
vizsgálatával történt.

Az iOS-alkalmazás fordítása és futtatása
a Windows-alapú fejlesztői környezet miatt
nem került ellenőrzésre.

## 10. Generált alapalkalmazás

A Flutter egy számláló demonstrációs
alkalmazást hozott létre.

A főbb forráskódelemek:

- main(): az alkalmazás belépési pontja.
- MyApp: gyökérkomponens és témakonfiguráció.
- MyHomePage: állapottal rendelkező kezdőképernyő.
- _MyHomePageState: lokális állapot kezelése.
- _incrementCounter(): a számláló növelése.

Az alkalmazás lokális állapotkezelése
a StatefulWidget és setState használatán alapul.

A generált alapalkalmazás változatlan formában
kerül megőrzésre az első működési ellenőrzéshez.

## 11. Generált tesztállomány

A test/widget_test.dart egy automatizált
widget smoke tesztet tartalmaz.

A teszt ellenőrzi:

- Az alkalmazás widgetfájának felépítését.
- A számláló kezdeti, nulla értékét.
- A plusz gomb megnyomásának hatását.
- A számláló egyre növelt értékének megjelenését.

A tesztállomány tartalma ellenőrzésre került.
A teszt futtatása a következő fejlesztési
szakaszban történik.

## 12. Verziókezelési konfiguráció

A Flutter által generált .gitignore szabályok
működését a git check-ignore paranccsal
ellenőriztük.

Igazoltan kizárt állományok és könyvtárak:

- .dart_tool/
- .idea/
- budgiet.iml

A pubspec.yaml, pubspec.lock, forráskód,
tesztállományok és a releváns platformkonfigurációk
verziókezelésre szánt állományok.

## 13. Felmerült problémák és figyelmeztetések

### DEV-INIT-001 – Elavult Flutter-paraméter

- Típus: figyelmeztetés.
- Érintett paraméter: --ios-language swift.
- Ok: a használt Flutter-verzióban az iOS
  natív forráskódja minden esetben Swift nyelvű.
- Hatás: a paraméternek nincs hatása a generálásra.
- Intézkedés: a későbbi projektgenerálások során
  a paraméter elhagyható.
- Státusz: kivizsgálva, beavatkozást nem igényel.

## 14. Összegzés

A Flutter-projekt inicializálása sikeresen megtörtént.

A generált projektstruktúra, függőségek,
platformkonfigurációk, forrásállományok,
tesztállományok és verziókezelési kizárások
ellenőrzésre kerültek.

Az alkalmazás tényleges fordíthatóságának,
futtathatóságának és a generált teszt sikerességének
igazolása a következő fejlesztési szakasz feladata.