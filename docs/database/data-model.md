# Budgiet – logikai adatmodell

Dátum: 2026.11.25. | Állapot: tervezett, nem implementált.

## Alapelvek

SQLite + Drift; felhasználónként külön adatbázis. A 23 célentitásból kettő opcionális (simulation_*). A táblák fokozatosan kerülnek bevezetésre. A 3NF cél, a történeti JSON-pillanatképek tudatos kivételek. UUID v4 az id mezőkben; user_id a Firebase UID, code természetes kulcs. INTEGER pénzösszeg a pénznem minor unit egységében, nem lebegőpontos. UTC időpontok egész Unix milliszekundumban; naptári dátumok ISO YYYY-MM-DD szövegként. A ? nullázható mezőt jelöl, minden más NOT NULL. Boolean: 0/1. A két PK mező a budget_categories táblában összetett kulcs. A pénznemkód és minor_units történeti használat után nem módosítható szabadon.

## Adatszótár

### user_profile

| Mező | Típus | Nullázható | Kulcs / hivatkozás |
|---|---|---|---|
| user_id | TEXT | nem | PK |
| display_name | TEXT | igen | – |
| created_at | INTEGER | nem | – |
| updated_at | INTEGER | nem | – |

### user_settings

| Mező | Típus | Nullázható | Kulcs / hivatkozás |
|---|---|---|---|
| user_id | TEXT | nem | PK FK:user_profile.user_id |
| default_currency_code | TEXT | nem | FK:currencies.code |
| onboarding_completed | INTEGER | nem | – |
| notifications_enabled | INTEGER | nem | – |
| created_at | INTEGER | nem | – |
| updated_at | INTEGER | nem | – |

### currencies

| Mező | Típus | Nullázható | Kulcs / hivatkozás |
|---|---|---|---|
| code | TEXT | nem | PK |
| name | TEXT | nem | – |
| symbol | TEXT | nem | – |
| minor_units | INTEGER | nem | – |
| is_active | INTEGER | nem | – |

### exchange_rates

| Mező | Típus | Nullázható | Kulcs / hivatkozás |
|---|---|---|---|
| id | TEXT | nem | PK |
| base_currency_code | TEXT | nem | FK:currencies.code |
| quote_currency_code | TEXT | nem | FK:currencies.code |
| rate | TEXT | nem | – |
| effective_at | INTEGER | nem | – |
| source | TEXT | nem | – |
| created_at | INTEGER | nem | – |

### accounts

| Mező | Típus | Nullázható | Kulcs / hivatkozás |
|---|---|---|---|
| id | TEXT | nem | PK |
| name | TEXT | nem | – |
| type | TEXT | nem | – |
| currency_code | TEXT | nem | FK:currencies.code |
| opening_balance_minor | INTEGER | nem | – |
| credit_limit_minor | INTEGER | igen | – |
| color | TEXT | igen | – |
| icon | TEXT | igen | – |
| sort_order | INTEGER | nem | – |
| created_at | INTEGER | nem | – |
| updated_at | INTEGER | nem | – |
| archived_at | INTEGER | igen | – |

### categories

| Mező | Típus | Nullázható | Kulcs / hivatkozás |
|---|---|---|---|
| id | TEXT | nem | PK |
| parent_id | TEXT | igen | FK:categories.id |
| name | TEXT | nem | – |
| type | TEXT | nem | – |
| icon | TEXT | igen | – |
| color | TEXT | igen | – |
| sort_order | INTEGER | nem | – |
| created_at | INTEGER | nem | – |
| updated_at | INTEGER | nem | – |
| archived_at | INTEGER | igen | – |

### transactions

| Mező | Típus | Nullázható | Kulcs / hivatkozás |
|---|---|---|---|
| id | TEXT | nem | PK |
| type | TEXT | nem | – |
| status | TEXT | nem | – |
| description | TEXT | nem | – |
| note | TEXT | igen | – |
| transaction_date | TEXT | nem | – |
| original_amount_minor | INTEGER | nem | – |
| original_currency_code | TEXT | nem | FK:currencies.code |
| refund_of_id | TEXT | igen | FK:transactions.id |
| created_at | INTEGER | nem | – |
| updated_at | INTEGER | nem | – |
| deleted_at | INTEGER | igen | – |

### transaction_entries

| Mező | Típus | Nullázható | Kulcs / hivatkozás |
|---|---|---|---|
| id | TEXT | nem | PK |
| transaction_id | TEXT | nem | FK:transactions.id |
| account_id | TEXT | nem | FK:accounts.id |
| amount_minor | INTEGER | nem | – |
| exchange_rate | TEXT | igen | – |

### transaction_categories

