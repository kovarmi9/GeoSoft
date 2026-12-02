# Databázový seznam souřadnic – podklady

Stav k 30. 11. 2026. Shrnutí, kde jsme, a všechny dosavadní myšlenky a zjištění
k databázi, ať na ně jde navázat.

## 1. Kde jsme

- **GeoSoft** je ve fázi ladění a uhlazování. Ze seznamu úkolů z 19. 11. jsou
  hotové body 1–9, 11, 14–20 a 24, zbytek je zatím odložený. Repo je čisté,
  poslední commit `ffac9c1` (.dcu mimo src).
- **Databáze** v GeoSoftu zatím existuje jako zkušební odbočka:
  - `TPointDatabase` (`src\DataStructures\PointDatabase.pas`) – uložení
    a načtení seznamu souřadnic jako `.db` (SQLite, LiteDAC),
  - seznam souřadnic umí otevřít a uložit i `.db`,
  - okna `LiteDACTest` (Button1) a `FireDACTest` (Button2) – tabulka bodů
    přímo z `.db` v gridu.
- **DBPoints** – samostatný program jen pro databázový seznam souřadnic,
  `C:\Users\michal\Desktop\DBPoints`. Podmínky jsou v kapitole 12, stav
  programu v kapitole 13. Ke 30. 11. umí: hlavní okno s menu, okno databáze
  s **klouzavým výřezem** (v paměti jen 3 výšky gridu), navigátor, Najít,
  stavový řádek; okno grafiky je zatím prázdné.
- **Testovací databáze:** `C:\Users\michal\Desktop\SQL_body_pokus\SS_body_pokus.db`
  (483 bodů z `Body.txt`, tabulka `Points` stejná jako v GeoSoftu).

## 2. Cíl a směr

```mermaid
flowchart LR
  A["Teď<br>samostatný zkušební program"] --> B["Později<br>Query a hledání"] --> C["Hodně později<br>napojení do GeoSoftu<br>přepínač slovník / databáze"]
```

1. **Nový samostatný program** pro otestování všeho kolem databázového
   seznamu souřadnic.
2. **Až za hodně dlouho**, až bude program dokonale odladěný, napojení do
   GeoSoftu. Tam by šlo přepnout, jestli je seznam souřadnic **slovník**
   v paměti (dnešní `TPointDictionary`), nebo **databáze**.

## 3. Požadavky (moje připomínky)

| # | Požadavek | Kdy |
|---|---|---|
| 1 | Knihovna **LiteDAC** (chci jen SQLite, je specializovaný, méně nastavování) | hned |
| 2 | **Primární přístup jako Table**, ne Query | hned |
| 3 | **Prohlížení části databáze DBGridem** – např. 1000 bodů v souboru, 100 načtených v paměti, 50 vidět v gridu | hned |
| 4 | **Přístup k databázi jen z mého programu**, jinde zamčené, nejde použít jinde | hned |
| 5 | **Tlačítka dole** pro práci s databází (najít, update a podobně) | hned |
| 6 | **Query** až ve vzdálenější budoucnosti, např. `SELECT * FROM Points WHERE Description LIKE '%mezník%'` | později |
| 7 | Napojení do GeoSoftu s přepínačem slovník / databáze | hodně později |

## 4. Rozhodnutí

- **SQLite** – jeden soubor `.db`, žádný server.
- **LiteDAC** (Devart) jako hlavní knihovna, režim **Direct** – SQLite je
  přeložené přímo v programu, bez DLL.
- **FireDAC** zůstává jen jako srovnávací ukázka (`FireDACTest`).
  **LiteDAC je pevný požadavek** – přechod na jinou technologii nepřipadá
  v úvahu, ani kvůli posuvnému oknu `TFDTable` (30. 11. 2026).
- **Table jako hlavní přístup**, SQL jen tam, kde Table nestačí (založení
  tabulky, smazání všeho) – přes `Connection.ExecSQL`, bez komponenty Query.
- Ukázky a okna jako **naklikaný základ**: výchozí rozměry, nastavení
  v Object Inspectoru, žádná speciální nastavení navíc.

### Proč LiteDAC a ne FireDAC

