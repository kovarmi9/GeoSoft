program DBPoints;

// Zkušební program: seznam souřadnic v databázi SQLite (LiteDAC).

uses
  Vcl.Forms,
  PointsDataModule in 'PointsDataModule.pas' {PointsDM: TDataModule},
  MainForm in 'MainForm.pas' {DBPointsForm},
  TableWindow in 'TableWindow.pas' {TableForm},
  GraphicsWindow in 'GraphicsWindow.pas' {GraphicsForm},
  SqlWindow in 'SqlWindow.pas' {SqlForm};

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  // Všechna okna vzniknou hned při startu, menu je jen ukazuje.
  // Datový modul musí být první: okna na jeho komponenty odkazují v Object Inspectoru.
  // Hlavním oknem je první vytvořený formulář (datový modul se nepočítá).
  Application.CreateForm(TPointsDM, PointsDM);
  Application.CreateForm(TDBPointsForm, DBPointsForm);
  Application.CreateForm(TTableForm, TableForm);
  Application.CreateForm(TGraphicsForm, GraphicsForm);
  Application.CreateForm(TSqlForm, SqlForm);
  Application.Run;
end.
