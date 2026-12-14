unit DAC.Components.UIA.Host;

interface

uses
  Vcl.Controls, DAC.Components.Accessibility.Model;

{ Configure before the first control creates its window. }
function DacUIAToggleEventCount: Integer;
procedure DacUIAEnable(Enabled: Boolean);
procedure DacUIAFamily(ControlClass: TWinControlClass; Enabled: Boolean);
procedure DacUIAAttach(C: TWinControl; Describe: TDACDescribe);
procedure DacUIANativeLabel(Host,Editor: TWinControl; const Caption: string);
function DacUIAInstalled(C: TWinControl): Boolean;
procedure DacUIAChanged(C: TWinControl);

implementation

uses
  Winapi.Windows, Winapi.Messages, Winapi.ActiveX, Winapi.CommCtrl,
  Vcl.Forms, System.Classes, System.SysUtils, System.Types, System.Math, System.Variants,
  System.Generics.Collections, DAC.Components.UIA.Interop;

type
  TItem = TDACAccessibleItem;
  THost = class;
  EProvider = class(Exception)
    Code: HResult;
    constructor Create(AResult: HResult);
  end;

  TProvider = class(TInterfacedObject,
    IRawElementProviderSimple,
    IRawElementProviderFragment,
    IRawElementProviderFragmentRoot,
    IInvokeProvider,
    IToggleProvider,
    IExpandCollapseProvider,
    ISelectionProvider,
    ISelectionItemProvider,
    IRangeValueProvider,
    IValueProvider,
    IGridProvider,
    IGridItemProvider,
    ITableProvider,
    ITableItemProvider,
    IScrollProvider,
    IScrollItemProvider,
    ITransformProvider)
  private
    FHost: THost;
    FKeep: IInterface;
    FKey: string;
    FSerial: Integer;
    FNative: Boolean;
    function Item: TItem;
    function Other(I: Integer): TProvider;
    function ArrayOfItems(Mode: Integer): PSafeArray;
    procedure Act(Op: TDACOperation; X: Double = 0; Y: Double = 0;
      const S: string = '');
  public
    constructor Create(Host: THost; Node: TItem);
    function SafeCallException(ExceptObject: TObject; ExceptAddr: Pointer): HResult; override;
    function ProviderOptions: Integer; safecall;
    function GetPatternProvider(Id: Integer): IUnknown; safecall;
    function GetPropertyValue(Id: Integer): OleVariant; safecall;
    function HostRawElementProvider: IRawElementProviderSimple; safecall;
    function Navigate(Direction: Integer): IRawElementProviderFragment; safecall;
    function RuntimeId: PSafeArray; safecall;
    function Bounds: TUiaRect; safecall;
    function Embedded: PSafeArray; safecall;
    procedure SetFocus; safecall;
    function FragmentRoot: IRawElementProviderFragmentRoot; safecall;
    function AtPoint(X, Y: Double): IRawElementProviderFragment; safecall;
    function GetFocus: IRawElementProviderFragment; safecall;
    procedure Invoke; safecall;
    procedure Toggle; safecall;
    function ToggleState: Integer; safecall;
    procedure Expand; safecall;
    procedure Collapse; safecall;
    function ExpandState: Integer; safecall;
    function Selection: PSafeArray; safecall;
    function Multiple: LongBool; safecall;
    function SelectionRequired: LongBool; safecall;
    procedure Select; safecall;
    procedure AddToSelection; safecall;
    procedure RemoveFromSelection; safecall;
    function IsSelected: LongBool; safecall;
    function Container: IRawElementProviderSimple; safecall;
    procedure SetNumber(V: Double); safecall;
    function Number: Double; safecall;
    function RangeReadOnly: LongBool; safecall;
    function Maximum: Double; safecall;
    function Minimum: Double; safecall;
    function LargeStep: Double; safecall;
    function SmallStep: Double; safecall;
    procedure SetText(V: PWideChar); safecall;
    function Text: WideString; safecall;
    function TextReadOnly: LongBool; safecall;
    function Cell(R, C: Integer): IRawElementProviderSimple; safecall;
    function RowCount: Integer; safecall;
    function ColumnCount: Integer; safecall;
    function Row: Integer; safecall;
    function Col: Integer; safecall;
    function RowSpan: Integer; safecall;
    function ColSpan: Integer; safecall;
    function ContainingGrid: IRawElementProviderSimple; safecall;
    function RowHeaders: PSafeArray; safecall;
    function ColumnHeaders: PSafeArray; safecall;
    function Major: Integer; safecall;
    function RowHeaderItems: PSafeArray; safecall;
    function ColumnHeaderItems: PSafeArray; safecall;
    procedure Scroll(X, Y: Integer); safecall;
    procedure ScrollTo(X, Y: Double); safecall;
    function ScrollX: Double; safecall;
    function ScrollY: Double; safecall;
    function ViewX: Double; safecall;
    function ViewY: Double; safecall;
    function CanScrollX: LongBool; safecall;
    function CanScrollY: LongBool; safecall;
    procedure ScrollIntoView; safecall;
    procedure Move(X, Y: Double); safecall;
    procedure Resize(X, Y: Double); safecall;
    procedure Rotate(V: Double); safecall;
    function CanMove: LongBool; safecall;
    function CanResize: LongBool; safecall;
    function CanRotate: LongBool; safecall;
  end;

  TCommand = record
    Key: string;
    Serial: Integer;
  end;

  THost = class(TInterfacedObject)
  private
    W: HWND;
    NativeName: string;
    Control: TWinControl;
    Describe: TDACDescribe;
    Data: TDACAccessibilityModel;
    Root: IRawElementProviderSimple;
    Serial: Integer;
    Busy, Dirty, Posted: Boolean;
    Proxies: TDictionary<Integer,TProvider>;
    Commands: TQueue<TCommand>;
    function Alive: Boolean;
    procedure Update;
    procedure Diff(Old: TDACAccessibilityModel);
    procedure Schedule;
    procedure DispatchCommand;
    procedure Invalidate;
    procedure Detach;
  public
    destructor Destroy; override;
  end;