| | LiteDAC | FireDAC |
|---|---|---|
| SQLite v programu | zaškrtnout `Options.Direct` | unit `FireDAC.Phys.SQLiteWrapper.Stat`, jinak tiše stará DLL |
| Výchozí hodnoty z tabulky | zaškrtnout `Options.DefaultValues` | kód v události `AfterOpen` |
| Výběr databáze | není potřeba, umí jen SQLite | `DriverName` |
| Mapování typů | nutné | nutné |
| Cena, závislost | placená licence, musí být nainstalovaný na každém počítači | součást Delphi |

K ověření: **co licence LiteDAC dovoluje při šíření programu**.

## 5. Tabulka `Points`

Tak ji dnes zakládá `TPointDatabase`:

```sql
CREATE TABLE IF NOT EXISTS Points (
  PointNumber INTEGER PRIMARY KEY NOT NULL
    CHECK (PointNumber <> 0 AND
      PointNumber BETWEEN -999999999999999 AND 999999999999999),
  X REAL NOT NULL DEFAULT 0 CHECK (abs(X) < 1e308),
  Y REAL NOT NULL DEFAULT 0 CHECK (abs(Y) < 1e308),
  Z REAL NOT NULL DEFAULT 0 CHECK (abs(Z) < 1e308),
  Quality INTEGER NOT NULL CHECK (Quality BETWEEN 0 AND 8),
  Description TEXT NOT NULL DEFAULT ''
    CHECK (length(Description) <= 32)
) STRICT
```

- Sloupce odpovídají `TPoint` 1:1, X je JTSK X (na jih), nic se neprohazuje.
- `CHECK` = stejné meze jako `Validation` v GeoSoftu.
- `STRICT` = SQLite hlídá typy.

## 6. Jak se to naklikává v LiteDAC

```mermaid
flowchart LR
  F[("soubor .db")] --- C["Connection<br>TLiteConnection"] --- T["PointsTable<br>TLiteTable"] --- S["PointsSource<br>TDataSource"] --- G["PointsGrid<br>TDBGrid"]
```

| Komponenta | Vlastnost | Hodnota | Proč |
|---|---|---|---|
| `TLiteConnection` | `Options.Direct` | True | SQLite v programu, bez DLL |
| | `LoginPrompt` | False | SQLite nemá uživatele a hesla |
| | `Database` | prázdné | soubor se vybírá za běhu |
| `TLiteTable` | `Connection` | `Connection` | přes které spojení |
| | `TableName` | `Points` (napsat ručně) | seznam tabulek je bez připojení prázdný |
| | `Options.DefaultValues` | True | jinak nejde uložit bod bez popisu |
| | `DataTypeMap` | `PointNumber` → `ftLargeint` | jinak se 15místné číslo tiše zkreslí |
| | | `Description` → `ftWideString`, 32 | jinak „(WIDEMEMO)“ a nejde psát |
| `TDataSource` | `DataSet` | `PointsTable` | spojka mezi tabulkou a gridem |
| `TDBGrid` | `DataSource` | `PointsSource` | |
| `TOpenDialog` | `Filter`, `ofFileMustExist` | `*.db` | jen existující soubor |

Kód tlačítek (dnešní `LiteDACTest`):

```pascal
// Otevřít: změnou Database se spojení přepojí samo
Connection.Database := OpenDialog.FileName;
PointsTable.Open;

// Do .db / Ze .db: před TPointDatabase odpojit, jinak „database is locked“
Connection.Disconnect;
TPointDatabase.Save(Connection.Database, TPointDictionary.GetInstance);
PointsTable.Open;
```

## 7. Pasti, na které jsme narazili

- **`INTEGER` se čte jako 32 bitů** – −999999999999999 vyšlo jako 1530494977,
  bez chyby. Vždy mapovat `PointNumber` na 64 bitů (LiteDAC i FireDAC).
- **`TEXT` je memo** – mapovat na řetězec o 32 znacích.
- **Dvě spojení k jednomu souboru** – po úpravě řádku v gridu drží okno zámek
  a druhé spojení (`TPointDatabase`) skončí „database is locked“. Proto
  `Disconnect` před přenosem.
- **Prázdná cesta k souboru** – SQLite založí dočasnou databázi v paměti,
  pak chyba „no such table: Points“. Žádný soubor nevznikne.
- **Výchozí hodnoty** – bez `DefaultValues` (FireDAC bez `AfterOpen`) nejde
  bod bez popisu. Vypnout kontrolu povinných polí úplně je chyba: projde
  i řádek bez čísla bodu a SQLite si číslo vymyslí.
