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

### Felmerült problémák

Az eddigi inicializálási lépések során nem merült fel
a munkát akadályozó probléma.

### Állapot

A projekt inicializálása folyamatban van.
A mobilalkalmazás forráskódjának létrehozása még nem
kezdődött meg.