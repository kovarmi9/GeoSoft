unit GraphicsWindow;

// Kresba bodů: čtou se jen body ve viditelném obdélníku a v paměti nezůstávají.
// S-JTSK: větší X = níž, větší Y = víc vlevo.
// Data: body ve výřezu a rozsah dává datový modul (PointsDM.OpenArea, GetBounds).

interface

uses
  System.SysUtils, System.Types, System.Classes, System.Math, Vcl.Graphics,
  Vcl.Controls, Vcl.Forms, Vcl.ExtCtrls, Data.DB, PointsDataModule;

type
  TGraphicsForm = class(TForm)
    PaintBox: TPaintBox;      // plocha na kreslení
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure PaintBoxPaint(Sender: TObject);
    procedure FormMouseWheel(Sender: TObject; Shift: TShiftState; WheelDelta: Integer;
      MousePos: TPoint; var Handled: Boolean);
    procedure PaintBoxMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure PaintBoxMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
    procedure PaintBoxMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
  private
    FLeftY: Double;           // Y na levém okraji okna
    FTopX: Double;            // X na horním okraji okna
    FScale: Double;           // pixelů na metr (0 = pohled zatím není)
    FDragFrom: TPoint;        // kde je myš při tažení (pixely)
    FDragging: Boolean;       // právě se táhne levým tlačítkem
    procedure FitAll;         // spočítá pohled na všechny body
    procedure PointsChanged(Sender: TObject);   // body se změnily: překreslit
  public
    procedure ShowAll;        // po otevření souboru: ukázat všechny body
  end;

var
  GraphicsForm: TGraphicsForm;   // okno Grafika

implementation

{$R *.dfm}

const
  MARGIN = 10;          // okraj kresby v pixelech
  MIN_SIZE = 1.0;       // nejmenší rozsah v metrech (soubor s jedním bodem)
  ZOOM_STEP = 1.25;     // zoom na jeden krok kolečka

// Při vzniku okna: překreslit po každé změně bodů (úprava v seznamu, SQL…)
procedure TGraphicsForm.FormCreate(Sender: TObject);
begin
  PointsDM.OnPointsChanged := PointsChanged;
end;

// Při zániku okna: odhlásit se (datový modul zaniká až po oknech)
procedure TGraphicsForm.FormDestroy(Sender: TObject);
begin
  PointsDM.OnPointsChanged := nil;
end;

procedure TGraphicsForm.PointsChanged(Sender: TObject);
begin
  PaintBox.Invalidate;              // nakreslí výřez znovu z databáze
end;

// Pohled na všechny body
procedure TGraphicsForm.FitAll;
var
  XMin, XMax, YMin, YMax: Double;   // rozsah souřadnic všech bodů
begin
  if not PointsDM.GetBounds(XMin, XMax, YMin, YMax) then
    Exit;                           // soubor nemá body se souřadnicemi

  // Měřítko, aby se vešla šířka (Y) i výška (X)
  FScale := Min((PaintBox.Width - 2 * MARGIN) / Max(YMax - YMin, MIN_SIZE),
                (PaintBox.Height - 2 * MARGIN) / Max(XMax - XMin, MIN_SIZE));
  // Střed bodů doprostřed okna
  FLeftY := (YMin + YMax) / 2 + PaintBox.Width / 2 / FScale;
  FTopX := (XMin + XMax) / 2 - PaintBox.Height / 2 / FScale;
end;

// Po otevření souboru: při příštím kreslení spočítat pohled znovu
procedure TGraphicsForm.ShowAll;
begin
  FScale := 0;                      // Paint pak zavolá FitAll
  PaintBox.Invalidate;              // překreslit
end;

// Překreslení (zoom, posun, změna velikosti okna)
procedure TGraphicsForm.PaintBoxPaint(Sender: TObject);
var
  YRight, XBottom: Double;          // pravý a dolní okraj okna v souřadnicích
  FieldX, FieldY: TField;           // sloupce X a Y
  PixelX, PixelY, Count: Integer;   // pozice bodu na obrazovce, počet bodů
begin
  Caption := 'Grafika';
  if not PointsDM.Connection.Connected then
    Exit;                           // není otevřený soubor
  if FScale = 0 then
    FitAll;                         // první kreslení: pohled na všechny body
  if FScale = 0 then
    Exit;                           // soubor nemá body

  // Viditelný obdélník → z databáze jen body v něm
  YRight := FLeftY - PaintBox.Width / FScale;
  XBottom := FTopX + PaintBox.Height / FScale;

  PaintBox.Canvas.Brush.Color := clBlack;   // barva teček
  Count := 0;
  PointsDM.OpenArea(FTopX, XBottom, YRight, FLeftY);   // body ve výřezu
  try
    FieldX := PointsDM.DrawTable.FieldByName('X');   // sloupce najít jednou
    FieldY := PointsDM.DrawTable.FieldByName('Y');
    while not PointsDM.DrawTable.Eof do
    begin
      PixelX := Round((FLeftY - FieldY.AsFloat) * FScale);   // větší Y → vlevo
      PixelY := Round((FieldX.AsFloat - FTopX) * FScale);    // větší X → níž
      PaintBox.Canvas.FillRect(Rect(PixelX - 1, PixelY - 1, PixelX + 2, PixelY + 2));  // tečka 3×3
      Inc(Count);
      PointsDM.DrawTable.Next;      // další bod, předchozí se zapomene
    end;
  finally
    PointsDM.DrawTable.Close;
  end;
  Caption := Format('Grafika – %d bodů v pohledu', [Count]);   // počet do titulku
end;

// Kolečko: zoom, místo pod myší zůstane na místě
procedure TGraphicsForm.FormMouseWheel(Sender: TObject; Shift: TShiftState;
  WheelDelta: Integer; MousePos: TPoint; var Handled: Boolean);
var
  Mouse: TPoint;                    // myš v pixelech kreslicí plochy
  X, Y: Double;                     // souřadnice pod myší
begin
  if FScale = 0 then
    Exit;                           // pohled ještě není
  Mouse := PaintBox.ScreenToClient(MousePos);
  Y := FLeftY - Mouse.X / FScale;   // souřadnice pod myší
  X := FTopX + Mouse.Y / FScale;

  if WheelDelta > 0 then
    FScale := FScale * ZOOM_STEP    // kolečko od sebe: přiblížit
  else
    FScale := FScale / ZOOM_STEP;   // k sobě: oddálit

  FLeftY := Y + Mouse.X / FScale;   // tu samou souřadnici zpět pod myš
  FTopX := X - Mouse.Y / FScale;
  PaintBox.Invalidate;              // překreslit
  Handled := True;                  // kolečko už nikdo jiný nezpracuje
end;

// Stisk levého tlačítka: začátek posunu
procedure TGraphicsForm.PaintBoxMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  FDragging := (Button = mbLeft) and (FScale <> 0);
  FDragFrom := Point(X, Y);
end;

// Pohyb myši s tlačítkem: posun pohledu
procedure TGraphicsForm.PaintBoxMouseMove(Sender: TObject; Shift: TShiftState; X, Y: Integer);
begin
  if not FDragging then
    Exit;                           // netáhne se
  FLeftY := FLeftY + (X - FDragFrom.X) / FScale;   // pixely → metry
  FTopX := FTopX - (Y - FDragFrom.Y) / FScale;
  FDragFrom := Point(X, Y);         // nové výchozí místo
  PaintBox.Invalidate;              // překreslit
end;

// Puštění tlačítka: konec posunu
procedure TGraphicsForm.PaintBoxMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  FDragging := False;
end;

end.