var
  GEnabled: Boolean = False;
  Excluded: TList<TWinControlClass>;
  Hosts: TDictionary<HWND,THost>;
  UpdateMessage: UINT;
  CountEvents: Integer;

function DacUIAToggleEventCount: Integer;
begin
  Result := CountEvents;
end;

procedure DescribeNative(Control: TObject; M: TDACAccessibilityModel);
begin
  M.Root.Kind := 0;
end;

procedure DacUIANativeLabel(Host,Editor: TWinControl; const Caption: string);
var H: THost;
begin
  if not DacUIAInstalled(Host) or (Editor = nil) or
    not Editor.HandleAllocated or (csDesigning in Host.ComponentState) then Exit;
  DacUIAAttach(Editor,DescribeNative);
  if Hosts.TryGetValue(Editor.Handle,H) then
  begin
    H.NativeName := Caption;
    H.Invalidate;
  end;
end;

constructor EProvider.Create(AResult: HResult);
begin
  inherited Create('UI Automation');
  Code := AResult;
end;

procedure DacUIAEnable(Enabled: Boolean);
begin
  GEnabled := Enabled;
end;

procedure DacUIAFamily(ControlClass: TWinControlClass; Enabled: Boolean);
begin
  Excluded.Remove(ControlClass);
  if not Enabled then Excluded.Add(ControlClass);
end;

function THost.Alive: Boolean;
begin
  Result := (W <> 0) and (GetCurrentThreadId = MainThreadID) and
    (Control <> nil) and Control.HandleAllocated and
    (Control.ComponentState * [csDesigning,csDestroying,csLoading] = []) and
    (Control.Handle = W);
end;

destructor THost.Destroy;
begin
  Data.Free;
  Proxies.Free;
  Commands.Free;
  inherited;
end;

procedure THost.Detach;
var Old: HWND; P: TProvider;
begin
  Old := W;
  W := 0;
  Hosts.Remove(Old);
  for P in Proxies.Values do P._Release;
  Proxies.Clear;
  Control := nil;
  Describe := nil;
  if Root <> nil then
  begin
    Root := nil;
    ReturnProvider(Old,0,0,nil);
  end;
end;

procedure THost.Schedule;
begin
  if not Posted and (W <> 0) then
    Posted := PostMessage(W, UpdateMessage, 0, 0);
end;

procedure THost.Invalidate;
begin
  if Data = nil then Exit;
  Dirty := True;
  Schedule;
end;

function DacUIAInstalled(C: TWinControl): Boolean;
begin
  Result := GEnabled and C.HandleAllocated and Hosts.ContainsKey(C.Handle);