| Mező | Típus | Nullázható | Kulcs / hivatkozás |
|---|---|---|---|
| id | TEXT | nem | PK |
| transaction_id | TEXT | nem | FK:transactions.id |
| category_id | TEXT | nem | FK:categories.id |
| amount_minor | INTEGER | nem | – |

### transaction_revisions

| Mező | Típus | Nullázható | Kulcs / hivatkozás |
|---|---|---|---|
| id | TEXT | nem | PK |
| transaction_id | TEXT | nem | FK:transactions.id |
| revision_number | INTEGER | nem | – |
| action | TEXT | nem | – |
| previous_data | TEXT | nem | – |
| created_at | INTEGER | nem | – |

### recurring_rules

| Mező | Típus | Nullázható | Kulcs / hivatkozás |
|---|---|---|---|
| id | TEXT | nem | PK |
| name | TEXT | nem | – |
| transaction_type | TEXT | nem | – |
| account_id | TEXT | nem | FK:accounts.id |
| target_account_id | TEXT | igen | FK:accounts.id |
| category_id | TEXT | igen | FK:categories.id |
| amount_minor | INTEGER | nem | – |
| currency_code | TEXT | nem | FK:currencies.code |
| amount_type | TEXT | nem | – |
| frequency | TEXT | nem | – |
| interval | INTEGER | nem | – |
| start_date | TEXT | nem | – |
| end_date | TEXT | igen | – |
| anchor_day | INTEGER | igen | – |
| status | TEXT | nem | – |
| created_at | INTEGER | nem | – |
| updated_at | INTEGER | nem | – |

### recurring_occurrences

| Mező | Típus | Nullázható | Kulcs / hivatkozás |
|---|---|---|---|
| id | TEXT | nem | PK |
| rule_id | TEXT | nem | FK:recurring_rules.id |
| due_date | TEXT | nem | – |
| expected_amount_minor | INTEGER | nem | – |
| currency_code | TEXT | nem | FK:currencies.code |
| rule_snapshot | TEXT | nem | – |
| status | TEXT | nem | – |
| created_at | INTEGER | nem | – |
| updated_at | INTEGER | nem | – |

### recurring_payments

| Mező | Típus | Nullázható | Kulcs / hivatkozás |
|---|---|---|---|
| id | TEXT | nem | PK |
| occurrence_id | TEXT | nem | FK:recurring_occurrences.id |
| transaction_id | TEXT | nem | FK:transactions.id |
| paid_amount_minor | INTEGER | nem | – |
| created_at | INTEGER | nem | – |

### budgets

| Mező | Típus | Nullázható | Kulcs / hivatkozás |
|---|---|---|---|
| id | TEXT | nem | PK |
| name | TEXT | nem | – |
| type | TEXT | nem | – |
| currency_code | TEXT | nem | FK:currencies.code |
| limit_minor | INTEGER | nem | – |
| period_type | TEXT | nem | – |
| start_date | TEXT | nem | – |
| end_date | TEXT | igen | – |
| rollover_enabled | INTEGER | nem | – |
| created_at | INTEGER | nem | – |
| updated_at | INTEGER | nem | – |
| archived_at | INTEGER | igen | – |

### budget_categories

| Mező | Típus | Nullázható | Kulcs / hivatkozás |
|---|---|---|---|
| budget_id | TEXT | nem | PK FK:budgets.id |
| category_id | TEXT | nem | PK FK:categories.id |

### budget_periods

| Mező | Típus | Nullázható | Kulcs / hivatkozás |
|---|---|---|---|
| id | TEXT | nem | PK |
| budget_id | TEXT | nem | FK:budgets.id |
| start_date | TEXT | nem | – |
| end_date | TEXT | nem | – |
| limit_minor | INTEGER | nem | – |
| rollover_minor | INTEGER | nem | – |
| configuration_snapshot | TEXT | nem | – |
| closed_at | INTEGER | igen | – |

### budget_thresholds

| Mező | Típus | Nullázható | Kulcs / hivatkozás |
|---|---|---|---|
| id | TEXT | nem | PK |
| budget_id | TEXT | nem | FK:budgets.id |
| threshold_percent | INTEGER | nem | – |
| is_enabled | INTEGER | nem | – |

### savings_goals

| Mező | Típus | Nullázható | Kulcs / hivatkozás |
|---|---|---|---|
| id | TEXT | nem | PK |
| name | TEXT | nem | – |
| target_amount_minor | INTEGER | nem | – |
| currency_code | TEXT | nem | FK:currencies.code |
| target_date | TEXT | igen | – |
| status | TEXT | nem | – |
| icon | TEXT | igen | – |
| color | TEXT | igen | – |
| created_at | INTEGER | nem | – |
| updated_at | INTEGER | nem | – |
| closed_at | INTEGER | igen | – |

