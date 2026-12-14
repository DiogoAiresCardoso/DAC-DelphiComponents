unit DAC.Components.Accessibility.Model;

interface

uses
  System.SysUtils, System.Types, System.Generics.Collections;

type
  TDACOperation = (opInvoke, opToggle, opSelect, opExpand, opCollapse,
    opSetRange, opSetText, opScrollTo, opScrollIntoView, opResize);
  TDACAction = reference to procedure(Op: TDACOperation; const Key: string;
    X, Y: Double; const Text: string);
  TDACPatterns = set of (apInvoke, apToggle, apSelect, apSelection,
    apExpand, apRange, apValue, apGrid, apGridItem, apTable, apTableItem,
    apScroll, apScrollItem, apTransform);

  TDACAccessibleItem = class
  public
    Key, ID, Name, Help, Status, Value, Identity: string;
    Kind, Parent, Index, Serial, State, Row, Col, Rows, Cols: Integer;
    Bounds: TRect;
    Patterns: TDACPatterns;
    Enabled, ReadOnly, Selected, Focused, Focusable, Required, Multiple,
      IsControl, IsContent, Offscreen, Invalid: Boolean;
    Minimum, Maximum, Number, Step, ScrollX, ScrollY, ViewX, ViewY: Double;
    Act: TDACAction;
  end;

  TDACAccessibilityModel = class
  private
    FItems: TObjectList<TDACAccessibleItem>;
    FKeys: TDictionary<string, Integer>;
  public
    Root: TDACAccessibleItem;
    Origin: TPoint;
    Clip: TRect;
    constructor Create;
    destructor Destroy; override;
    function Add(const Key, Name: string; Kind: Integer; const R: TRect;
      Parent: Integer = 0): TDACAccessibleItem;
    function Find(const Key: string): TDACAccessibleItem;
    property Items: TObjectList<TDACAccessibleItem> read FItems;
  end;

  TDACDescribe = procedure(Control: TObject; Model: TDACAccessibilityModel);

const
  acButton = 50000;
  acCalendar = 50001;
  acCheckBox = 50002;
  acComboBox = 50003;
  acEdit = 50004;
  acListItem = 50007;
  acList = 50008;
  acProgress = 50012;
  acRadio = 50013;
  acSlider = 50015;
  acStatusBar = 50017;
  acText = 50020;
  acTip = 50022;
  acTree = 50023;
  acTreeItem = 50024;
  acGroup = 50026;
  acDataGrid = 50028;
  acDataItem = 50029;
  acPane = 50033;
  acHeader = 50034;
  acHeaderItem = 50035;

implementation

constructor TDACAccessibilityModel.Create;
begin
  inherited;
  FItems := TObjectList<TDACAccessibleItem>.Create;
  FKeys := TDictionary<string, Integer>.Create;
  Root := Add('', '', acPane, TRect.Empty, -1);
end;

destructor TDACAccessibilityModel.Destroy;
begin
  FItems.Free;
  FKeys.Free;
  inherited;
end;

function TDACAccessibilityModel.Add(const Key, Name: string; Kind: Integer;
  const R: TRect; Parent: Integer): TDACAccessibleItem;
begin
  Result := TDACAccessibleItem.Create;
  FItems.Add(Result);
  Result.Index := FItems.Count - 1;
  FKeys.Add(Key,Result.Index);
  Result.Key := Key;
  Result.Name := Name;
  Result.Kind := Kind;
  Result.Parent := Parent;
  Result.Bounds := R;
  Result.Bounds.Offset(Origin.X, Origin.Y);
  Result.Enabled := True;
  Result.IsControl := True;
  Result.IsContent := (Kind <> acHeader) and (Kind <> acHeaderItem);
  Result.Row := -1;
  Result.Col := -1;
  Result.ScrollX := -1;
  Result.ScrollY := -1;
  Result.ViewX := 100;
  Result.ViewY := 100;
  if Parent >= 0 then
  begin
    Result.Enabled := FItems[Parent].Enabled;
    Result.ID := Root.ID + '.' + Key;
    Result.Offscreen := Root.Offscreen or not Clip.IntersectsWith(Result.Bounds);
  end;
end;

function TDACAccessibilityModel.Find(const Key: string): TDACAccessibleItem;
var I: Integer;
begin
  if FKeys.TryGetValue(Key,I) then Result := FItems[I] else Result := nil;
end;

end.