end;

procedure DacUIAChanged(C: TWinControl);
var H: THost;
begin
  if GEnabled and (GetCurrentThreadId = MainThreadID) and (C <> nil) and
     C.HandleAllocated and Hosts.TryGetValue(C.Handle,H) then
    H.Invalidate;
end;

procedure THost.Update;
var M, Old: TDACAccessibilityModel; N, Previously: TItem;
    Proxy: TProvider; P: TWinControl; A, B: TRect;
begin
  if Busy or not Alive then Exit;
  if (Data <> nil) and not Dirty then
  begin
    // Moving the top-level window also moves its children without a child
    // WM_WINDOWPOSCHANGED. Keep fragment coordinates in screen pixels.
    if GetWindowRect(W,A) and EqualRect(A,Data.Root.Bounds) and
      (IsWindowVisible(W) or Data.Root.Offscreen) then Exit;
  end;
  Busy := True;
  Dirty := False;
  M := nil;
  try
    M := TDACAccessibilityModel.Create;
    M.Origin := Control.ClientToScreen(Point(0,0));
    GetWindowRect(W,A);
    M.Root.Bounds := A;
    M.Clip := A;
    M.Root.Enabled := True;
    P := Control;
    while (P <> nil) and P.HandleAllocated do
    begin
      M.Root.Enabled := M.Root.Enabled and P.Enabled and IsWindowEnabled(P.Handle);
      if P <> Control then
      begin
        GetWindowRect(P.Handle,B);
        M.Clip.Intersect(B);
      end;
      P := P.Parent;
    end;
    M.Root.Offscreen := not IsWindowVisible(W) or M.Clip.IsEmpty;
    M.Root.Focusable := Control.TabStop;
    M.Root.Focused := Winapi.Windows.GetFocus = W;
    M.Root.ID := Control.Name;
    M.Root.Help := Control.Hint;
    Describe(Control,M);
    if M.Root.Kind = 0 then
    begin
      M.Root.Name := NativeName;
      if Control.Parent <> nil then M.Root.ID := Control.Parent.Name + '.editor';
    end;
    if not Alive then Exit;
    Old := Data;
    for N in M.Items do
    begin
      Previously := nil;
      if Old <> nil then Previously := Old.Find(N.Key);
      if (Previously <> nil) and (Previously.Kind = N.Kind) and
         (Previously.Identity = N.Identity) then
        N.Serial := Previously.Serial
      else
      begin
        Inc(Serial);
        N.Serial := Serial;
      end;
    end;
    Data := M;
    M := nil;
    try
      if (Root = nil) or (Old = nil) or (Old.Root.Serial <> Data.Root.Serial) then
      begin
        Proxy := TProvider.Create(Self,Data.Root);
        Proxy._AddRef;
        Proxies.Add(Data.Root.Serial,Proxy);
        Root := Proxy;
      end;
      if (Old <> nil) and Listening() then Diff(Old);
    finally
      if Old <> nil then
        for N in Old.Items do
        begin
          Previously := Data.Find(N.Key);
          if ((Previously = nil) or (Previously.Serial <> N.Serial)) and
              Proxies.TryGetValue(N.Serial,Proxy) then
          begin
            Proxies.Remove(N.Serial);
            Proxy._Release;
          end;
        end;
      Old.Free;
    end;
  finally
    M.Free;
    Busy := False;
  end;
end;

procedure THost.Diff(Old: TDACAccessibilityModel);
var N, O: TItem; P: IRawElementProviderSimple; Structure: Boolean;

  procedure Changed(Id: Integer; const Before, After: OleVariant);
  begin
    if Alive and (Before <> After) then
    begin
      if Id = 30086 then Inc(CountEvents);
      RaiseProperty(P,Id,TVariantArg(Before),TVariantArg(After));
    end;
  end;

