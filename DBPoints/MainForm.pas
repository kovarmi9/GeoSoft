unit MainForm;

// Hlavní okno: menu a otevření souboru. Data jsou v datovém modulu PointsDM,
// ostatní okna jsou pohledy na ně.

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls, Vcl.Forms, Vcl.Menus, Vcl.Dialogs, PointsDataModule, TableWindow,
  GraphicsWindow, SqlWindow;

type
  TDBPointsForm = class(TForm)
    MainMenu: TMainMenu;           // hlavní menu
    MenuFile: TMenuItem;           // Soubor
    MenuOpen: TMenuItem;           // Soubor → Otevřít… (Ctrl+O)
    MenuView: TMenuItem;           // Zobrazit
    MenuTable: TMenuItem;          // Zobrazit → Tabulka bodů
    MenuGraphics: TMenuItem;       // Zobrazit → Grafika
    MenuSql: TMenuItem;            // Zobrazit → SQL dotaz
    OpenDialog: TOpenDialog;       // výběr souboru .db
    procedure FormCreate(Sender: TObject);
    procedure MenuOpenClick(Sender: TObject);
    procedure MenuTableClick(Sender: TObject);
    procedure MenuGraphicsClick(Sender: TObject);
    procedure MenuSqlClick(Sender: TObject);
  private
    procedure PointsChanged(Sender: TObject);
  public
    procedure OpenFile(const FileName: string);   // otevře soubor ve všech oknech
  end;

var
  DBPointsForm: TDBPointsForm;     // hlavní okno

implementation

{$R *.dfm}

// Při vzniku okna: změny bodů z datového modulu rozesílá hlavní okno
procedure TDBPointsForm.FormCreate(Sender: TObject);
begin
  PointsDM.OnPointsChanged := PointsChanged;
end;

// Body se změnily: každé okno se obnoví po svém
procedure TDBPointsForm.PointsChanged(Sender: TObject);
begin
  TableForm.PointsChanged;           // překreslit (data už obnovil datový modul)
  GraphicsForm.PointsChanged;        // překreslit z databáze
  SqlForm.PointsChanged;             // SELECT znovu
end;

// Soubor → Otevřít…
procedure TDBPointsForm.MenuOpenClick(Sender: TObject);
begin
  if OpenDialog.Execute then         // uživatel vybral soubor
    OpenFile(OpenDialog.FileName);
end;

// Otevře soubor: data v datovém modulu, pak se každé okno připraví
// na nový soubor po svém
procedure TDBPointsForm.OpenFile(const FileName: string);
begin
  Caption := 'DBPoints';             // titulek bez souboru (kdyby otevření selhalo)
  PointsDM.OpenFile(FileName);       // při chybě výjimka, dál se nepokračuje
  TableForm.FileOpened;              // smazat hledané číslo
  GraphicsForm.FileOpened;           // pohled na všechny body
  SqlForm.FileOpened;                // smazat starou hlášku
  Caption := 'DBPoints – ' + ExtractFileName(FileName);   // jméno souboru v titulku
end;

// Zobrazit → Tabulka bodů
procedure TDBPointsForm.MenuTableClick(Sender: TObject);
begin
  TableForm.Show;
end;

// Zobrazit → Grafika
procedure TDBPointsForm.MenuGraphicsClick(Sender: TObject);
begin
  GraphicsForm.Show;
end;

// Zobrazit → SQL dotaz
procedure TDBPointsForm.MenuSqlClick(Sender: TObject);
begin
  SqlForm.Show;
end;

end.