- **FireDAC bez `SQLiteWrapper.Stat`** použije starou `sqlite3.dll` z Delphi,
  která tabulku `STRICT` neumí.
- **Přeinstalace balíčku** při otevřeném návrháři může v Delphi vyvolat
  access violation – pomůže restart Delphi.
- Soubory `.db` z LiteDAC a FireDAC jsou vzájemně čitelné (ověřeno bajtově).
- **`SmartFetch.LiveBlock` paměť nešetří** – navzdory názvu drží LiteDAC po
  otevření ~32 MB na 200 000 bodů, stejně jako bez něj (změřeno).
- **`RecordCount` vrací jen načtený blok**, ne celý výřez – při `FetchRows = 25`
  ukáže 25 i u výřezu 100. Proto `FetchRows = Limit`.
- **`Connection.ExecSQL` nevrací výsledek `SELECT`** – počet bodů jen přes
  `TLiteTable` s `Options.QueryRecCount = True` (`CountTable`).
- **`TDBGrid` skrývá `VisibleRowCount` i `DefaultRowHeight`** (protected) –
  čte se přes podtřídu `TGridAccess = class(TDBGrid)`. `VisibleRowCount` je
  navíc omezený počtem řádků dat, proto výpočet z výšky řádku.
- **Jméno jednotky = jméno okna** (`DatabaseForm` v `DatabaseForm.pas`) se
  nepřeloží (E2004). Jednotky proto `…Window.pas`, okna `…Form`.
- **Dvojitá značka UTF-8 (BOM)** na začátku `.pas` rozbije překlad
  (nesmyslné chyby o `THEN` uprostřed souboru).
- **Výřez nesmí znovu načíst tabulku během úpravy bodu** – `Close` by
  rozepsanou změnu zahodil. Proto `CanMoveWindow` hlídá `State = dsBrowse`.

## 8. Jak na jednotlivé požadavky – zjištění a otevřené otázky

### 3. Prohlížet jen část databáze

```mermaid
flowchart LR
  DB[("soubor .db<br>1000 bodů")] -- "po blocích<br>FetchRows = 100" --> M["PointsTable<br>v paměti"] -- "jen viditelné" --> G["PointsGrid<br>~50 řádků"]
```

- Grid ukazuje vždy jen řádky, které se vejdou na obrazovku.
- `TLiteTable`: `FetchAll = False`, `FetchRows = 100` – načítá po blocích při
  posunu. Další volba `SmartFetch` (nejdřív klíče, zbytek řádku až při zobrazení).
**Změřeno 30. 11. 2026** na 200 000 bodech (LiteDAC, paměť programu):

| Způsob | Po otevření | Po sjetí na konec |
|---|---|---|
| `FetchRows = 100` | 0,5 MB | **39 MB** – načtené bloky zůstávají, nakonec všechny body |
| `SmartFetch` + `LiveBlock` | **32 MB** | 32 MB – žádná úspora |
| **`Limit` + `Offset`** | **0,2 MB** | **0,2 MB** – pořád jen výřez |

- Skutečný výřez umí v LiteDAC jen **`Limit` + `Offset`**. `TLiteTable` si
  z vlastností sestaví dotaz sama (ověřeno přes `FinalSQL`):
  `SELECT * FROM Points ORDER BY PointNumber LIMIT 109, 54`
  (= přeskoč 109 bodů, vezmi 54).
- **Rozhodnuto:** klouzavý výřez – velikost podle gridu (3 výšky gridu:
  rezerva nahoře, grid, rezerva dole), výřez jede s kurzorem. Popis
  v kapitole 13.
- Zkoušeno a opuštěno: pevné stránky po 100 s tlačítky ◀ ▶ (funguje, ale
  grid nejde plynule posouvat).

### 4. Jen můj program

| | Jak | Co to dělá |
|---|---|---|
| A. Zámek | `Connection.Options.LockingMode` výhradní | dokud má program soubor otevřený, jiný do něj nezapíše (po prvním zápisu ani nepřečte); po zavření volno |
| B. Šifrování | `Connection.Options.EncryptionKey`, `EncryptionAlgorithm` (jen Direct) | jiný program soubor nepřečte nikdy; klíč je ale v `.exe` |

- **Důsledek A i B:** program musí mít **jedno společné spojení**. Dnešní
  `TPointDatabase` si otevírá vlastní a s výhradním zámkem by se zablokovala.
