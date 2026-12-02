unit PointsDataModule;

// Datový modul: jediné spojení a jediná upravitelná tabulka bodů.
// Okna jsou jen pohledy. Změny přes PointsTable se oznámí samy,
// změny "zvenku" (SQL, import, výpočty) končí voláním Refresh.
// Psané SQL programu je jen tady (okna ho nemají, kromě okna SQL dotaz).

interface

uses
  System.SysUtils, System.Classes, System.Math, Data.DB, MemDS, DBAccess, LiteAccess, LiteCall, LiteConsts;

type
  TPointsDM = class(TDataModule)
    // Spojení na soubor .db. Jediné pro všechny komponenty, druhé by zápis zamklo.
    // Options.Direct = True: SQLite je přímo v programu, bez sqlite3.dll.
    Connection: TLiteConnection;
    // Jediná upravitelná tabulka bodů, z ní kreslí seznam (grid a navigátor).
    // SmartFetch: v paměti čísla všech bodů a jen blok 100 celých bodů kolem kurzoru.
    PointsTable: TLiteTable;
    // Spojka mezi PointsTable a gridem s navigátorem v okně seznamu.
    PointsSource: TDataSource;
    // Pomocný dotaz pro hledání: SELECT count(*) FROM Points WHERE PointNumber < :Number.
    // Počet bodů s menším číslem je pořadí bodu v seřazeném seznamu.
    FindQuery: TLiteQuery;
    // Pro grafiku: body v obdélníku okna (podmínku nastaví OpenArea).
    // UniDirectional: čte jen dopředu, přečtený bod se zapomene.
    DrawTable: TLiteTable;
    // Pro grafiku: nejmenší a největší X a Y všech bodů (pohled na všechny body).
    BoundsQuery: TLiteQuery;
    procedure PointsTableAfterChange(DataSet: TDataSet);   // AfterPost a AfterDelete
  private
    FOnPointsChanged: TNotifyEvent;   // kdo chce vědět o změně bodů (hlavní okno)
    FWidthX, FWidthY: Double;         // rozsah X a Y všech bodů (z GetBounds)
    function GoNear(SearchedPointNumber: Int64): Boolean;
    procedure Changed;
  public
    procedure OpenFile(const FileName: string);   // otevře soubor a tabulku bodů
    function FindPoint(SearchedPointNumber: Int64): Boolean;   // skok na bod, False = není
    procedure Refresh;                            // po změně zvenku, kurzor zůstane
    function GetBounds(out XMin, XMax, YMin, YMax: Double): Boolean;  // False = bez bodů
    procedure OpenArea(XMin, XMax, YMin, YMax: Double);   // DrawTable jen s body v obdélníku
    property OnPointsChanged: TNotifyEvent        // "body se změnily"
      read FOnPointsChanged write FOnPointsChanged;
  end;

var
  PointsDM: TPointsDM;             // datový modul (vzniká první)

implementation

{%CLASSGROUP 'Vcl.Controls.TControl'}

{$R *.dfm}

// Otevře soubor s body a připraví ho pro všechna okna.
//
// Vstup:      FileName - cesta k souboru .db s tabulkou Points
// Výstup:     nic; při chybě výjimka (hlášku ukáže Delphi)
// Předpoklad: soubor existuje a má tabulku Points (zakládá ji GeoSoft)
procedure TPointsDM.OpenFile(const FileName: string);
begin
  // 1. Zavřít starý soubor. Zavřou se tím i všechny tabulky a dotazy.
  Connection.Close;

  // 2. Nastavit nový soubor. Spojení se otevře samo při prvním dotazu.
  Connection.Database := FileName;
  try
    // 3. Založit indexy X a Y pro grafiku. IF NOT EXISTS: jen poprvé,
    //    při dalším otevření se nic nestane.
    Connection.ExecSQL('CREATE INDEX IF NOT EXISTS PointsX ON Points (X)');
    Connection.ExecSQL('CREATE INDEX IF NOT EXISTS PointsY ON Points (Y)');

    // 4. Otevřít tabulku bodů: SmartFetch přečte čísla všech bodů a první blok.
    PointsTable.Open;
  except
    // 5. Vadný soubor nenechat otevřený, okna ukážou "bez souboru"
    //    a chybu pošleme dál, hlášku ukáže Delphi.
    Connection.Close;
    Changed;
    raise;
  end;
