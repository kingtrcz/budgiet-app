# Budgiet – Fejlesztői környezet

## 1. A dokumentum célja

A dokumentum a Budgiet mobilalkalmazás fejlesztéséhez
alkalmazott fejlesztői környezetet, eszközverziókat,
konfigurációkat és platformkorlátokat rögzíti.

Ellenőrzés dátuma: 2026.11.25.

## 2. Operációs rendszer

| Tulajdonság | Érték |
|---|---|
| Operációs rendszer | Windows 11 |
| Verzió | 26H2 |
| Rendszer build | 10.0.26300.10075 |
| Parancssori környezet | PowerShell |
| Területi beállítás | hu-HU |

## 3. Flutter és Dart

| Tulajdonság | Érték |
|---|---|
| Flutter SDK | 3.50.1 |
| Release channel | stable |
| Framework revision | ae9b586f34 |
| Engine revision | 4d35714800 |
| Dart SDK | 3.14.0 |
| Dart DevTools | 2.61.0 |

A fejlesztés a Flutter stabil kiadási csatornáján
elérhető SDK-verzióval történik.

A Dart SDK a Flutter SDK részeként áll rendelkezésre,
így külön telepítése nem szükséges.

## 4. Fejlesztői eszközök

| Eszköz | Verzió |
|---|---|
| Visual Studio Code | 1.147.0 |
| VS Code architektúra | x64 |
| Flutter bővítmény | 3.146.0 |
| Dart bővítmény | 3.146.0 |
| Android Studio | Rabbit 2 – 2026.2.2 Patch 2 |
| Android Studio build | AI-262.10968.63.2622.16975389 |
| Git | 2.50.0.windows.1 |

A forráskód szerkesztésének elsődleges eszköze
a Visual Studio Code.

Az Android Studio az Android SDK, a virtuális
Android-eszközök és a kapcsolódó fejlesztői eszközök
kezelését támogatja.

## 5. Android fejlesztői környezet

| Tulajdonság | Érték |
|---|---|
| Android SDK (doctor által jelzett verzió) | 36.0.0 |
| SDK Platform | android-37.0 |
| Android Build Tools | 36.0.0 |
| Android Emulator | 37.3.10.0 |
| Java Runtime | OpenJDK 25.0.4 |
| JDK forrása | Android Studio bundled JDK |
| ADB verzió | 1.0.41 |
| Platform Tools verzió | 37.0.3-16887417 |
| Android SDK licencek | Elfogadva |

A Flutter az Android Studio telepítéséhez tartozó
JDK-t használja.

A Java és a Gradle tényleges kompatibilitásának
ellenőrzése az első alkalmazásbuild során történik.

## 6. Elsődleges virtuális teszteszköz

| Tulajdonság | Érték |
|---|---|
| AVD neve | Budgiet_Test_Pixel7_API36 |
| Eszközprofil | Pixel 7 |
| Rendszer által jelentett modell | sdk_gphone64_x86_64 |
| Operációs rendszer | Android 16 |
| API-szint | 36 |
| CPU architektúra | x86_64 |
| Képernyőfelbontás | 1080 x 2400 px |
| Képernyősűrűség | 420 dpi |

Az elsődleges virtuális teszteszköz a fejlesztés
során az alkalmazás futtatására, hibakeresésére
és funkcionális ellenőrzésére szolgál.

### 6.1. Másodlagos virtuális teszteszköz

- AVD neve: Medium_Phone_API_37.0
- Gyártó: Generic
- Tervezett felhasználás: kompatibilitási tesztelés

A másodlagos eszköz rendelkezésre állását ellenőriztük,
azonban annak futtatása és részletes műszaki
ellenőrzése még nem történt meg.

## 7. Környezeti konfiguráció

A Flutter SDK bin könyvtára elérhető a PATH
környezeti változón keresztül.

Az Android SDK platform-tools könyvtára hozzáadásra
került a felhasználói PATH változóhoz, biztosítva
az ADB közvetlen parancssori használatát.

## 8. Platformkorlátok

Az alkalmazás célplatformjai az Android és az iOS.

A Windows-alapú fejlesztői környezet lehetővé teszi
a közös Flutter/Dart forráskód fejlesztését és
a platformfüggetlen tesztek futtatását.

A natív iOS-alkalmazás fordításához, az iOS-szimulátor
futtatásához és a platformfüggő teszteléshez macOS
és Xcode szükséges.

A jelenlegi fejlesztői környezetben az Android
az elsődleges futtatási és tesztelési platform.

## 9. Diagnosztikai ellenőrzések

| Ellenőrzés | Eredmény |
|---|---|
| Flutter SDK elérhetősége | Sikeres |
| Dart SDK elérhetősége | Sikeres |
| Flutter release channel | stable |
| Flutter Doctor | No issues found |
| Android SDK konfiguráció | Sikeres |
| Android SDK licencek | Elfogadva |
| Java-környezet felismerése | Sikeres |
| VS Code bővítmények ellenőrzése | Sikeres |
| Android-emulátor indítása | Sikeres |
| Flutter eszközfelismerés | Sikeres |
| ADB elérhetősége | Sikeres |
| ADB eszközkommunikáció | Sikeres |
| Hálózati erőforrások elérhetősége | Sikeres |

## 10. Felmerült problémák

### DEV-ENV-001 – ADB parancs elérhetősége

- Hiba: az adb parancs nem volt felismerhető.
- Ok: a platform-tools könyvtár nem volt elérhető
  az aktuális PATH környezeti változón keresztül.
- Diagnosztika: az ADB teljes elérési úttal működött.
- Megoldás: a platform-tools könyvtár hozzáadása
  a felhasználói PATH környezeti változóhoz.
- Ellenőrzés: where.exe adb, adb --version,
  adb devices -l és eszközparaméter-lekérdezések.
- Státusz: megoldva.

## 11. Összegzés

A fejlesztői környezet diagnosztikai ellenőrzése
sikeresen megtörtént.

A meglévő fejlesztői eszközök újratelepítése vagy
verziófrissítése nem vált szükségessé.

Az alkalmazás tényleges fordíthatóságának és
futtathatóságának ellenőrzése a Flutter-projekt
inicializálását követően történik.