- **Otázka:** A, B, nebo obojí?

### 2. Table místo Query v `TPointDatabase`

- `Load`: `TLiteTable` s `TableName = 'Points'`, čtení řádků stejné.
- `Save`: `ExecSQL` pro `CREATE TABLE` a `DELETE`, pak `Append` / `Post`
  po řádku, celé v transakci.
- **Ověřit:** mapování čísla bodu i při ukládání, prázdný popis, rychlost
  na 10 000 bodech proti dnešnímu `INSERT`.

### 5. Tlačítka dole

| Tlačítko | Co dělá | Kód |
|---|---|---|
| Najít | najde bod podle čísla | `PointsTable.Locate('PointNumber', …)` |
| Obnovit | znovu načte ze souboru | `PointsTable.Refresh` |
| Uložit | potvrdí rozepsaný řádek | `PointsTable.Post` |
| Zrušit | zahodí rozepsaný řádek | `PointsTable.Cancel` |
| Přidat / Smazat | nový / smazaný řádek | `Append` / `Delete` |

**Rozhodnuto 30. 11. 2026:** dole **TDBNavigator** + vlastní **Najít**.
„Update“ = Uložit i Obnovit, obojí má navigátor (✓ `Post`, ↻ `Refresh`).

| Tlačítko | Kde | Co dělá |
|---|---|---|
| \|◀ ◀ ▶ ▶\| | navigátor | první / předchozí / další / poslední bod |
| + / − | navigátor | přidat / smazat bod (mazání se samo ptá) |
| ▲ | navigátor | začít upravovat řádek |
| ✓ / ✗ | navigátor | **Uložit** (`Post`) / **Zrušit** (`Cancel`) |
| ↻ | navigátor | **Obnovit** (`Refresh`) |
| Najít | vlastní | skočí na bod podle čísla (`Locate`) |

Naklikání (předpoklad: `Connection`, `PointsTable`, `PointsSource`,
`PointsGrid` podle kapitoly 6):

1. `TPanel` – `Align = alBottom`, `Caption` prázdný (lišta tlačítek).
2. `TDBGrid` – `Align = alClient`.
3. `TDBNavigator` na panel – `DataSource = PointsSource`.
4. `TEdit` na panel – `Name = FindEdit`, `Text` prázdný.
5. `TButton` na panel – `Name = FindButton`, `Caption = Najít`,
   `Default = True` (Enter spustí hledání), dvojklikem `OnClick`.

```pascal
procedure TDBPointsForm.FindButtonClick(Sender: TObject);
var
  Number: Int64;
begin
  if not TryStrToInt64(Trim(FindEdit.Text), Number) then
    ShowMessage('Zadej číslo bodu.')
  else if not PointsTable.Locate('PointNumber', Number, []) then
    ShowMessage('Bod ' + IntToStr(Number) + ' nenalezen.');
end;
```

- `Int64` – projdou 15místná i záporná čísla (B2).
- Zavřená tabulka → `Locate` skončí chybou; ošetřit spolu s otevíráním souboru.
- **Vyřešeno (A4):** `Locate` by dočetl všechny body až k hledanému. V DBPoints
  proto Najít spočítá pozici bodu (`COUNT` bodů s menším číslem) a načte
  výřez kolem něj (kapitola 13).
- **Otestovat:** najít existující / neexistující / záporné číslo / text;
  přidat bod bez čísla (nesmí se uložit, B10); smazat, Zrušit, Obnovit.

### 6. Query později

- Hledání v popisu: `SELECT * FROM Points WHERE Description LIKE '%mezník%'`.
- Možná půjde i bez Query: `TLiteTable.FilterSQL` doplní do dotazu `WHERE`
  (ověřeno: `FilterSQL = 'PointNumber < 150000'` →
  `SELECT * FROM Points WHERE PointNumber < 150000 ORDER BY PointNumber`).

## 9. Ověřené vlastnosti LiteDAC

Chování ověřené (30. 11. 2026):

| Vlastnost | Co dělá |
|---|---|
| `Limit`, `Offset` | `LIMIT Offset, Limit` – skutečný výřez, v paměti jen `Limit` bodů |
| `OrderFields` | `ORDER BY` – výřezy jdou po sobě podle čísla bodu |
| `FilterSQL` | `WHERE …` |
| `FetchAll` | výchozí `False` |
| `FetchRows` | výchozí 25; načtené bloky v paměti zůstávají |
| `SmartFetch.LiveBlock` | paměť nešetří (změřeno) |
| `Options.QueryRecCount` | `RecordCount` spočítá `COUNT(*)` bez čtení bodů |

