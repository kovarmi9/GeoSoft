object AddPointForm: TAddPointForm
  Left = 0
  Top = 0
  Caption = 'P'#345'idat bod'
  ClientHeight = 124
  ClientWidth = 534
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  KeyPreview = True
  OnCloseQuery = FormCloseQuery
  OnCreate = FormCreate
  OnShow = FormShow
  TextHeight = 15
  object lblWarning: TLabel
    AlignWithMargins = True
    Left = 8
    Top = 8
    Width = 518
    Height = 15
    Margins.Left = 8
    Margins.Top = 8
    Margins.Right = 8
    Align = alTop
    Font.Charset = DEFAULT_CHARSET
    Font.Color = clWindowText
    Font.Height = -12
    Font.Name = 'Segoe UI'
    Font.Style = [fsBold]
    ParentFont = False
  end
  object StringGrid: TGeoPointsGrid
    Left = 0
    Top = 26
    Width = 534
    Height = 57
    Align = alClient
    ColCount = 6
    FixedCols = 0
    RowCount = 2
    Options = [goFixedVertLine, goFixedHorzLine, goVertLine, goHorzLine, goRangeSelect, goColSizing, goEditing, goTabs]
    TabOrder = 0
    EnterEndBehavior = ebMoveFocusNext
    ColumnHeaders.Strings = (
      #268#237'slo bodu'
      'Y'
      'X'
      'Z'
      'Kvalita'
      'Popis')
    ColumnFilters = <
      item
        ReadOnly = True
      end
      item
        DataType = cdtExpression
      end
      item
        DataType = cdtExpression
      end
      item
        DataType = cdtExpression
      end
      item
        DataType = cdtInteger
        MaxLength = 1
        HasMinValue = True
        HasMaxValue = True
        MaxValue = 8.000000000000000000
      end
      item
        MaxLength = 32
      end>
    ColWidths = (
      120
      80
      80
      80
      80
      80)
  end
  object PanelButtons: TPanel
    Left = 0
    Top = 83
    Width = 534
    Height = 41
    Align = alBottom
    BevelOuter = bvNone
    TabOrder = 1
    object btnOK: TButton
      Left = 370
      Top = 8
      Width = 75
      Height = 25
      Anchors = [akTop, akRight]
      Caption = 'OK'
      ModalResult = 1
      TabOrder = 0
    end
    object btnCancel: TButton
      Left = 451
      Top = 8
      Width = 75
      Height = 25
      Anchors = [akTop, akRight]
      Caption = 'Zru'#353'it'
      ModalResult = 2
      TabOrder = 1
    end
  end
end
