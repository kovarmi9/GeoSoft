object TableForm: TTableForm
  Left = 0
  Top = 0
  Caption = 'Tabulka bod'#367
  ClientHeight = 441
  ClientWidth = 624
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  TextHeight = 15
  object PanelButtons: TPanel
    Left = 0
    Top = 400
    Width = 624
    Height = 41
    Align = alBottom
    TabOrder = 1
    object Navigator: TDBNavigator
      Left = 8
      Top = 8
      Width = 240
      Height = 25
      DataSource = PointsDM.PointsSource
      TabOrder = 0
    end
    object EditFind: TEdit
      Left = 262
      Top = 9
      Width = 121
      Height = 23
      TabOrder = 1
    end
    object ButtonFind: TButton
      Left = 389
      Top = 8
      Width = 75
      Height = 25
      Caption = 'Naj'#237't'
      Default = True
      TabOrder = 2
      OnClick = ButtonFindClick
    end
  end
  object PointsGrid: TDBGrid
    Left = 0
    Top = 0
    Width = 624
    Height = 400
    Align = alClient
    DataSource = PointsDM.PointsSource
    TabOrder = 0
    TitleFont.Charset = DEFAULT_CHARSET
    TitleFont.Color = clWindowText
    TitleFont.Height = -12
    TitleFont.Name = 'Segoe UI'
    TitleFont.Style = []
  end
end