Existují, chování zatím neověřené: `UniDirectional`, `LockingMode`,
`EncryptionKey`, `EncryptionAlgorithm`, `JournalMode`, `BusyTimeout`,
`ReadOnly`.

## 10. Jak pracujeme

- Nejdřív návrh v chatu (ukázka, soubory, řádky, riziko, co otestovat),
  zápis až po „zapiš to“.
- Zkouší se v kopii, do repa až po ověření.
- Co jde naklikat v IDE, vysvětlit krok za krokem – co, jak a proč.
- Git dělám já, agent jen navrhne zprávu commitu.
- Malé kroky, jeden princip naráz.

## 11. Na začátek nového programu

- Název a složka programu.
- Co má umět první, nejmenší verze (např. otevřít `.db` a ukázat body v gridu).
- Pořadí požadavků: 2 Table → 3 načítání po částech → 5 tlačítka → 4 zámek
  nebo šifrování (mění, jak se pracuje se spojením).

## 12. Podmínky pro DBPoints

### A. Moje požadavky

| # | Podmínka | Kdy |
|---|---|---|
| A1 | Samostatný program **DBPoints** na otestování všeho kolem databázového seznamu souřadnic | teď |
| A2 | Databáze **SQLite**, knihovna **LiteDAC** | teď |
| A3 | **Primární přístup jako Table**, ne Query | teď |
| A4 | **DBGrid ukazuje jen část databáze**: např. 1000 bodů v souboru, 100 v paměti, 50 na obrazovce | teď |
| A5 | **Databázi smí používat jen můj program**, jinde zamčená | teď |
| A6 | **Tlačítka dole** pro práci s databází: TDBNavigator + Najít | teď |
| A7 | Okna a nastavení jako **naklikaný základ**, výchozí rozměry, nic speciálního navíc | teď |
| A8 | **Query** pro hledání, např. body s „mezník“ v popisu | později |
| A9 | Napojení do GeoSoftu s **přepínačem slovník / databáze** | až po dokonalém odladění |

### B. Pravidla převzatá ze seznamu souřadnic GeoSoftu (potvrzeno 30. 11. 2026)

| # | Podmínka | Proč |
|---|---|---|
| B1 | Bod = **číslo, X, Y, Z, kód kvality, popis** | stejné jako `TPoint`, aby šlo jednou napojit do GeoSoftu (A9) |
| B2 | **Číslo bodu až 15 číslic, smí být záporné, 0 = bez čísla**, v databázi 64bitové | pravidlo GeoSoftu, jinak se čísla zkreslí |
| B3 | **Číslo bodu je v seznamu jen jednou** (primární klíč) | jeden seznam = jeden bod pod číslem |
| B4 | **S-JTSK: X na jih, Y na západ**, X v databázi je JTSK X, nic se neprohazuje | pravidlo GeoSoftu |
| B5 | **Kód kvality 0 až 8** | KatV |
| B6 | **Popis nejvýš 32 znaků**, smí být prázdný | stejné jako v GeoSoftu |
| B7 | **Meze hodnot hlídá i databáze** (`CHECK`, tabulka `STRICT`) | špatná hodnota se nedostane do souboru, ani když se obejde program |
| B8 | **Tabulka `Points` stejná jako v GeoSoftu** (`TPointDatabase`) | soubory `.db` půjdou otevřít v obou programech |
| B9 | **Desetinná čárka podle Windows** v okně | jako v GeoSoftu |
| B10 | **Nový bod bez souřadnic nebo popisu** dostane výchozí hodnoty (0, prázdný popis), **bez čísla se neuloží** | ověřené chování v `LiteDACTest` |

### C. K rozhodnutí