begin
  Structure := Data.Items.Count <> Old.Items.Count;
  for N in Data.Items do
  begin
    if not Alive then Exit;
    O := Old.Find(N.Key);
    if (O = nil) or (O.Serial <> N.Serial) then
    begin
      Structure := True;
      Continue;
    end;
    if (O.Index <> N.Index) or (O.Parent <> N.Parent) then Structure := True;
    if N.Index = 0 then P := Root else P := TProvider.Create(Self,N);
    Changed(30005,O.Name,N.Name);
    if N.Kind = 0 then Continue;
    Changed(30010,O.Enabled,N.Enabled);
    Changed(30022,O.Offscreen,N.Offscreen);
    Changed(30026,O.Status,N.Status);
    if apToggle in N.Patterns then Changed(30086,O.State,N.State);
    Changed(30013,O.Help,N.Help);
    Changed(30025,O.Required,N.Required);
    Changed(30103,not O.Invalid,not N.Invalid);
    if apScroll in N.Patterns then
    begin
      Changed(30053,O.ScrollX,N.ScrollX);
      Changed(30055,O.ScrollY,N.ScrollY);
    end;
    if apExpand in N.Patterns then Changed(30070,O.State,N.State);
    if apRange in N.Patterns then
    begin
      Changed(30047,O.Number,N.Number);
      Changed(30048,O.ReadOnly,N.ReadOnly);
      Changed(30049,O.Minimum,N.Minimum);
      Changed(30050,O.Maximum,N.Maximum);
    end;
    if apValue in N.Patterns then Changed(30045,O.Value,N.Value);
    if (apSelect in N.Patterns) and (O.Selected <> N.Selected) then
    begin
      Changed(30079,O.Selected,N.Selected);
      if Alive and N.Selected then RaiseEvent(P,20012)
      else if Alive then RaiseEvent(P,20011);
    end;
    if Alive and N.Focused and not O.Focused then RaiseEvent(P,20005);
  end;
  if Structure and Alive then RaiseStructure(Root,2,nil,0);
end;

procedure THost.DispatchCommand;
var Cmd: TCommand; N: TItem; Proc: TDACAction;
    P: IRawElementProviderSimple;
begin
  Posted := False;
  if not Alive then Exit;
  if Busy then
  begin
    Schedule;
    Exit;
  end;
  Update;
  if (Commands = nil) or (Commands.Count = 0) then Exit;
  Cmd := Commands.Dequeue;
  if Commands.Count > 0 then Schedule;
  N := Data.Find(Cmd.Key);
  if (N = nil) or (N.Serial <> Cmd.Serial) or not N.Enabled or
     not IsWindowVisible(W) or
     not (apInvoke in N.Patterns) then Exit;
  Proc := N.Act;
  P := TProvider.Create(Self,N);
  if Listening() then RaiseEvent(P,20009);
  if Alive and Assigned(Proc) then Proc(opInvoke,Cmd.Key,0,0,'');
  if Alive then Invalidate;
end;

function UiaProc(W: HWND; Msg: UINT; WP: WPARAM; LP: LPARAM;
  Id: UINT_PTR; Ref: DWORD_PTR): LRESULT; stdcall;
var H: THost; Keep: IInterface;
begin
  H := THost(Ref);
  if Msg = WM_NCDESTROY then
  begin
    RemoveWindowSubclass(W,@UiaProc,Id);
    H.Detach;
    H._Release;
  end
  else if (Msg = WM_GETOBJECT) and (Integer(LP) = UiaRootObjectId) then
  begin
    Keep := H;
    try
      if H.Alive and LoadUIA then
      begin
        H.Update;
        if H.Root <> nil then Exit(ReturnProvider(W,WP,LP,H.Root));
      end;
    except
      // The original window procedure remains available if UIA cannot start.
    end;
  end
  else if Msg = UpdateMessage then
  begin
    Keep := H;
    try H.DispatchCommand; except Application.HandleException(nil); end;
    Exit(0);
  end
  else if H.Data <> nil then
    case Msg of
      WM_SETFOCUS,WM_KILLFOCUS,WM_ENABLE,WM_WINDOWPOSCHANGED,WM_SHOWWINDOW,
      WM_SETTEXT,WM_VSCROLL,WM_HSCROLL,WM_MOUSEWHEEL,WM_KEYUP,WM_LBUTTONUP:
        H.Invalidate;
    end;
  Result := DefSubclassProc(W,Msg,WP,LP);
end;