end;

// Přesune kurzor seznamu na hledaný bod. Když bod není, přesune ho
// na nejbližší bod s větším číslem, případně na poslední bod seznamu.
//
// Vstup:      SearchedPointNumber - číslo hledaného bodu
// Výstup:     True = bod je v seznamu, False = není
// Předpoklad: seznam je otevřený, neprázdný a seřazený podle čísla bodu
function TPointsDM.GoNear(SearchedPointNumber: Int64): Boolean;
var
  SmallerPointsCount: Integer;   // počet bodů s menším číslem
  TargetRecNo: Integer;          // řádek, na který se skočí
begin
  // 1. Do dotazu FindQuery dosadit hledané číslo. Dotaz je v .dfm:
  //    SELECT count(*) FROM Points WHERE PointNumber < :Number
  FindQuery.ParamByName('Number').AsLargeInt := SearchedPointNumber;

  // 2. Spustit dotaz: SQLite spočítá přes index body s menším číslem.
  FindQuery.Open;
  try
    // 3. Výsledek je jeden řádek a jeden sloupec (Fields[0]).
    SmallerPointsCount := FindQuery.Fields[0].AsInteger;

    // 4. Seznam je seřazený, takže hledaný bod je hned za nimi:
    //    3 menší body = bod je na 4. řádku.
    TargetRecNo := SmallerPointsCount + 1;

    // 5. Číslo větší než všechna v seznamu: zůstat na posledním řádku.
    if TargetRecNo > PointsTable.RecordCount then
      TargetRecNo := PointsTable.RecordCount;

    // 6. Skok na řádek. Grid je napojený přes PointsSource, ukáže ho sám.
    PointsTable.RecNo := TargetRecNo;
  finally
    // 7. Dotaz zavřít vždy, i když nastala chyba.
    FindQuery.Close;
  end;

  // 8. Na řádku je hledané číslo? Pak bod existuje.
  Result := PointsTable.FieldByName('PointNumber').AsLargeInt = SearchedPointNumber;
end;

// Najde bod (tlačítko Najít v seznamu). Když bod není, kurzor zůstane, kde byl.
//
// Vstup:      SearchedPointNumber - číslo hledaného bodu
// Výstup:     True = bod nalezen a kurzor na něm, False = bod není
// Předpoklad: žádný; bez otevřeného souboru vrátí False
function TPointsDM.FindPoint(SearchedPointNumber: Int64): Boolean;
var
  OldRecNo: Integer;                 // řádek, kde kurzor stál
begin
  // 1. Bez souboru nebo bez bodů není co hledat.
  Result := False;
  if not PointsTable.Active or PointsTable.IsEmpty then
    Exit;

  // 2. Zapamatovat si, kde kurzor stojí.
  OldRecNo := PointsTable.RecNo;

  // 3. Skočit na místo, kde bod je (nebo by byl).
  Result := GoNear(SearchedPointNumber);

  // 4. Takový bod není: vrátit kurzor na původní řádek.
  if not Result then
    PointsTable.RecNo := OldRecNo;
end;

// Obnoví seznam po změně zvenku (SQL příkaz). PointsTable.Refresh vrací
// kurzor na začátek, proto si bod zapamatujeme a skočíme zpět.
//
// Vstup:      nic
// Výstup:     nic; okna se dozví o změně přes OnPointsChanged
// Předpoklad: žádný; bez otevřeného souboru nedělá nic
procedure TPointsDM.Refresh;
var
  CurrentPointNumber: Int64;         // bod pod kurzorem před obnovou
begin
  // 1. Bez souboru není co obnovovat.
  if not PointsTable.Active then
    Exit;

  // 2. Zapamatovat si číslo bodu pod kurzorem.
  CurrentPointNumber := PointsTable.FieldByName('PointNumber').AsLargeInt;

  // 3. Znovu načíst čísla bodů z databáze (kurzor skočí na začátek).
  //    Nikdy RefreshRecord: zkresluje 15místná čísla bodů.
  PointsTable.Refresh;

  // 4. Vrátit kurzor na bod; smazaný bod: na nejbližší další.
  if not PointsTable.IsEmpty then
    GoNear(CurrentPointNumber);

  // 5. Oznámit oknům, že se body změnily.
  Changed;
