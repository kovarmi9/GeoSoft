object DBPointsForm: TDBPointsForm
  Left = 0
  Top = 0
  Caption = 'DBPoints'
  ClientHeight = 441
  ClientWidth = 624
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Menu = MainMenu
  Position = poScreenCenter
  OnCreate = FormCreate
  TextHeight = 15
  object MainMenu: TMainMenu
    Left = 304
    Top = 200
    object MenuFile: TMenuItem
      Caption = 'Soubor'
      object MenuOpen: TMenuItem
        Caption = 'Otev'#345#237't'#8230
        ShortCut = 16463
        OnClick = MenuOpenClick
      end
    end
    object MenuView: TMenuItem
      Caption = 'Zobrazit'
      object MenuTable: TMenuItem
        Caption = 'Tabulka bod'#367
        OnClick = MenuTableClick
      end
      object MenuGraphics: TMenuItem
        Caption = 'Grafika'
        OnClick = MenuGraphicsClick
      end
      object MenuSql: TMenuItem
        Caption = 'SQL dotaz'
        OnClick = MenuSqlClick
      end
    end
  end
  object OpenDialog: TOpenDialog
    Filter = 'Datab'#225'ze SQLite (*.db)|*.db'
    Options = [ofHideReadOnly, ofFileMustExist, ofEnableSizing]
    Left = 472
    Top = 200
  end
end
