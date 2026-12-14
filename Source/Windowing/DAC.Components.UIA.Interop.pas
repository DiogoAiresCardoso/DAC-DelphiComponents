unit DAC.Components.UIA.Interop;

interface

uses
  Winapi.Windows, Winapi.ActiveX;

const
  UiaRootObjectId = -25;
  UIA_E_ELEMENTNOTAVAILABLE = HRESULT($80040201);
  UIA_E_ELEMENTNOTENABLED = HRESULT($80040200);
  UIA_E_INVALIDOPERATION = HRESULT($80131509);
  UiaAppendRuntimeId = 3;

type
  { Windows SDK UIAutomationCore.h. Names in the implementation distinguish
    identically named methods with different COM signatures. }
  TUiaRect = record
    Left, Top, Width, Height: Double;
  end;
  IRawElementProviderFragmentRoot = interface;
  IRawElementProviderSimple = interface(IUnknown)
    ['{D6DD68D1-86FD-4332-8666-9ABEDEA2D24C}']
    function ProviderOptions: Integer; safecall;
    function GetPatternProvider(Id: Integer): IUnknown; safecall;
    function GetPropertyValue(Id: Integer): OleVariant; safecall;
    function HostRawElementProvider: IRawElementProviderSimple; safecall;
  end;

  IRawElementProviderFragment = interface(IUnknown)
    ['{F7063DA8-8359-439C-9297-BBC5299A7D87}']
    function Navigate(Direction: Integer): IRawElementProviderFragment; safecall;
    function RuntimeId: PSafeArray; safecall;
    function Bounds: TUiaRect; safecall;
    function Embedded: PSafeArray; safecall;
    procedure SetFocus; safecall;
    function FragmentRoot: IRawElementProviderFragmentRoot; safecall;
  end;

  IRawElementProviderFragmentRoot = interface(IUnknown)
    ['{620CE2A5-AB8F-40A9-86CB-DE3C75599B58}']
    function AtPoint(X, Y: Double): IRawElementProviderFragment; safecall;
    function GetFocus: IRawElementProviderFragment; safecall;
  end;

  IInvokeProvider = interface(IUnknown)
    ['{54FCB24B-E18E-47A2-B4D3-ECCBE77599A2}']
    procedure Invoke; safecall;
  end;

  IToggleProvider = interface(IUnknown)
    ['{56D00BD0-C4F4-433C-A836-1A52A57E0892}']
    procedure Toggle; safecall;
    function ToggleState: Integer; safecall;
  end;

  IExpandCollapseProvider = interface(IUnknown)
    ['{D847D3A5-CAB0-4A98-8C32-ECB45C59AD24}']
    procedure Expand; safecall;
    procedure Collapse; safecall;
    function ExpandState: Integer; safecall;
  end;

  ISelectionProvider = interface(IUnknown)
    ['{FB8B03AF-3BDF-48D4-BD36-1A65793BE168}']
    function Selection: PSafeArray; safecall;
    function Multiple: LongBool; safecall;
    function SelectionRequired: LongBool; safecall;
  end;

  ISelectionItemProvider = interface(IUnknown)
    ['{2ACAD808-B2D4-452D-A407-91FF1AD167B2}']
    procedure Select; safecall;
    procedure AddToSelection; safecall;
    procedure RemoveFromSelection; safecall;
    function IsSelected: LongBool; safecall;
    function Container: IRawElementProviderSimple; safecall;
  end;

  IRangeValueProvider = interface(IUnknown)
    ['{36DC7AEF-33E6-4691-AFE1-2BE7274B3D33}']
    procedure SetNumber(V: Double); safecall;
    function Number: Double; safecall;
    function RangeReadOnly: LongBool; safecall;
    function Maximum: Double; safecall;
    function Minimum: Double; safecall;
    function LargeStep: Double; safecall;
    function SmallStep: Double; safecall;
  end;

  IValueProvider = interface(IUnknown)
    ['{C7935180-6FB3-4201-B174-7DF73ADBF64A}']
    procedure SetText(V: PWideChar); safecall;
    function Text: WideString; safecall;
    function TextReadOnly: LongBool; safecall;
  end;

  IGridProvider = interface(IUnknown)
    ['{B17D6187-0907-464B-A168-0EF17A1572B1}']
    function Cell(R, C: Integer): IRawElementProviderSimple; safecall;
    function RowCount: Integer; safecall;
    function ColumnCount: Integer; safecall;
  end;

  IGridItemProvider = interface(IUnknown)
    ['{D02541F1-FB81-4D64-AE32-F520F8A6DBD1}']
    function Row: Integer; safecall;
    function Col: Integer; safecall;
    function RowSpan: Integer; safecall;
    function ColSpan: Integer; safecall;
    function ContainingGrid: IRawElementProviderSimple; safecall;
  end;

  ITableProvider = interface(IUnknown)
    ['{9C860395-97B3-490A-B52A-858CC22AF166}']
    function RowHeaders: PSafeArray; safecall;
    function ColumnHeaders: PSafeArray; safecall;
    function Major: Integer; safecall;
  end;

  ITableItemProvider = interface(IUnknown)
    ['{B9734FA6-771F-4D78-9C90-2517999349CD}']
    function RowHeaderItems: PSafeArray; safecall;
    function ColumnHeaderItems: PSafeArray; safecall;
  end;

  IScrollProvider = interface(IUnknown)
    ['{B38B8077-1FC3-42A5-8CAE-D40C2215055A}']
    procedure Scroll(X, Y: Integer); safecall;
    procedure ScrollTo(X, Y: Double); safecall;
    function ScrollX: Double; safecall;
    function ScrollY: Double; safecall;
    function ViewX: Double; safecall;
    function ViewY: Double; safecall;
    function CanScrollX: LongBool; safecall;
    function CanScrollY: LongBool; safecall;
  end;

  IScrollItemProvider = interface(IUnknown)
    ['{2360C714-4BF1-4B26-BA65-9B21316127EB}']
    procedure ScrollIntoView; safecall;
  end;

  ITransformProvider = interface(IUnknown)
    ['{6829DDC4-4F91-4FFA-B86F-BD3E2987CB4C}']
    procedure Move(X, Y: Double); safecall;
    procedure Resize(X, Y: Double); safecall;
    procedure Rotate(V: Double); safecall;
    function CanMove: LongBool; safecall;
    function CanResize: LongBool; safecall;
    function CanRotate: LongBool; safecall;
  end;

  TUiaReturn = function(W: HWND; WP: WPARAM; LP: LPARAM; const P: IRawElementProviderSimple): LRESULT; stdcall;
  TUiaHost = function(W: HWND; out P: IRawElementProviderSimple): HRESULT; stdcall;
  TUiaListening = function: BOOL; stdcall;
  TUiaRaise = function(const P: IRawElementProviderSimple; Id: Integer): HRESULT; stdcall;
  TUiaProperty = function(const P: IRawElementProviderSimple; Id: Integer;
    Before, After: TVariantArg): HRESULT; stdcall;
  TUiaStructure = function(const P: IRawElementProviderSimple; Kind: Integer;
    Id: PInteger; Count: Integer): HRESULT; stdcall;
