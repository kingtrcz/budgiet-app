# ADR-003 – Adatbázis-tervezés

Dátum: 2026.11.25. | Állapot: elfogadásra javasolt logikai terv.

## Kontextus

Offline pénzügyi műveletek, több számla és deviza, visszakövethetőség, rendszeres események és virtuális foglalások. A korábbi ADR-001 és ADR-002 technológiai keretei érvényesek.

## Alternatívák

- Egyetlen tranzakciótábla forrás- és célszámlával: egyszerűbb, de eltérő egyenleghatások és devizák kezelése nehézkesebb.
- Esemény és külön egyenleghatások: rugalmasabb, atomikus írást és összetett validációt igényel.
- Teljes kettős könyvvitel: nagyobb számviteli komplexitás, nem szükséges a jelenlegi célhoz.
- Tárolt egyenleg: gyors olvasás, de redundancia és eltérés kockázata. Számított egyenleg: egyetlen adatforrás, lekérdezési teljesítmény mérendő.

## Döntés

Esemény + előjeles egyenleghatások, számított egyenlegek, INTEGER minor units, decimális TEXT árfolyam, half-up, UUID, relációs kulcsok, per-user SQLite, atomikus műveletek, logikai törlés és teljes revízió, történeti konfigurációs pillanatképek. 23 célentitás, ebből 2 opcionális. Nem teljes kettős könyvvitel.

## Következmények

Összetettebb domain-validáció, több join, tranzakciós határok és indexek szükségesek. Történeti JSON formátum verziózandó. Archiváláskor aktív szabály és foglalás ellenőrzése. A devizás visszatérítés, történeti keretértékelés, lezárt célérték és offline biztonság nyitott; részletes döntés az érintett modul előtt. A fizikai séma, migráció, teljesítmény és tesztek még nem igazoltak.

Kapcsolódó: [adatmodell](../database/data-model.md), [ERD](../database/erd.md).