end;

// Přečte rozsah souřadnic všech bodů (pro pohled na všechny body).
// Souřadnice 0 (bod bez souřadnic) se nepočítá, pohled by jinak utekl k počátku.
//
// Vstup:      nic
// Výstup:     XMin, XMax, YMin, YMax - rozsah; True = soubor má body se souřadnicemi
// Předpoklad: soubor je otevřený
function TPointsDM.GetBounds(out XMin, XMax, YMin, YMax: Double): Boolean;
begin
  // 1. Spustit dotaz BoundsQuery (v .dfm): min a max X a Y, čte se z indexů.
  BoundsQuery.Open;
  try
    // 2. Prázdný výsledek: soubor nemá body se souřadnicemi.
    Result := not BoundsQuery.Fields[0].IsNull;
    if Result then
    begin
      // 3. Přečíst rozsah: sloupce jsou min X, max X, min Y, max Y.
      XMin := BoundsQuery.Fields[0].AsFloat;  XMax := BoundsQuery.Fields[1].AsFloat;
      YMin := BoundsQuery.Fields[2].AsFloat;  YMax := BoundsQuery.Fields[3].AsFloat;

      // 4. Zapamatovat si šířku a výšku pro volbu indexu v OpenArea.
      FWidthX := XMax - XMin;
      FWidthY := YMax - YMin;
    end;
  finally
    // 5. Dotaz zavřít vždy, i když nastala chyba.
    BoundsQuery.Close;
  end;
end;

// Otevře DrawTable jen s body v obdélníku okna grafiky.
//
// Vstup:      XMin, XMax, YMin, YMax - obdélník okna v souřadnicích S-JTSK
// Výstup:     otevřená DrawTable; zavírá ji ten, kdo kreslí
// Předpoklad: soubor je otevřený, GetBounds už proběhl (jinak index podle Y)
procedure TPointsDM.OpenArea(XMin, XMax, YMin, YMax: Double);
var
  FS: TFormatSettings;               // formát čísel pro SQL
  PartX, PartY: string;              // podmínky pro osy
begin
  // 1. Čísla do SQL vždy s tečkou (české Windows by daly čárku).
  FS := TFormatSettings.Invariant;

  // 2. Podmínky pro obě osy: bod musí být v obdélníku ze všech čtyř stran.
  PartX := Format('X BETWEEN %s AND %s', [FloatToStr(XMin, FS), FloatToStr(XMax, FS)]);
  PartY := Format('Y BETWEEN %s AND %s', [FloatToStr(YMin, FS), FloatToStr(YMax, FS)]);

  // 3. SQLite použije jen jeden index a užší pás sám nepozná. Index dostane
  //    strana okna, která je vůči rozsahu bodů užší; druhé ose ho "+" vypne
  //    a ta se jen dofiltruje. Násobení místo dělení: rozsah 0 nevadí.
  if (XMax - XMin) * FWidthY < (YMax - YMin) * FWidthX then
    PartY := '+' + PartY             // okno užší v X: index podle X
  else
    PartX := '+' + PartX;            // okno užší v Y: index podle Y

  // 4. Podmínku dát tabulce a otevřít ji: přijdou jen body v okně.
  DrawTable.FilterSQL := PartY + ' AND ' + PartX;
  DrawTable.Open;
end;

// Oznámí, že se body změnily. Datový modul okna nezná, zavolá jen metodu,
// kterou mu do OnPointsChanged dalo hlavní okno; to pak obnoví všechna okna.
procedure TPointsDM.Changed;
begin
  // Napojil se někdo? Bez napojení (např. v testu) se nic nevolá.
  if Assigned(FOnPointsChanged) then
    FOnPointsChanged(Self);
end;

// Bod se v PointsTable uložil nebo smazal (úprava v seznamu).
// Napojeno v .dfm na AfterPost i AfterDelete.
procedure TPointsDM.PointsTableAfterChange(DataSet: TDataSet);
begin
  Changed;
end;

end.