var
  ReturnProvider: TUiaReturn;
  HostProvider: TUiaHost;
  Listening: TUiaListening;
  RaiseEvent: TUiaRaise;
  RaiseProperty: TUiaProperty;
  RaiseStructure: TUiaStructure;

function LoadUIA: Boolean;

implementation

var
  Module: HMODULE;
  Tried: Boolean;

function LoadUIA: Boolean;
var Path: array[0..MAX_PATH] of Char;
begin
  if not Tried then
  begin
    Tried := True;
    if GetSystemDirectory(Path,Length(Path)) > 0 then
      Module := LoadLibrary(PChar(string(Path) + '\UIAutomationCore.dll'));
    if Module <> 0 then
    begin
      @ReturnProvider := GetProcAddress(Module,'UiaReturnRawElementProvider');
      @HostProvider := GetProcAddress(Module,'UiaHostProviderFromHwnd');
      @Listening := GetProcAddress(Module,'UiaClientsAreListening');
      @RaiseEvent := GetProcAddress(Module,'UiaRaiseAutomationEvent');
      @RaiseProperty := GetProcAddress(Module,'UiaRaiseAutomationPropertyChangedEvent');
      @RaiseStructure := GetProcAddress(Module,'UiaRaiseStructureChangedEvent');
    end;
  end;
  Result := Assigned(ReturnProvider) and Assigned(HostProvider) and
    Assigned(Listening) and Assigned(RaiseEvent) and Assigned(RaiseProperty) and
    Assigned(RaiseStructure);
end;

initialization
finalization
  if Module <> 0 then FreeLibrary(Module);

end.