| U | Otázka |
|---|---|
| A4 | ~~Rychlé otevření, nebo nejvýš 100 bodů v paměti?~~ **Rozhodnuto:** klouzavý výřez `Limit` + `Offset`, velikost 3 výšky gridu (kap. 8 a 13) |
| A5 | **Zámek** (nikdo jiný soubor nezmění, dokud s ním pracuje DBPoints), **šifrování** (nikdo jiný ho nepřečte vůbec), nebo obojí? |
| A6 | ~~Která tlačítka?~~ **Rozhodnuto:** TDBNavigator + Najít, „update“ = Uložit i Obnovit (kap. 8, „5. Tlačítka dole“) |
| — | Má DBPoints umět i **dnešní formáty seznamu** (`.yxz`, `.xyz`, TXT, CSV), nebo jen `.db`? |
| — | Pořadí sloupců v gridu **Y, X**, nebo **X, Y**? GeoSoft to umí přepínat (`.yxz` / `.xyz`). |
| — | Má mít DBPoints **předčíslí** (KU, ZPMZ) jako GeoSoft, nebo jen celé číslo bodu? |

## 13. DBPoints – stav programu (30. 11. 2026)

### Soubory a okna

Stejný model jako GeoSoft: hlavní okno s menu, ostatní okna se vytvoří při
startu a menu je jen ukáže (`.Show`).

| Jednotka | Okno | Co dělá |
|---|---|---|
| `MainForm.pas` | `DBPointsForm` | hlavní okno, menu **Zobrazit → Databáze bodů / Grafika** |
| `DatabaseWindow.pas` | `DatabaseForm` | grid s klouzavým výřezem, navigátor, Najít, stavový řádek |
| `GraphicsWindow.pas` | `GraphicsForm` | prázdné, kreslení bodů později |

### Klouzavý výřez

```
 soubor   ░░░░░░░░░░░░░░░░░░░░░░░███████░░░░░░░░░░░░░░░░░  např. 200 000 bodů
 paměť                          ███████                    3 výšky gridu (54)
                                ↑ rezerva | grid | rezerva ↑
 grid                             ███                      co se vejde (18)
```

- **Velikost:** `Limit = WINDOW_SCREENS * GridRows` (konstanta 3), `FetchRows = Limit`.
- **Posun:** v `AfterScroll` – kurzor v horní rezervě (a výřez nezačíná
  souborem) nebo v dolní rezervě (a výřez je plný) → `CenterWindow` načte
  výřez znovu s kurzorem uprostřed a `Locate` vrátí kurzor na stejný bod.
- **Pojistka `FLoading`:** `Open` a `Locate` samy vyvolají `AfterScroll`;
  bez pojistky by se načítání zacyklilo.
- **`CanMoveWindow`:** výřez se hýbe jen při prohlížení (`dsBrowse`), ne během
  načítání ani úpravy bodu.
- **Najít:** existence = `CountPoints('PointNumber = N')`, pozice =
  `CountPoints('PointNumber < N')`, pak `LoadWindow` kolem ní.
- **Změna velikosti okna** = jiný grid = jiný výřez (`FormResize`).
- **Počet bodů v souboru** se počítá při otevření a po uložení / smazání bodu
  (`AfterPost`, `AfterDelete`), ne při každém pohybu kurzoru.
- **Stavový řádek:** `V souboru 200000 bodů | v paměti 54 (body 149982–150035)
  | v gridu 18 | kurzor na 150000. bodu`.

### Ověřeno

Zkušební program s oknem `DatabaseForm`, klávesy posílané gridu, kopie databází:

| | 483 bodů | 200 000 bodů |
|---|---|---|
| v paměti | vždy 54 (grid 18 řádků) | vždy 54 |
| 100× dolů | výřez 109–162, kurzor 136. bod | totéž |
| Najít | 745928024950258 → výřez 343–396 | 150000 → výřez 149982–150035 |
| okno vyšší | výřez roste (3 × 29 = 87) | totéž |
| úprava bodu + změna velikosti okna | – | úprava zůstane, výřez se nehne |

Neověřeno: ruční zkouška v okně, Ctrl+End.

### Omezení a možná vylepšení

- **Posuvník gridu** ukazuje polohu jen ve výřezu – polohu v souboru říká
  stavový řádek. Posuvník přes celou databázi by chtěl vlastní grid místo
  `TDBGrid`.
- **Šipka dolů na posledním bodu souboru** založí nový řádek (chování
  `TDBGrid`), Esc ho zruší.
- **`Offset` u obřích souborů:** SQLite musí přeskočené body projít. Pro
  statisíce bodů stačí (milisekundy); pro miliony čtení podle klíče
  (`FilterSQL = 'PointNumber > posledni'` + `Limit`), jak to dělají
  profesionální programy.
