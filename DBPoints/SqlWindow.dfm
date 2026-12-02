object SqlForm: TSqlForm
  Left = 0
  Top = 0
  Caption = 'SQL dotaz'
  ClientHeight = 441
  ClientWidth = 624
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  OnCreate = FormCreate
  TextHeight = 15
  object EditSQL: TMemo
    Left = 0
    Top = 0
    Width = 624
    Height = 120
    Align = alTop
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -13
    Font.Name = 'Consolas'
    Font.Style = []
    Lines.Strings = (
      'SELECT * FROM Points')
    ParentFont = False
    ScrollBars = ssBoth
    TabOrder = 0
  end
  object PanelRun: TPanel
    Left = 0
    Top = 120
    Width = 624
    Height = 41
    Align = alTop
    BevelOuter = bvNone
    TabOrder = 1
    object LabelResult: TLabel
      Left = 136
      Top = 13
      Width = 3
      Height = 15
    end
    object ButtonRun: TButton
      Left = 8
      Top = 8
      Width = 113
      Height = 25
      Caption = 'Spustit'
      TabOrder = 0
      OnClick = ButtonRunClick
    end
  end
  object ResultGrid: TDBGrid
    Left = 0
    Top = 161
    Width = 624
    Height = 280
    Align = alClient
    DataSource = ResultSource
    TabOrder = 2
    TitleFont.Charset = DEFAULT_CHARSET
    TitleFont.Color = clWindowText
    TitleFont.Height = -12
    TitleFont.Name = 'Segoe UI'
    TitleFont.Style = []
  end
  object Query: TLiteQuery
    Connection = PointsDM.Connection
    DataTypeMap = <
      item
        FieldName = 'Description'
        FieldType = ftWideString
        FieldLength = 32
      end>
    ReadOnly = True
    Left = 400
    Top = 280
  end
  object ResultSource: TDataSource
    DataSet = Query
    Left = 488
    Top = 280
  end
end