procedure DacUIAAttach(C: TWinControl; Describe: TDACDescribe);
var H: THost; Exclusion: TWinControlClass;
begin
  if not GEnabled or (GetCurrentThreadId <> MainThreadID) or
     not C.HandleAllocated or (csDesigning in C.ComponentState) or
     (csDestroying in C.ComponentState) or (UpdateMessage = 0) then Exit;
  for Exclusion in Excluded do if C.InheritsFrom(Exclusion) then Exit;
  if Hosts.TryGetValue(C.Handle,H) then
  begin
    H.Describe := Describe;
    Exit;
  end;
  H := THost.Create;
  H._AddRef;
  H.Proxies := TDictionary<Integer,TProvider>.Create;
  H.W := C.Handle;
  H.Control := C;
  H.Describe := Describe;
  if SetWindowSubclass(H.W,@UiaProc,UINT_PTR(H),DWORD_PTR(H)) then
    Hosts.Add(H.W,H)
  else H._Release;
end;

constructor TProvider.Create(Host: THost; Node: TItem);
begin
  inherited Create;
  FHost := Host;
  FKeep := Host;
  FKey := Node.Key;
  FSerial := Node.Serial;
  FNative := Node.Kind = 0;
end;

function TProvider.SafeCallException(ExceptObject: TObject; ExceptAddr: Pointer): HResult;
begin
  if ExceptObject is EProvider then Result := EProvider(ExceptObject).Code
  else Result := E_FAIL;
end;

function TProvider.Item: TItem;
begin
  if not FHost.Alive then raise EProvider.Create(UIA_E_ELEMENTNOTAVAILABLE);
  FHost.Update;
  Result := FHost.Data.Find(FKey);
  if not FHost.Alive or (Result = nil) or (Result.Serial <> FSerial) then
    raise EProvider.Create(UIA_E_ELEMENTNOTAVAILABLE);
end;

function TProvider.Other(I: Integer): TProvider;
var N: TItem;
begin
  N := FHost.Data.Items[I];
  if not FHost.Proxies.TryGetValue(N.Serial,Result) then
  begin
    Result := TProvider.Create(FHost,N);
    Result._AddRef;
    FHost.Proxies.Add(N.Serial,Result);
  end;
end;

function TProvider.ArrayOfItems(Mode: Integer): PSafeArray;
var A: TList<Integer>; N, Cur: TItem; P: IRawElementProviderSimple; I: Integer;
begin
  Cur := Item;
  A := TList<Integer>.Create;
  try
    for N in FHost.Data.Items do
      case Mode of
        0: if N.Selected and (apSelect in N.Patterns) then A.Add(N.Index);
        1: if N.Kind = acHeaderItem then A.Add(N.Index);
        2: if (N.Kind = acHeaderItem) and (Cur.Col = N.Col) then A.Add(N.Index);
      end;
    Result := SafeArrayCreateVector(VT_UNKNOWN,0,A.Count);
    if Result = nil then raise EProvider.Create(E_OUTOFMEMORY);
    try
      for I := 0 to A.Count - 1 do
      begin
        P := Other(A[I]);
        if Failed(SafeArrayPutElement(Result,I,Pointer(P)^)) then
          raise EProvider.Create(E_FAIL);
      end;
    except
      SafeArrayDestroy(Result);
      raise;
    end;
  finally
    A.Free;
  end;
end;

procedure TProvider.Act(Op: TDACOperation; X, Y: Double; const S: string);
const
  Needs: array[TDACOperation] of TDACPatterns = (
    [apInvoke],[apToggle],[apSelect],[apExpand],[apExpand],[apRange],
    [apValue],[apScroll],[apScrollItem],[apTransform]);
var N: TItem; Proc: TDACAction; Cmd: TCommand;
begin
  N := Item;
  if not N.Enabled or not IsWindowVisible(FHost.W) then
    raise EProvider.Create(UIA_E_ELEMENTNOTENABLED);
  if (Op in [opExpand,opCollapse]) and (N.State = 3) then
    raise EProvider.Create(UIA_E_INVALIDOPERATION);
  if (N.Patterns * Needs[Op] = []) or not Assigned(N.Act) or
    (N.ReadOnly and (Op in [opSetRange,opSetText,opToggle,opSelect])) then
    raise EProvider.Create(UIA_E_INVALIDOPERATION);
  if IsNan(X) or IsNan(Y) or IsInfinite(X) or IsInfinite(Y) then
    raise EProvider.Create(E_INVALIDARG);
  if (Op = opSetRange) and ((X < N.Minimum) or (X > N.Maximum) or
    ((N.Step = 1) and (Frac(X) <> 0))) then
    raise EProvider.Create(E_INVALIDARG);
  if (Op = opExpand) and (N.State = 1) or (Op = opCollapse) and (N.State = 0) then Exit;
  if Op = opInvoke then
  begin
    Cmd.Key := FKey;
    Cmd.Serial := FSerial;
    if FHost.Commands = nil then FHost.Commands := TQueue<TCommand>.Create;
    FHost.Commands.Enqueue(Cmd);
    FHost.Schedule;
    Exit;
  end;
  Proc := N.Act;
  try
    Proc(Op,FKey,X,Y,S);
  finally
    FHost.Invalidate;
  end;