### goal_allocations

| Mező | Típus | Nullázható | Kulcs / hivatkozás |
|---|---|---|---|
| id | TEXT | nem | PK |
| goal_id | TEXT | nem | FK:savings_goals.id |
| account_id | TEXT | nem | FK:accounts.id |
| amount_minor | INTEGER | nem | – |
| created_at | INTEGER | nem | – |
| updated_at | INTEGER | nem | – |

### goal_allocation_events

| Mező | Típus | Nullázható | Kulcs / hivatkozás |
|---|---|---|---|
| id | TEXT | nem | PK |
| allocation_id | TEXT | nem | FK:goal_allocations.id |
| amount_change_minor | INTEGER | nem | – |
| event_type | TEXT | nem | – |
| created_at | INTEGER | nem | – |

### simulation_scenarios (opcionális)

| Mező | Típus | Nullázható | Kulcs / hivatkozás |
|---|---|---|---|
| id | TEXT | nem | PK |
| name | TEXT | nem | – |
| description | TEXT | igen | – |
| start_date | TEXT | nem | – |
| end_date | TEXT | nem | – |
| created_at | INTEGER | nem | – |
| updated_at | INTEGER | nem | – |

### simulation_events (opcionális)

| Mező | Típus | Nullázható | Kulcs / hivatkozás |
|---|---|---|---|
| id | TEXT | nem | PK |
| scenario_id | TEXT | nem | FK:simulation_scenarios.id |
| account_id | TEXT | nem | FK:accounts.id |
| type | TEXT | nem | – |
| amount_minor | INTEGER | nem | – |
| currency_code | TEXT | nem | FK:currencies.code |
| event_date | TEXT | nem | – |

### notifications

| Mező | Típus | Nullázható | Kulcs / hivatkozás |
|---|---|---|---|
| id | TEXT | nem | PK |
| type | TEXT | nem | – |
| title | TEXT | nem | – |
| message | TEXT | nem | – |
| entity_type | TEXT | igen | – |
| entity_id | TEXT | igen | – |
| deduplication_key | TEXT | nem | – |
| created_at | INTEGER | nem | – |
| read_at | INTEGER | igen | – |
| dismissed_at | INTEGER | igen | – |

## Integritás és számítások

- FK ellenőrzés minden kapcsolaton (PRAGMA foreign_keys=ON); történeti rekordok fizikai törlése alapértelmezésben RESTRICT. Felhasználói adatbázis teljes törlése külön életciklusművelet.
- CHECK: boolean 0/1; pénznem minor_units nemnegatív; pozitív eredeti tranzakcióösszeg, cél, keret, rendszeres összeg, kategóriarész és teljesítés; nemnegatív lefoglalás, hitelkeret és rollover; pozitív interval; küszöb pozitív. Típus- és státuszértékek zárt enumok, pontos készlet a modul implementációjakor rögzítendő.
- Egyenleg = nyitóegyenleg + teljesített, nem törölt entry összegek. Kiadás negatív, bevétel pozitív; átvezetés két külön számla ellentétes előjelű hatása, eltérő devizában nem követelhető az egész összegek azonossága. Korrekció külön típus. Nyitóegyenleg történeti változtatása helyett naplózott korrekció. Átvezetés nem bevétel/kiadás.
- Számlapénznem változtatása történeti események után tiltandó. Archiválás nulla egyenleg, aktív foglalás és aktív kapcsolódó szabály hiánya esetén. Negatív egyenleg figyelmeztetés, nem általános tiltás.
- Kategória legfeljebb két szint, ciklus nélkül, azonos típusú szülővel. A kategóriarészek az eredeti tranzakció pénznemében összegezendők. A számlaterhelés az entry saját számlapénznemében értendő. Revízió JSON a fő rekordot, entryket és kategóriákat együtt tartalmazza, verziózott formátumban.
- Visszatérítés az eredeti tranzakcióra hivatkozik; az összes aktív teljesített visszatérítés eredeti pénznemben nem haladhatja meg az eredeti összeget. Eltérő visszatérítési deviza konverziója és eredeti tranzakció módosításának szabálya nyitott; addig azonos eredeti pénznemre korlátozandó.
- Árfolyam: 1 base egység = rate quote egység. Pozitív decimális TEXT, Decimal számítás, half-up (előjeles értéknél abszolút érték kerekítése, majd előjel visszaállítása). Minor unit konverzió a célpénznem skálájával. HUF ISO skála 2; 125,50 EUR × 400,25 = 50 231,375 HUF → 5023138 minor unit. Történeti entry árfolyam változatlan. Hiányzó árfolyam nem helyettesíthető nullával. Az SQLite INTEGER 64 bites tartományát ellenőrizni kell.
- Rendszeres előfordulás egyedi szabály/dátum szerint. rule_snapshot verziózott JSON: típus, számlák, kategória, összeg, pénznem és ütemezési paraméterek. Teljesítés és tranzakció egy DB tranzakcióban. paid_amount_minor az előfordulás pénznemében; devizás teljesítés és túlfizetés pontos politikája nyitott. Előrejelzés csak a fennmaradó részt számolja. Törlés/visszaállítás újraszámítja a teljesítési állapotot.
- Költségkeret-időszak [start_date,end_date) intervallum. configuration_snapshot verziózott JSON: pénznem, kategóriák és leszármazottak, küszöbök, rollover szabály. Lezárt keret konfigurációja nem írható felül. Kiadások és visszatérítések elszámolása; átvezetés és korrekció kizárt. Történeti árfolyamértékelés, utólagos tranzakciómódosítás és lezárt eredmény befagyasztása még nyitott.
- Lefoglalás számlapénznemben, célérték átváltással. Szabad összeg = egyenleg − aktív foglalás; új foglalás nem haladhatja meg a szabad összeget, hitelkeret nem forrás. Foglalás és eseménynapló atomikus. Kiadás miatti hiány figyelmeztetés. Lezáráskor felszabadítás naplózandó; célérték történeti pillanatképe még tervezendő.
- Szimuláció elkülönített; mentés nélkül memóriában is működhet. Nettó vagyon, statisztika, előrejelzés számított érték. Értesítés entity_id polimorf hivatkozás, domain ellenőrzi; nincs SQL FK. Deduplikáció kötelező.

