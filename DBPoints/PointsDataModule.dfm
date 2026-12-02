object PointsDM: TPointsDM
  Height = 480
  Width = 640
  object Connection: TLiteConnection
    Options.Direct = True
    LoginPrompt = False
    Left = 48
    Top = 32
  end
  object PointsTable: TLiteTable
    Connection = Connection
    DataTypeMap = <
      item
        FieldName = 'PointNumber'
        FieldType = ftLargeint
      end
      item
        FieldName = 'Description'
        FieldType = ftWideString
        FieldLength = 32
      end>
    Options.QueryRecCount = True
    Options.DefaultValues = True
    OrderFields = 'PointNumber'
    TableName = 'Points'
    SmartFetch.Enabled = True
    FetchRows = 100
    AfterPost = PointsTableAfterChange
    AfterDelete = PointsTableAfterChange
    Left = 144
    Top = 32
  end
  object PointsSource: TDataSource
    DataSet = PointsTable
    Left = 240
    Top = 32
  end
  object FindQuery: TLiteQuery
    Connection = Connection
    SQL.Strings = (
      'SELECT count(*) FROM Points WHERE PointNumber < :Number')
    Left = 144
    Top = 104
    ParamData = <
      item
        DataType = ftUnknown
        Name = 'Number'
        Value = nil
      end>
  end
  object DrawTable: TLiteTable
    Connection = Connection
    TableName = 'Points'
    FetchRows = 1000
    UniDirectional = True
    Left = 240
    Top = 104
  end
  object BoundsQuery: TLiteQuery
    Connection = Connection
    SQL.Strings = (
      'SELECT (SELECT min(X) FROM Points WHERE X > 0),'
      '       (SELECT max(X) FROM Points WHERE X > 0),'
      '       (SELECT min(Y) FROM Points WHERE Y > 0),'
      '       (SELECT max(Y) FROM Points WHERE Y > 0)')
    Left = 336
    Top = 104
  end
end