end;

function TProvider.ProviderOptions: Integer;
begin
  Result := 2 or $20; // ServerSideProvider, UseComThreading (VCL STA)
  if FNative then
    Result := Result or $8; // OverrideProvider, keep the native editor proxy
end;

function TProvider.GetPatternProvider(Id: Integer): IUnknown;
var N: TItem;
begin
  N := Item;
  Result := nil;
  case Id of
    10000: if apInvoke in N.Patterns then Result := Self as IInvokeProvider;
    10001: if apSelection in N.Patterns then Result := Self as ISelectionProvider;
    10002: if apValue in N.Patterns then Result := Self as IValueProvider;
    10003: if apRange in N.Patterns then Result := Self as IRangeValueProvider;
    10004: if apScroll in N.Patterns then Result := Self as IScrollProvider;
    10005: if apExpand in N.Patterns then Result := Self as IExpandCollapseProvider;
    10006: if apGrid in N.Patterns then Result := Self as IGridProvider;
    10007: if apGridItem in N.Patterns then Result := Self as IGridItemProvider;
    10010: if apSelect in N.Patterns then Result := Self as ISelectionItemProvider;
    10012: if apTable in N.Patterns then Result := Self as ITableProvider;
    10013: if apTableItem in N.Patterns then Result := Self as ITableItemProvider;
    10015: if apToggle in N.Patterns then Result := Self as IToggleProvider;
    10016: if apTransform in N.Patterns then Result := Self as ITransformProvider;
    10017: if apScrollItem in N.Patterns then Result := Self as IScrollItemProvider;
  end;
end;

function TProvider.GetPropertyValue(Id: Integer): OleVariant;
var N: TItem;
begin
  N := Item;
  Result := Unassigned;
  if N.Kind = 0 then
  begin
    if (Id = 30005) and (N.Name <> '') then Result := WideString(N.Name);
    if (Id = 30011) and (N.ID <> '') then Result := WideString(N.ID);
    Exit;
  end;
  case Id of
    30003: Result := N.Kind;
    30005: Result := WideString(N.Name);
    30008: Result := N.Focused;
    30009: Result := N.Focusable;
    30010: Result := N.Enabled;
    30011: if N.ID <> '' then Result := WideString(N.ID);
    30012: Result := WideString(FHost.Control.ClassName);
    30013: Result := WideString(N.Help);
    30016: Result := N.IsControl;
    30017: Result := N.IsContent;
    30022: Result := N.Offscreen;
    30025: Result := N.Required;
    30024: Result := WideString('VCL');
    30026: Result := WideString(N.Status);
    30103: Result := not N.Invalid;
  end;
end;

function TProvider.HostRawElementProvider: IRawElementProviderSimple;
begin
  Result := nil;
  if Item.Index = 0 then HostProvider(FHost.W,Result);
end;

function TProvider.Navigate(Direction: Integer): IRawElementProviderFragment;
var N, V: TItem; I, Delta, Parent: Integer;
begin
  N := Item;
  Result := nil;
  case Direction of
    0: begin
      if N.Parent >= 0 then Result := Other(N.Parent);
      Exit;
    end;
    1,2: begin
      if N.Parent < 0 then Exit;
      Parent := N.Parent;
      Delta := 3 - 2 * Direction;
      I := N.Index + Delta;
    end;
    3,4: begin
      Parent := N.Index;
      Delta := 7 - 2 * Direction;
      if Delta > 0 then I := N.Index + 1 else I := FHost.Data.Items.Count - 1;
    end;
  else Exit;
  end;
  while (I > Parent) and (I < FHost.Data.Items.Count) do
  begin
    V := FHost.Data.Items[I];
    if V.Parent = Parent then
    begin
      Result := Other(I);
      Exit;
    end;
    Inc(I,Delta);
  end;
end;

