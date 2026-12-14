unit DAC.Components.Controls.DBGrid.ClientDataSetUIA;

interface

implementation

uses
  Data.DB, Datasnap.DBClient, DAC.Components.Controls.DBGrid;

{ Optional adapter. Avoid a DataSnap dependency in Runtime and Design.
  Only already-loaded local pages can be represented independently. }
function CopyLocalPage(Source: TDataSet): TDataSet;
var S,Cursor: TClientDataSet;
begin
  Result := nil;
  if not (Source is TClientDataSet) then Exit;
  S := TClientDataSet(Source);
  if (S.State <> dsBrowse) or S.ControlsDisabled or S.Filtered or
     (S.ProviderName <> '') or (S.MasterSource <> nil) or
     (S.PacketRecords <> -1) or (S.RecordCount > 512) then Exit;
  Cursor := TClientDataSet.Create(nil);
  try
    Cursor.CloneCursor(S,False);
    Cursor.FetchOnDemand := False;
    Result := Cursor;
  except
    Cursor.Free;
    raise;
  end;
end;

initialization
  DACRegisterLocalPageReader(CopyLocalPage);
finalization
  DACRegisterLocalPageReader(nil);
end.