## Indexek és egyediség

| Tábla | Mezők | Típus |
|---|---|---|
| transactions | status, deleted_at, transaction_date | index |
| transactions | transaction_date | index |
| transactions | refund_of_id | index |
| transaction_entries | account_id | index |
| transaction_entries | transaction_id | index |
| transaction_categories | transaction_id, category_id | UNIQUE |
| transaction_categories | category_id | index |
| transaction_revisions | transaction_id, revision_number | UNIQUE |
| categories | parent_id | index |
| recurring_occurrences | rule_id, due_date | UNIQUE |
| recurring_occurrences | status, due_date | index |
| recurring_payments | transaction_id | UNIQUE |
| recurring_payments | occurrence_id | index |
| budget_periods | budget_id, start_date | UNIQUE |
| budget_thresholds | budget_id, threshold_percent | UNIQUE |
| budget_categories | category_id | index |
| goal_allocations | goal_id, account_id | UNIQUE |
| goal_allocations | account_id | index |
| goal_allocation_events | allocation_id | index |
| exchange_rates | base_currency_code, quote_currency_code, effective_at | index |
| notifications | deduplication_key | UNIQUE |
| notifications | read_at, created_at | index |

A tényleges lekérdezések alapján további FK-indexek szükségesek lehetnek; EXPLAIN QUERY PLAN és mérés alapján véglegesítendő.

## Életciklus és migráció

Hitelesített UID → elkülönített DB megnyitása → sémaverzió ellenőrzése → migráció → repositoryk. Logout: előfizetések és függő műveletek lezárása, DB bezárása, cache ürítése. Első fizikai séma v1; későbbi változások verziózott migrációval, régi séma tesztadatával és FK-ellenőrzéssel. Nem automatikus törléssel. Titkosítás, OS backup és offline session még nyitott. Szinkronizációs outbox és konfliktuskezelés nem része az első sémának.

## Tervezett tesztek

- DB-TC-001: Létrehozás.
- DB-TC-002: Újranyitás és perzisztencia.
- DB-TC-003: Érvénytelen FK.
- DB-TC-004: Duplikált PK.
- DB-TC-005: Pénzpontosság és overflow.
- DB-TC-006: Atomikus átvezetés.
- DB-TC-007: Rollback.
- DB-TC-008: Egyenleg.
- DB-TC-009: Törlés és visszaállítás.
- DB-TC-010: Teljes revízió.
- DB-TC-011: Túlzott visszatérítés.
- DB-TC-012: Duplikált előfordulás.
- DB-TC-013: Részleges teljesítés.
- DB-TC-014: Keret felhasználása.
- DB-TC-015: Történeti konfiguráció.
- DB-TC-016: Túlfoglalás.
- DB-TC-017: Deviza és kerekítés.
- DB-TC-018: UID elkülönítés.
- DB-TC-019: Szimuláció elkülönítés.
- DB-TC-020: Migráció adatvesztés nélkül.

Mind tervezett, nem végrehajtott teszt. A követelményazonosítókhoz kapcsolás az implementáció során történik.