function TProvider.RuntimeId: PSafeArray;
var P: PInteger;
begin
  if Item.Index = 0 then Exit(nil);
  Result := SafeArrayCreateVector(VT_I4,0,2);
  if Result = nil then raise EProvider.Create(E_OUTOFMEMORY);
  P := Result.pvData;
  P^ := UiaAppendRuntimeId;
  Inc(P);
  P^ := FSerial;
end;

function TProvider.Bounds: TUiaRect;
var R: TRect;
begin
  R := Item.Bounds;
  Result.Left := R.Left;
  Result.Top := R.Top;
  Result.Width := R.Width;
  Result.Height := R.Height;
end;

procedure TProvider.SetFocus;
begin
  if not Item.Enabled then raise EProvider.Create(UIA_E_ELEMENTNOTENABLED);
  if not FHost.Control.CanFocus then raise EProvider.Create(UIA_E_INVALIDOPERATION);
  FHost.Control.SetFocus;
end;

function TProvider.AtPoint(X, Y: Double): IRawElementProviderFragment;
var I: Integer; N: TItem;
begin
  Item;
  Result := nil;
  for I := FHost.Data.Items.Count - 1 downto 0 do
  begin
    N := FHost.Data.Items[I];
    if not N.Offscreen and N.Bounds.Contains(Point(Floor(X),Floor(Y))) then
    begin
      Result := Other(I);
      Exit;
    end;
  end;
end;

function TProvider.GetFocus: IRawElementProviderFragment;
var N: TItem;
begin
  Item;
  Result := nil;
  for N in FHost.Data.Items do if N.Focused then Result := Other(N.Index);
end;

function TProvider.Cell(R, C: Integer): IRawElementProviderSimple;
var N: TItem;
begin
  Item;
  for N in FHost.Data.Items do
    if (N.Row = R) and (N.Col = C) and (apGridItem in N.Patterns) then
    begin
      Result := Other(N.Index);
      Exit;
    end;
  raise EProvider.Create(E_INVALIDARG);
end;

procedure TProvider.ScrollTo(X, Y: Double);
  procedure Validate(V, Current: Double);
  begin
    if V = -1 then Exit;
    if (V < 0) or (V > 100) then raise EProvider.Create(E_INVALIDARG);
    if Current < 0 then raise EProvider.Create(UIA_E_INVALIDOPERATION);
  end;
begin
  Validate(X,Item.ScrollX);
  Validate(Y,Item.ScrollY);
  Act(opScrollTo,X,Y);
end;

procedure TProvider.Scroll(X, Y: Integer);
  function Delta(V: Integer; Pos, Percent: Double): Double;
  begin
    if V = 2 then Exit(-1);
    if (V < 0) or (V > 4) then raise EProvider.Create(E_INVALIDARG);
    if Pos < 0 then raise EProvider.Create(UIA_E_INVALIDOPERATION);
    if Odd(V) then Percent := Percent / 10;
    Result := EnsureRange(Pos + Sign(V - 2)*Percent,0.0,100.0);
  end;
begin
  ScrollTo(Delta(X,Item.ScrollX,Item.ViewX),Delta(Y,Item.ScrollY,Item.ViewY));
end;

function TProvider.Embedded: PSafeArray;
begin
  Result := nil;
end;

function TProvider.FragmentRoot: IRawElementProviderFragmentRoot;
begin
  Item;
  Result := Other(0);
end;

procedure TProvider.Invoke;
begin
  Act(opInvoke);
end;

procedure TProvider.Toggle;
begin
  Act(opToggle);
end;

function TProvider.ToggleState: Integer;
begin
  Result := Item.State;
end;

procedure TProvider.Expand;
begin
  Act(opExpand);
end;

procedure TProvider.Collapse;
begin
  Act(opCollapse);
end;

function TProvider.ExpandState: Integer;
begin
  Result := Item.State;
end;

function TProvider.Selection: PSafeArray;
begin
  Result := ArrayOfItems(0);
end;

function TProvider.Multiple: LongBool;
begin
  Result := Item.Multiple;
end;

function TProvider.SelectionRequired: LongBool;
begin
  Result := Item.Required;
end;

procedure TProvider.Select;
begin
  Act(opSelect);
end;

procedure TProvider.AddToSelection;
begin
  if not Item.Selected then Act(opSelect);
end;

