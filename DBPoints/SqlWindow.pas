unit SqlWindow;

// Ukázka SQL dotazu nad otevřeným souborem.
// Spojení: Query má Connection = PointsDM.Connection.

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls,
  Vcl.ExtCtrls, Vcl.Grids, Vcl.DBGrids, Data.DB, MemDS, DBAccess, LiteAccess,
  LiteDataTypeMap, PointsDataModule;

type
  TSqlForm = class(TForm)
    EditSQL: TMemo;             // text dotazu
    PanelRun: TPanel;           // lišta s tlačítkem a výsledkem
    ButtonRun: TButton;         // Spustit
    LabelResult: TLabel;        // výsledek nebo chyba
    ResultGrid: TDBGrid;        // výsledek SELECTu na obrazovce
    ResultSource: TDataSource;  // spojka Query → grid
    Query: TLiteQuery;          // dotaz nad spojením PointsDM.Connection
    procedure FormCreate(Sender: TObject);
    procedure ButtonRunClick(Sender: TObject);
  public
    procedure FileOpened;       // nový soubor: smazat starou hlášku
    procedure PointsChanged;    // body se změnily: SELECT znovu
  end;

var
  SqlForm: TSqlForm;            // okno SQL dotaz

implementation

{$R *.dfm}

// Při vzniku okna: každé celé číslo jako 64 bitů (čísla bodů, i v max() apod.)
procedure TSqlForm.FormCreate(Sender: TObject);
begin
  Query.DataTypeMap.AddDBTypeRule(liteInteger, ftLargeint);
end;

// Nový soubor (volá hlavní okno): výsledek zavřel datový modul,
// smazat i hlášku ke starému souboru
procedure TSqlForm.FileOpened;
begin
  LabelResult.Caption := '';
end;

// Body se změnily jinde: otevřený výsledek SELECTu přečíst znovu (volá hlavní okno)
procedure TSqlForm.PointsChanged;
begin
  if not Query.Active then
    Exit;                           // není otevřený výsledek SELECTu
  Query.Refresh;                    // stejný SELECT znovu, kurzor zůstane
  LabelResult.Caption := 'Výsledek obnoven po změně bodů.';
end;

// Spustit
procedure TSqlForm.ButtonRunClick(Sender: TObject);
begin
  if not PointsDM.Connection.Connected then
  begin
    LabelResult.Caption := 'Nejdřív otevři soubor.';   // není otevřený soubor
    Exit;
  end;

  Query.Close;                      // zavřít předchozí výsledek
  Query.SQL.Text := EditSQL.Text;   // nový dotaz
  try
    PointsDM.PointsTable.CheckBrowseMode;   // rozpracovanou úpravu v seznamu nejdřív uložit
    Query.Execute;              // SELECT otevře výsledek, jiný příkaz se jen provede
  except
    on E: Exception do
    begin
      LabelResult.Caption := 'Chyba: ' + E.Message;   // hláška SQLite, program běží dál
      Exit;
    end;
  end;

  if Query.IsQuery then         // SELECT: výsledek je v gridu
    LabelResult.Caption := Format('Načteno %d řádků', [Query.RecordCount])
  else
  begin                         // INSERT, UPDATE, DELETE, CREATE…
    LabelResult.Caption := 'Provedeno.';
    PointsDM.Refresh;           // seznam i grafika uvidí změnu, kurzor zůstane
  end;
end;

end.
