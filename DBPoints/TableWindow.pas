unit TableWindow;

// Seznam bodů: jen uživatelské rozhraní. Data jsou v datovém modulu
// (grid a navigátor mají DataSource = PointsDM.PointsSource).

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls, Vcl.Forms, Vcl.Dialogs,
  Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.Grids, Vcl.DBGrids, Vcl.DBCtrls, Data.DB,
  PointsDataModule, Vcl.Buttons;

type
  TTableForm = class(TForm)
    PanelButtons: TPanel;          // spodní lišta
    Navigator: TDBNavigator;       // první, další, nový, smazat, uložit
    EditFind: TEdit;               // číslo hledaného bodu
    ButtonFind: TButton;           // Najít
    PointsGrid: TDBGrid;           // tabulka bodů na obrazovce (data nevlastní)
    procedure ButtonFindClick(Sender: TObject);
  public
    procedure FileOpened;          // nový soubor: smazat hledané číslo
    procedure PointsChanged;       // body se změnily: překreslit
  end;

var
  TableForm: TTableForm;         // okno Tabulka bodů

implementation

{$R *.dfm}

// Nový soubor (volá hlavní okno): hledané číslo ze starého souboru pryč.
// Grid ukáže nový soubor sám, ukazuje na PointsTable.
procedure TTableForm.FileOpened;
begin
  EditFind.Clear;
end;

// Body se změnily (volá hlavní okno). Data seznamu jsou PointsTable
// a tu datový modul obnovil sám, tady se jen překreslí.
procedure TTableForm.PointsChanged;
begin
  PointsGrid.EditorMode := False;    // editor buňky by ukazoval starý text
  PointsGrid.Invalidate;
end;

// Najít: skok na bod v datovém modulu, grid ho ukáže sám
procedure TTableForm.ButtonFindClick(Sender: TObject);
var
  Number: Int64;                   // hledané číslo bodu
begin
  if not PointsDM.PointsTable.Active then
    Exit;                          // soubor není otevřený
  if not TryStrToInt64(Trim(EditFind.Text), Number) then
    ShowMessage('Zadej číslo bodu.')                         // nezadal číslo
  else if not PointsDM.FindPoint(Number) then
    ShowMessage('Bod ' + IntToStr(Number) + ' nenalezen.');  // takový bod není
end;

end.