procedure TProvider.RemoveFromSelection;
begin
  if Item.Selected then raise EProvider.Create(UIA_E_INVALIDOPERATION);
end;

function TProvider.IsSelected: LongBool;
begin
  Result := Item.Selected;
end;

function TProvider.Container: IRawElementProviderSimple;
var N: TItem; I: Integer;
begin
  N := Item;
  I := N.Parent;
  while I >= 0 do
  begin
    if apSelection in FHost.Data.Items[I].Patterns then
    begin
      Result := Other(I);
      Exit;
    end;
    I := FHost.Data.Items[I].Parent;
  end;
  Result := nil;
  if (N.Kind = acRadio) and (FHost.Control.Parent <> nil) and
     FHost.Control.Parent.HandleAllocated then
    HostProvider(FHost.Control.Parent.Handle,Result);
end;

procedure TProvider.SetNumber(V: Double);
begin
  Act(opSetRange,V);
end;

function TProvider.Number: Double;
begin
  Result := Item.Number;
end;

function TProvider.RangeReadOnly: LongBool;
begin
  Result := Item.ReadOnly;
end;

function TProvider.Maximum: Double;
begin
  Result := Item.Maximum;
end;

function TProvider.Minimum: Double;
begin
  Result := Item.Minimum;
end;

function TProvider.LargeStep: Double;
begin
  Result := Item.Step * 10;
end;

function TProvider.SmallStep: Double;
begin
  Result := Item.Step;
end;

procedure TProvider.SetText(V: PWideChar);
begin
  Act(opSetText,0,0,V);
end;

function TProvider.Text: WideString;
begin
  Result := Item.Value;
end;

function TProvider.TextReadOnly: LongBool;
begin
  Result := Item.ReadOnly;
end;

function TProvider.RowCount: Integer;
begin
  Result := Item.Rows;
end;

function TProvider.ColumnCount: Integer;
begin
  Result := Item.Cols;
end;

function TProvider.Row: Integer;
begin
  Result := Item.Row;
end;

function TProvider.Col: Integer;
begin
  Result := Item.Col;
end;

function TProvider.RowSpan: Integer;
begin
  Result := 1;
end;

function TProvider.ColSpan: Integer;
begin
  Result := 1;
end;

function TProvider.ContainingGrid: IRawElementProviderSimple;
begin
  Result := FHost.Root;
end;

function TProvider.RowHeaders: PSafeArray;
begin
  Result := nil;
end;

function TProvider.ColumnHeaders: PSafeArray;
begin
  Result := ArrayOfItems(1);
end;

function TProvider.Major: Integer;
begin
  Result := 0;
end;

function TProvider.RowHeaderItems: PSafeArray;
begin
  Result := nil;
end;

function TProvider.ColumnHeaderItems: PSafeArray;
begin
  Result := ArrayOfItems(2);
end;

function TProvider.ScrollX: Double;
begin
  Result := Item.ScrollX;
end;

function TProvider.ScrollY: Double;
begin
  Result := Item.ScrollY;
end;

function TProvider.ViewX: Double;
begin
  Result := Item.ViewX;
end;

function TProvider.ViewY: Double;
begin
  Result := Item.ViewY;
end;

function TProvider.CanScrollX: LongBool;
begin
  Result := Item.ScrollX >= 0;
end;

function TProvider.CanScrollY: LongBool;
begin
  Result := Item.ScrollY >= 0;
end;

procedure TProvider.ScrollIntoView;
begin
  Act(opScrollIntoView);
end;

procedure TProvider.Move(X, Y: Double);
begin
  raise EProvider.Create(UIA_E_INVALIDOPERATION);
end;

procedure TProvider.Resize(X, Y: Double);
begin
  Act(opResize,X,Y);
end;

procedure TProvider.Rotate(V: Double);
begin
  raise EProvider.Create(UIA_E_INVALIDOPERATION);
end;

function TProvider.CanMove: LongBool;
begin
  Result := False;
end;

function TProvider.CanResize: LongBool;
begin
  Result := apTransform in Item.Patterns;
end;

function TProvider.CanRotate: LongBool;
begin
  Result := False;
end;

initialization
  Hosts := TDictionary<HWND,THost>.Create;
  Excluded := TList<TWinControlClass>.Create;
  UpdateMessage := RegisterWindowMessage('DAC.UIA.Dispatch.1');
finalization
  Excluded.Free;
  Hosts.Free;
end.
