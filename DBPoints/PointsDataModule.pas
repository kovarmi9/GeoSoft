unit PointsDataModule;

// Datový modul: jediné spojení a jediná upravitelná tabulka bodů.
// Okna jsou jen pohledy. Změny přes PointsTable se oznámí samy,
// změny "zvenku" (SQL, import, výpočty) končí voláním Refresh.
// Psané SQL programu je jen tady (okna ho nemají, kromě okna SQL dotaz).

interface

uses
  System.SysUtils, System.Classes, System.Math, Data.DB, MemDS, DBAccess, LiteAccess,
  LiteCall, LiteConsts;

type
  TPointsDM = class(TDataModule)
    Connection: TLiteConnection;   // spojení na soubor .db (režim Direct)
    PointsTable: TLiteTable;       // jediná upravitelná tabulka bodů (SmartFetch)
    PointsSource: TDataSource;     // spojka pro grid a navigátor
    FindQuery: TLiteQuery;         // pořadí bodu: počet bodů s menším číslem
    DrawTable: TLiteTable;         // grafika: body ve výřezu, čte jen dopředu
    BoundsQuery: TLiteQuery;       // grafika: rozsah souřadnic (všechny body)
    procedure PointsTableAfterChange(DataSet: TDataSet);   // AfterPost a AfterDelete
  private
    FOnPointsChanged: TNotifyEvent;   // kdo chce vědět o změně bodů (hlavní okno)
    FWidthX, FWidthY: Double;         // rozsah X a Y všech bodů (z GetBounds)
    function GoNear(Number: Int64): Boolean;
    procedure Changed;
  public
    procedure OpenFile(const FileName: string);   // otevře soubor a tabulku bodů
    function FindPoint(Number: Int64): Boolean;   // skok na bod, False = není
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

// Otevře soubor: indexy pro grafiku a tabulku bodů
procedure TPointsDM.OpenFile(const FileName: string);
begin
  Connection.Close;                  // zavře i tabulky a dotazy starého souboru
  Connection.Database := FileName;   // nový soubor
  try
    // Indexy pro grafiku (založí se jen poprvé)
    Connection.ExecSQL('CREATE INDEX IF NOT EXISTS PointsX ON Points (X)');
    Connection.ExecSQL('CREATE INDEX IF NOT EXISTS PointsY ON Points (Y)');
    PointsTable.Open;                // čísla bodů a první blok
  except
    Connection.Close;                // vadný soubor nenechat otevřený
    Changed;                         // okna ukážou "bez souboru"
    raise;                           // hlášku ukáže Delphi
  end;
end;

// Skok na místo, kde bod je (nebo by byl). Seznam je řazený podle čísla,
// takže počet bodů s menším číslem = pořadí. Spočítá ho index.
function TPointsDM.GoNear(Number: Int64): Boolean;
begin
  FindQuery.ParamByName('Number').AsLargeInt := Number;   // číslo do dotazu
  FindQuery.Open;
  try
    PointsTable.RecNo := Min(FindQuery.Fields[0].AsInteger + 1,   // pořadí,
                             PointsTable.RecordCount);            // nejvýš konec
  finally
    FindQuery.Close;
  end;
  Result := PointsTable.FieldByName('PointNumber').AsLargeInt = Number;   // je tam?
end;

// Najít bod (seznam i grafika). Když není, kurzor zůstane, kde byl.
function TPointsDM.FindPoint(Number: Int64): Boolean;
var
  OldRecNo: Integer;                 // kde kurzor stál
begin
  Result := False;
  if not PointsTable.Active or PointsTable.IsEmpty then
    Exit;                            // soubor není otevřený nebo nemá body
  OldRecNo := PointsTable.RecNo;
  Result := GoNear(Number);
  if not Result then
    PointsTable.RecNo := OldRecNo;   // takový bod není: zpět
end;

// Obnova po změně zvenku (SQL, import…). Refresh by kurzor vrátil na začátek,
// proto si bod zapamatujeme a skočíme zpět (smazaný bod: na nejbližší další).
procedure TPointsDM.Refresh;
var
  Number: Int64;                     // bod pod kurzorem
begin
  if not PointsTable.Active then
    Exit;                            // soubor není otevřený
  Number := PointsTable.FieldByName('PointNumber').AsLargeInt;
  PointsTable.Refresh;               // nikdy RefreshRecord: zkresluje čísla bodů
  if not PointsTable.IsEmpty then
    GoNear(Number);                  // zpět na bod
  Changed;
end;

// Rozsah souřadnic všech bodů, čte se z indexů X a Y.
// Souřadnice 0 (bod bez souřadnic) se nepočítá.
function TPointsDM.GetBounds(out XMin, XMax, YMin, YMax: Double): Boolean;
begin
  BoundsQuery.Open;                  // min a max X a Y
  try
    Result := not BoundsQuery.Fields[0].IsNull;   // soubor má body se souřadnicemi?
    if Result then
    begin
      XMin := BoundsQuery.Fields[0].AsFloat;  XMax := BoundsQuery.Fields[1].AsFloat;
      YMin := BoundsQuery.Fields[2].AsFloat;  YMax := BoundsQuery.Fields[3].AsFloat;
      FWidthX := XMax - XMin;        // pro volbu indexu v OpenArea
      FWidthY := YMax - YMin;
    end;
  finally
    BoundsQuery.Close;
  end;
end;

// Otevře DrawTable jen s body v obdélníku. Index se použije pro užší
// stranu okna (vůči rozsahu bodů), druhou osu "+" jen dofiltruje;
// SQLite to sám neumí, nemá statistiky rozsahů. Číslo do SQL vždy
// s tečkou (české Windows by daly čárku). Zavírá ten, kdo kreslí.
procedure TPointsDM.OpenArea(XMin, XMax, YMin, YMax: Double);
var
  FS: TFormatSettings;               // formát čísel pro SQL
  PartX, PartY: string;              // podmínky pro osy
begin
  FS := TFormatSettings.Invariant;
  PartX := Format('X BETWEEN %s AND %s', [FloatToStr(XMin, FS), FloatToStr(XMax, FS)]);
  PartY := Format('Y BETWEEN %s AND %s', [FloatToStr(YMin, FS), FloatToStr(YMax, FS)]);
  if (XMax - XMin) * FWidthY < (YMax - YMin) * FWidthX then
    PartY := '+' + PartY             // okno užší v X: index podle X
  else
    PartX := '+' + PartX;            // okno užší v Y: index podle Y
  DrawTable.FilterSQL := PartY + ' AND ' + PartX;
  DrawTable.Open;                    // dotaz na body ve výřezu
end;

// Oznámit, že se body změnily (hlavní okno to rozešle oknům)
procedure TPointsDM.Changed;
begin
  if Assigned(FOnPointsChanged) then
    FOnPointsChanged(Self);
end;

// Uložení nebo smazání bodu v PointsTable (ze seznamu, později z grafiky)
procedure TPointsDM.PointsTableAfterChange(DataSet: TDataSet);
begin
  Changed;
end;

end.
