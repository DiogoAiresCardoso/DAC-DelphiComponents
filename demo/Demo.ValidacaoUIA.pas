unit Demo.ValidacaoUIA;

interface

uses
  Demo.Principal;

procedure ValidateUIA(Form: TForm1);

implementation

uses
  Winapi.Windows, Winapi.ActiveX, System.SysUtils, System.Classes,
  System.IOUtils, System.Win.ComObj, System.Variants, System.Diagnostics,
  Vcl.Controls, Vcl.Forms, Demo.ValidacaoUIA.Cliente, DAC.Components.UIA.Host,
  DAC.Components.Controls.Button, DAC.Components.Controls.RadioButton;

type
  EProof = class(Exception);

  TPropertyObserver = class(TInterfacedObject,IUIAutomationPropertyChangedEventHandler)
  public
    Events,OnCount,OffCount: Integer;
    function Changed(const Sender: IUIAutomationElement; Id: Integer;
      NewValue: TVariantArg): HResult; stdcall;
  end;

  TGalleryClient = class(TThread)
  private
    FForm: TForm1;
    FTransient: TDACButton;
    FClicks: Integer;
    FUIA: IUIAutomation;
    FLog: TextFile;
    FBase, FFull: Boolean;
    FFailures, FPassed: Integer;
    procedure DisposeButton(Sender: TObject);
    procedure CheckLifetime;
    procedure CheckRadio(const E: IUIAutomationElement);
    procedure Finish(Sender: TObject);
    procedure Log(const S: string);
    procedure Require(Check: Boolean; const Reason: string);
    function Target(C: TWinControl): IUIAutomationElement;
    function Count(const Walker: IUIAutomationTreeWalker;
      const Root: IUIAutomationElement; Level: Integer): Integer;
    procedure Capture;
    procedure RunCases;
    function Child(const Parent: IUIAutomationElement; Kind: Integer;
      const ID: string = ''): IUIAutomationElement;
    procedure CheckNotification(const E: IUIAutomationElement);
    procedure CheckPicker(TimeMode: Boolean);
    procedure CheckModal;
    procedure CheckCase(N: Integer; C: TComponent);
    procedure Execute; override;
  end;

const
  Targets: array[1..32] of string = (
    'btnKindPrimary', 'demoCheck', 'demoToggle', 'Password',
    'GalleryTabs', 'demoRadio', 'demoSlider', 'demoProgress',
    'Price', 'CustomerCode', 'Notes', 'SelectionsPanel',
    'OverviewCards', 'viewOrders', 'Revenue', 'Badge3',
    'LoadingSpinner', 'StatusBar', 'demoToast', 'demoModal',
    'demoTooltip', 'Backdrop', 'Delivery', 'demoPeriodStart',
    'demoQuickPeriod', 'demoPagination', 'ManualTree', 'BoundTree',
    'demoDBGrid', 'demoBarChart', 'demoStatusTimeline', 'demoReportViewer');
  Classes: array[1..32] of string = (
    'TDACButton', 'TDACCheckBox', 'TDACToggleSwitch', 'TDACEdit',
    'TDACTabs', 'TDACRadioButton', 'TDACSlider', 'TDACProgress',
    'TDACNumericEdit', 'TDACButtonEdit', 'TDACMemo', 'TDACContainer',
    'TDACGridContainer', 'TDACScrollContainer', 'TDACSummaryCard', 'TDACBadge',
    'TDACLoading', 'TDACStatusBar', 'TDACToast', 'TDACModalDialog',
    'TDACTooltip', 'TDACBackdrop', 'TDACComboBox', 'TDACDateTimePicker',
    'TDACQuickPeriodPicker', 'TDACPagination', 'TDACTreeView', 'TDACDBTreeView',
    'TDACDBGrid', 'TDACChart', 'TDACStatusTimelineChart', 'TDACReportViewer');
  Cases: array[1..32] of string = (
    '1.1','1.2','1.3','1.4','1.5','2.1','2.2',
    '2.3','2.4','2.5','2.6','2.7','2.8','2.9',
    '2.10','2.11','2.12','2.13','2.14','2.15','2.16',
    '2.17','3.1','3.2','3.3','3.4','4.1','4.2',
    '5.1','6.1','6.2','6.3');
  Pages: array[1..32] of Integer = (
    1,3,3,2,0, 3,3,5,2,2,2, 3,0,7,0,5,5,0,6,6,6,6, 3,3,3,7,8,8,7,9,9,10);

procedure TGalleryClient.Log(const S: string);
begin
  Writeln(FLog, S);
  Flush(FLog);
end;

procedure TGalleryClient.Require(Check: Boolean; const Reason: string);
begin
  if not Check then raise EProof.Create(Reason);
end;

function TGalleryClient.Target(C: TWinControl): IUIAutomationElement;
var W: HWND;
begin
  W := 0;
  Synchronize(procedure
    begin
      if Assigned(C) and C.HandleAllocated then W := C.Handle;
    end);
  Require(W <> 0, 'no window');
  Result := FUIA.FromHandle(W);
  Require(Assigned(Result), 'missing UIA element');
end;

function TGalleryClient.Count(const Walker: IUIAutomationTreeWalker;
  const Root: IUIAutomationElement; Level: Integer): Integer;
var Child: IUIAutomationElement;
begin
  Require(Level < 40, 'navigation cycle');
  Child := Walker.First(Root);
  Result := 0;
  while Assigned(Child) do
  begin
    Inc(Result, 1 + Count(Walker, Child, Level + 1));
    Require(Result < 5000, 'unbounded subtree');
    Child := Walker.Next(Child);
  end;
end;

procedure TGalleryClient.Capture;
var I, R, C, V: Integer; W: HWND; E: IUIAutomationElement;
begin
  for I := 0 to 10 do
  begin
    Synchronize(procedure
      begin
        FForm.GalleryTabs.ActiveIndex := I;
        W := FForm.GalleryTabs.ActivePage.Handle;
      end);
    E := FUIA.FromHandle(W);
    Require(E <> nil, 'missing page');
    R := Count(FUIA.Raw, E, 0);
    Require(R > 0, 'empty UIA tree, show the gallery on the desktop');
    C := Count(FUIA.Controls, E, 0);
    V := Count(FUIA.Content, E, 0);
    Log(Format('page=%d raw=%d control=%d content=%d', [I,R,C,V]));
  end;
end;

function TGalleryClient.Child(const Parent: IUIAutomationElement;
  Kind: Integer; const ID: string): IUIAutomationElement;
var E: IUIAutomationElement;
begin
  E := FUIA.Raw.First(Parent);
  while E <> nil do
  begin
    if (E.Kind = Kind) and ((ID = '') or (E.Id = ID)) then Exit(E);
    E := FUIA.Raw.Next(E);
  end;
  raise EProof.Create('missing child ' + IntToStr(Kind));
end;

function TPropertyObserver.Changed(const Sender: IUIAutomationElement; Id: Integer;
  NewValue: TVariantArg): HResult;
begin
  if Id = 30086 then
  begin
    if NewValue.vt = VT_I4 then
    begin
      if NewValue.lVal = 1 then InterlockedIncrement(OnCount)
      else if NewValue.lVal = 0 then InterlockedIncrement(OffCount);
    end;
    InterlockedIncrement(Events);
  end;
  Result := S_OK;
end;

procedure TGalleryClient.CheckNotification(const E: IUIAutomationElement);
var Observer: TPropertyObserver; Ref: IUIAutomationPropertyChangedEventHandler;
    Parent: IUIAutomationElement;
    Id,I,Start: Integer;
begin
  Observer := TPropertyObserver.Create;
  Ref := Observer;
  Id := 30086;
  Start := DacUIAToggleEventCount;
  Parent := FUIA.Raw.Parent(E);
  FUIA.ListenProperties(Parent,4,nil,Ref,@Id,1);
  try
    Synchronize(procedure
      begin
        FForm.demoCheck.Checked := not FForm.demoCheck.Checked;
        FForm.demoCheck.Checked := FForm.demoCheck.Checked;
      end);
    for I := 1 to 50 do
    begin
      Sleep(20);
      if InterlockedCompareExchange(Observer.Events,0,0) > 0 then Break;
    end;
    Sleep(50);
    Log(Format('toggle events=%d raised=%d on=%d off=%d',
      [Observer.Events,DacUIAToggleEventCount - Start,Observer.OnCount,Observer.OffCount]));
    // Count both the provider call and the values delivered by UIAutomationCore.
    Require((DacUIAToggleEventCount - Start = 1) and
      (Observer.Events = 1) and ((Observer.OnCount = 1) or (Observer.OffCount = 1)),
      'property events');
  finally
    FUIA.UnlistenProperties(Parent,Ref);
    Synchronize(procedure begin FForm.demoCheck.Checked := not FForm.demoCheck.Checked; end);
  end;
end;

procedure TGalleryClient.CheckPicker(TimeMode: Boolean);
var E,B,D: IUIAutomationElement; W: HWND; I,Step: Integer;
    G: IUIAutomationGridPattern; A: IUIAutomationSelectionItemPattern;
    First: string;
begin
  W := 0;
  Step := 0;
  Synchronize(procedure
    begin
      if TimeMode then
      begin
        W := FForm.DeliveryTime.ActionButton.Handle;
        Step := FForm.DeliveryTime.TimeStepMinutes;
      end
      else W := FForm.demoPeriodStart.ActionButton.Handle;
    end);
  E := FUIA.FromHandle(W);
  (E.Pattern(10000) as IUIAutomationInvokePattern).Invoke;
  W := 0;
  try
    for I := 1 to 50 do
    begin
      Sleep(20);
      Synchronize(procedure
        var J: Integer; F: TCustomForm;
        begin
          for J := 0 to Screen.CustomFormCount - 1 do
          begin
            F := Screen.CustomForms[J];
            if (F.ClassName = 'TDACDateTimePickerPopup') and F.Visible then W := F.Handle;
          end;
        end);
      if W <> 0 then Break;
    end;
    Require(W <> 0,'open picker');
    E := FUIA.FromHandle(W);
    if TimeMode then
    begin
      Require(E.Kind = 50026,'time group');
      B := Child(E,50000);
      D := FUIA.Raw.Next(B);
      Require(D.Name = '+ ' + IntToStr(Step) + ' min','minute step');
      First := Child(E,50020).Name;
      (D.Pattern(10000) as IUIAutomationInvokePattern).Invoke;
      Sleep(80);
      Require(Child(E,50020).Name <> First,'time change');
    end
    else
    begin
      Require(E.Kind = 50001,'calendar');
      G := E.Pattern(10006) as IUIAutomationGridPattern;
      Require((E.Pattern(10012) <> nil) and (G.Cols = 7) and (G.Rows >= 4),'calendar table');
      B := G.Cell(1,1);
      A := B.Pattern(10010) as IUIAutomationSelectionItemPattern;
      A.Select;
      Require(A.Selected,'day selection');
    end;
  finally
    Synchronize(procedure
      begin
        if TimeMode then FForm.DeliveryTime.SimulatePopupKey(VK_ESCAPE)
        else FForm.demoPeriodStart.SimulatePopupKey(VK_ESCAPE);
      end);
  end;
end;

procedure TGalleryClient.DisposeButton(Sender: TObject);
begin
  Inc(FClicks);
  FreeAndNil(FTransient);
end;

procedure TGalleryClient.CheckLifetime;
var P: IUIAutomationInvokePattern; I: Integer; Removed,Unavailable: Boolean;
begin
  Synchronize(procedure
    begin
      FTransient := TDACButton.Create(FForm);
      FTransient.Caption := 'Finalizar';
      FTransient.SetBounds(0,0,120,32);
      FTransient.OnClick := DisposeButton;
      FTransient.Parent := FForm.btnKindPrimary.Parent;
    end);
  try
    P := Target(FTransient).Pattern(10000) as IUIAutomationInvokePattern;
    P.Invoke;
    Removed := False;
    for I := 1 to 80 do
    begin
      Sleep(10);
      Synchronize(procedure begin Removed := FTransient = nil; end);
      if Removed then Break;
    end;
    Require(Removed and (FClicks = 1),'callback lifetime');
    Unavailable := False;
    try P.Invoke;
    except on E: EOleSysError do Unavailable := Cardinal(E.ErrorCode) = $80040201; end;
    Require(Unavailable,'destroyed command');
  finally
    Synchronize(procedure begin FreeAndNil(FTransient); end);
  end;
end;

procedure TGalleryClient.CheckRadio(const E: IUIAutomationElement);
var Peer: TDACRadioButton; A,B: IUIAutomationSelectionItemPattern;
begin
  Require(E.Pattern(10015) = nil,'radio toggle');
  Synchronize(procedure
    begin
      Peer := TDACRadioButton.Create(FForm);
      Peer.Caption := 'Opcao adicional';
      Peer.SetBounds(0,0,160,30);
      Peer.Parent := FForm.demoRadio.Parent;
      Peer.Checked := True;
    end);
  try
    A := E.Pattern(10010) as IUIAutomationSelectionItemPattern;
    B := Target(Peer).Pattern(10010) as IUIAutomationSelectionItemPattern;
    A.Select;
    A.Select;
    Require(A.Selected and B.Selected,'radio isolation');
  finally
    Synchronize(procedure begin FreeAndNil(Peer); end);
  end;
end;

procedure TGalleryClient.CheckModal;
var E,B: IUIAutomationElement; W: HWND; I: Integer;
begin
  (Target(FForm.OpenModal).Pattern(10000) as IUIAutomationInvokePattern).Invoke;
  W := 0;
  try
    for I := 1 to 100 do
    begin
      Sleep(20);
      Synchronize(procedure
        var F: TCustomForm;
        begin
          F := Screen.ActiveCustomForm;
          if (F <> nil) and (F.ClassName = 'TConfirmacaoPedido') then W := F.Handle;
        end);
      if W <> 0 then Break;
    end;
    Require(W <> 0,'modal timeout');
    E := FUIA.FromHandle(W);
    Require((E.Kind = 50032) and (E.Pattern(10009) <> nil),'modal Window');
    B := Child(Child(E,50033,'Conteudo'),50000,'Cancelar');
    (B.Pattern(10000) as IUIAutomationInvokePattern).Invoke;
    for I := 1 to 100 do
    begin
      Sleep(20);
      if not IsWindow(W) then Exit;
    end;
    Require(False,'cancel timeout');
  finally
    Synchronize(procedure
      var F: TCustomForm;
      begin
        F := Screen.ActiveCustomForm;
        if (F <> nil) and (F.ClassName = 'TConfirmacaoPedido') then F.Close;
      end);
  end;
end;

procedure TGalleryClient.CheckCase(N: Integer; C: TComponent);
const
  Types: array[1..32] of Integer = (
    50000,50002,50000,50026,50018,50013,50015,50012,50026,50026,50026,
    50033,50033,50033,50026,50026,50033,50017,50026,50026,50022,0,
    50003,50026,50000,50026,50023,50023,50028,50026,50026,50033);
var E,B,D: IUIAutomationElement;
    T: IUIAutomationTogglePattern;
    A: IUIAutomationSelectionItemPattern;
    R: IUIAutomationRangeValuePattern;
    X: IUIAutomationExpandCollapsePattern;
    Grid: IUIAutomationGridPattern;
    Elements: IUIAutomationElementArray;
    Row,Col: Integer;
    Order: string; P: TPoint; RecordNo: Integer;
    Stale: IUIAutomationInvokePattern;
    OldStatus: string;
    I,Old: Integer; OK: Boolean; W: HWND;
begin
  if N = 22 then Log('service=Backdrop modal=Window');
  if C is TWinControl then
  begin
    E := Target(TWinControl(C));
    Log(Format('target=%s type=%d expected=%d', [Targets[N],E.Kind,Types[N]]));
    if not FBase then
    begin
      OldStatus := '';
      for I in [0,1,2,3,4,5,6,7,9,10,12,13,14,15,16,17] do
        if E.Pattern(10000 + I) <> nil then
          OldStatus := OldStatus + ' ' + IntToStr(10000 + I);
      Log('patterns=' + OldStatus);
    end;
  end;
  if FBase then
  begin
    if N = 1 then Require(E.Kind = 50033,'base button');
    if N = 5 then Require(E.Kind = 50018,'base native tabs');
    Exit;
  end;
  if N <> 22 then
  begin
    Require(E.Kind = Types[N],'control type');
    if N <> 5 then Require(E.Id = Targets[N],'AutomationId');
  end;
  case N of
    1: begin
      Require(E.Enabled and (E.Name = 'Salvar'),'button name');
      Synchronize(procedure
        begin P := FForm.btnKindPrimary.ClientToScreen(FForm.btnKindPrimary.ClientRect.CenterPoint); end);
      Require(FUIA.FromPoint(P).Id = E.Id,'point');
      E.SetFocus;
      Require(FUIA.Focused.Id = E.Id,'focus');
      Require((Target(FForm.SplitMain).Pattern(10000) <> nil) and
        (Target(FForm.SplitMenu).Pattern(10000) <> nil),'split buttons');
      (E.Pattern(10000) as IUIAutomationInvokePattern).Invoke;
      OK := False;
      for I := 1 to 50 do
      begin
        Sleep(10);
        Synchronize(procedure
          begin OK := Pos('Salvar',FForm.StatusBar.LeftText) <> 0; end);
        if OK then Break;
      end;
      Require(OK,'invoke effect');
      Synchronize(procedure begin FForm.btnKindPrimary.Loading := True; end);
      try
        Require(not E.Enabled,'loading');
      finally
        Synchronize(procedure begin FForm.btnKindPrimary.Loading := False; end);
      end;
      CheckLifetime;
    end;
    2,3: begin
      Require(E.Pattern(10000) = nil,'unexpected Invoke');
      T := E.Pattern(10015) as IUIAutomationTogglePattern;
      if N = 2 then CheckNotification(E);
      Old := T.State;
      T.Toggle;
      Require(Old <> T.State,'toggle');
      T.Toggle;
      Require(Old = T.State,'restore');
    end;
    4,9,10,11,24: begin
      Require((E.Name <> '') and (E.Pattern(10002) = nil),'editor host');
      Synchronize(procedure
        begin
          case N of
            4: W := FForm.Password.EditControl.Handle;
            9: W := FForm.Price.EditControl.Handle;
            10: W := FForm.CustomerCode.EditControl.Handle;
            11: W := FForm.Notes.MemoControl.Handle;
            24: W := FForm.demoPeriodStart.EditControl.Handle;
          end;
        end);
      B := FUIA.FromHandle(W);
      Require((B.Kind = 50004) or ((N = 11) and (B.Kind = 50030)),'native editor');
      Log(Format('native type=%d named=%s',[B.Kind,BoolToStr(B.Name=E.Name,True)]));
      Require(B.Name = E.Name,'native label');
      if N = 4 then
      begin
        Require(Boolean(B.Prop(30019)),'password flag');
        OK := False;
        try OK := VarToStr(B.Prop(30045)) = '';
        except on EOleSysError do OK := True; end;
        Require(OK,'password exposure');
        if B.Pattern(10002) <> nil then
        begin
          OK := False;
          try OK := (B.Pattern(10002) as IUIAutomationValuePattern).Value = '';
          except on EOleSysError do OK := True; end;
          Require(OK,'password Value');
        end;
      end
      else Require((B.Pattern(10002) <> nil) or (B.Pattern(10014) <> nil),'text access');
      if N = 10 then
      begin
        B := Child(E,50000);
        (B.Pattern(10000) as IUIAutomationInvokePattern).Invoke;
        Sleep(60);
        Synchronize(procedure begin OK := FForm.CustomerCode.Text = '1001'; end);
        Require(OK,'lookup');
      end;
      if N = 24 then
      begin
        Require(Child(E,50000).Pattern(10000) <> nil,'calendar button');
        CheckPicker(False);
        CheckPicker(True);
      end;
    end;
    5: begin
      Require(E.Pattern(10001) <> nil,'tab selection');
      B := Child(E,50019);
      Require(B.Pattern(10000) = nil,'tab Invoke');
      A := B.Pattern(10010) as IUIAutomationSelectionItemPattern;
      A.Select;
      Require(A.Selected,'tab item');
      I := 0;
      while B <> nil do
      begin
        if B.Kind = 50019 then Inc(I);
        B := FUIA.Raw.Next(B);
      end;
      Require(I = 11,'tab count');
    end;
    6: CheckRadio(E);
    7,8: begin
      R := E.Pattern(10003) as IUIAutomationRangeValuePattern;
      Require(R.ReadOnly = (N = 8),'range access');
      Old := Round(R.Value);
      OK := False;
      try R.SetValue(42.5);
      except on EOleSysError do OK := True; end;
      Require(OK and (Old = R.Value),'invalid range accepted');
      if N = 7 then
      begin
        R.SetValue(42);
        Require(R.Value = 42,'range write');
        R.SetValue(Old);
      end;
    end;
    12: Require(Child(E,50003).Name <> '','selection group');
    13,14: Require((E.Pattern(10006) = nil) and (Count(FUIA.Controls,E,0) > 0),'pane');
    15: Require(Child(E,50020).Name <> '','card value');
    16: Require(Child(E,50000).Pattern(10000) <> nil,'close badge');
    17: begin
      Require(not Boolean(E.Prop(30017)) and (E.Pattern(10003) = nil),'decoration');
      T := Target(FForm.Animate).Pattern(10015) as IUIAutomationTogglePattern;
      Old := T.State;
      T.Toggle;
      Synchronize(procedure
        begin
          OK := (FForm.LoadingSpinner.Active = (Old = 0)) and
            (FForm.LoadingDots.Active = (Old = 0)) and
            (FForm.LoadingSkeleton.Active = (Old = 0));
        end);
      T.Toggle;
      Require(OK and (T.State = Old),'indicator state');
    end;
    18: Require(Child(E,50020,'StatusBar.left').Name <> '','status text');
    19,20: Require((E.Name <> '') and (Child(E,50020).Name <> '') and
      (E.Pattern(10009) = nil),'message');
    21: Require((E.Name <> '') and (VarToStr(Target(FForm.TipTarget).Prop(30013)) =
      E.Name),'tooltip help');
    22: CheckModal;
    23,25: begin
      X := E.Pattern(10005) as IUIAutomationExpandCollapsePattern;
      X.Expand;
      try
        Require(X.State = 1,'expand');
        if N = 23 then
        begin
          D := Child(E,50008);
          B := FUIA.Raw.Next(Child(D,50007));
          A := B.Pattern(10010) as IUIAutomationSelectionItemPattern;
          A.Select;
          Require(A.Selected,'combo selection');
          Elements := (E.Pattern(10001) as IUIAutomationSelectionPattern).Selection;
          Require((Elements <> nil) and (Elements.Count = 1) and
            (Elements.Element(0).Id = B.Id),'combo selection array');
        end;
      finally
        X.Collapse;
      end;
      Require(X.State = 0,'collapse');
    end;
    26: Require(Child(E,50000).Pattern(10000) <> nil,'page command');
    27,28: begin
      Require(E.Pattern(10001) <> nil,'tree selection');
      B := Child(E,50024);
      Require(B.Name <> '','node');
      X := B.Pattern(10005) as IUIAutomationExpandCollapsePattern;
      Old := X.State;
      if Old <> 3 then
      begin
        X.Expand;
        Require((X.State = 1) and (Child(B,50024).Name <> ''),'tree expand');
        X.Collapse;
        Require(X.State = 0,'tree collapse ' + IntToStr(X.State));
        if Old = 1 then X.Expand;
      end;
      A := B.Pattern(10010) as IUIAutomationSelectionItemPattern;
      A.Select;
      Require(A.Selected,'tree select');
    end;
    29: begin
      Synchronize(procedure begin RecordNo := FForm.OrdersData.RecNo; end);
      Grid := E.Pattern(10006) as IUIAutomationGridPattern;
      Log(Format('grid rows=%d cols=%d',[Grid.Rows,Grid.Cols]));
      Require((E.Pattern(10012) <> nil) and (Grid.Rows = 10) and (Grid.Cols = 6),'table');
      B := Child(E,50034);
      Require(Child(B,50035).Name = 'Pedido','header');
      Elements := (E.Pattern(10012) as IUIAutomationTablePattern).ColHeaders;
      Require((Elements <> nil) and (Elements.Count = Grid.Cols) and
        (Elements.Element(0).Name = 'Pedido'),'header array');
      for Row := 0 to Grid.Rows - 1 do
        for Col := 0 to Grid.Cols - 1 do
        begin
          B := Grid.Cell(Row,Col);
          Require((B.Pattern(10007) <> nil) and (B.Pattern(10013) <> nil),'cell');
        end;
      Require(Grid.Cell(9,0).Name = '1010','offscreen order');
      Order := Grid.Cell(0,0).Name;
      Require(Order <> '','order reference');
      Synchronize(procedure
        begin OK := RecordNo = FForm.OrdersData.RecNo; end);
      Require(OK,'cursor moved by read');
      B := Child(Grid.Cell(0,Grid.Cols - 1),50000);
      (B.Pattern(10000) as IUIAutomationInvokePattern).Invoke;
      Sleep(80);
      Synchronize(procedure
        begin OK := Pos('Pedido ' + Order,FForm.StatusBar.LeftText) <> 0; end);
      Require(OK,'order context');
      (Grid.Cell(9,0).Pattern(10017) as IUIAutomationScrollItemPattern).ScrollIntoView;
      for I := 1 to 80 do
      begin
        Sleep(15);
        if (Grid.Rows = 10) and not Boolean(Grid.Cell(9,0).Prop(30022)) then Break;
      end;
      Require((Grid.Rows = 10) and (Grid.Cell(9,0).Name = '1010') and
        not Boolean(Grid.Cell(9,0).Prop(30022)),'scroll to order');
      B := Child(Grid.Cell(9,Grid.Cols - 1),50000);
      Stale := B.Pattern(10000) as IUIAutomationInvokePattern;
      D := Target(FForm.demoPagination);
      B := Child(D,50000);
      while (B <> nil) and (B.Name <> 'Ultima') do B := FUIA.Raw.Next(B);
      Require(B <> nil,'last page command');
      (B.Pattern(10000) as IUIAutomationInvokePattern).Invoke;
      for I := 1 to 80 do
      begin
        Sleep(15);
        if Grid.Rows = 2 then Break;
      end;
      Log(Format('last page rows=%d',[Grid.Rows]));
      Require((Grid.Rows = 2) and (Grid.Cell(0,0).Name = '1081'),'last page');
      OK := False;
      try Stale.Invoke;
      except on Ex: EOleSysError do OK := Cardinal(Ex.ErrorCode) = $80040201; end;
      Require(OK,'stale row reference');
    end;
    30: begin
      Require((Count(FUIA.Raw,E,0) > 0) and
        (Count(FUIA.Raw,Target(FForm.demoLineChart),0) > 0) and
        (Count(FUIA.Raw,Target(FForm.demoAreaChart),0) > 0) and
        (Count(FUIA.Raw,Target(FForm.demoDoughnutChart),0) > 0),'chart marks');
      Synchronize(procedure begin FForm.GalleryTabs.ActiveIndex := 0; end);
      Require((Count(FUIA.Raw,Target(FForm.OverviewSeries),0) > 0) and
        (Count(FUIA.Raw,Target(FForm.DeliveryChart),0) > 0),'overview charts');
    end;
    31: Require((Child(E,50020).Name <> '') and (E.Pattern(10001) = nil),'timeline');
    32: begin
      Require((Count(FUIA.Raw,E,0) = 7) and (E.Pattern(10014) = nil),'preview');
      OldStatus := VarToStr(E.Prop(30026));
      (Target(FForm.NextPage).Pattern(10000) as IUIAutomationInvokePattern).Invoke;
      Sleep(80);
      Require(OldStatus <> VarToStr(E.Prop(30026)),'preview index');
      OldStatus := VarToStr(E.Prop(30026));
      (Target(FForm.ZoomIn).Pattern(10000) as IUIAutomationInvokePattern).Invoke;
      Sleep(80);
      Require(OldStatus <> VarToStr(E.Prop(30026)),'preview zoom');
    end;
  end;
end;

procedure TGalleryClient.RunCases;
var N: Integer; C: TComponent; Timer: TStopwatch;
begin
  for N := Low(Targets) to High(Targets) do
  try
    Timer := TStopwatch.StartNew;
    Log('case=' + Cases[N] + ' class=' + Classes[N]);
    Synchronize(procedure
      begin
        FForm.GalleryTabs.ActiveIndex := Pages[N];
        if N = 21 then FForm.demoTooltip.ShowForTarget;
        C := FForm.FindComponent(Targets[N]);
        Require((C <> nil) and (C.ClassName = Classes[N]), 'wrong DFM binding');
      end);
    CheckCase(N, C);
    if not FBase then
    begin
      Inc(FPassed);
      Log(Format('PASS %s ms=%d',[Classes[N],Timer.ElapsedMilliseconds]));
    end;
  except
    on E: Exception do
    begin
      Inc(FFailures);
      // Do not write arbitrary COM or data exception messages into reports.
      if E is EProof then Log('FAIL ' + Classes[N] + ' ' + E.Message)
      else if E is EOleSysError then Log('FAIL ' + Classes[N] + ' HRESULT ' +
        IntToHex(EOleSysError(E).ErrorCode, 8))
      else Log('FAIL ' + Classes[N] + ' ' + E.ClassName);
    end;
  end;
end;

procedure TGalleryClient.Execute;
var Dir, FileName,Mode: string; Watch: TStopwatch; DPI: Integer;
begin
  FBase := FindCmdLineSwitch('uia-base');
  FFull := FindCmdLineSwitch('uia-completo');
  if FindCmdLineSwitch('evidencias-locais') then Dir := GetCurrentDir
  else Dir := ExtractFilePath(ParamStr(0));
  if FBase then FileName := 'ValidacaoUIA-base.log'
  else FileName := 'ValidacaoUIA.log';
  AssignFile(FLog, TPath.Combine(Dir,FileName));
  Rewrite(FLog);
  try
    try
      Require(not (FBase and FFull), 'conflicting modes');
      Watch := TStopwatch.StartNew;
      Log('Demo UIA Win32 pid=' + IntToStr(GetCurrentProcessId));
      Mode := 'DAC';
      if FindCmdLineSwitch('janela-nativa') then Mode := 'native';
      if FindCmdLineSwitch('janela-sistema') then Mode := 'system';
      Synchronize(procedure begin DPI := FForm.PixelsPerInch; end);
      Log(Format('window=%s ppi=%d config=%s',[Mode,DPI,{$IFDEF DEBUG}'Debug'{$ELSE}'Release'{$ENDIF}]));
      OleCheck(CoInitializeEx(nil, COINIT_MULTITHREADED));
      try
        if Failed(CoCreateInstance(CUIAutomation8,nil,CLSCTX_INPROC_SERVER,
          IUIAutomation,FUIA)) then
          OleCheck(CoCreateInstance(CUIAutomation,nil,CLSCTX_INPROC_SERVER,
            IUIAutomation,FUIA));
        if FindCmdLineSwitch('uia-escuro') then
        begin
          Synchronize(procedure begin FForm.ThemeClick(FForm); end);
          Log('theme=dark');
        end
        else Log('theme=light');
        Capture;
        if FindCmdLineSwitch('uia-sem-botoes') then
        begin
          Require(not (FBase or FFull),'conflicting modes');
          Synchronize(procedure begin FForm.GalleryTabs.ActiveIndex := 1; end);
          Require(Target(FForm.btnKindPrimary).Kind = 50033,'button rollback');
          Synchronize(procedure begin FForm.GalleryTabs.ActiveIndex := 3; end);
          Require(Target(FForm.demoCheck).Kind = 50002,'other family');
        end
        else RunCases;
      finally
        FUIA := nil;
        CoUninitialize;
      end;
      Log(Format('ms=%d passed=%d failed=%d',[Watch.ElapsedMilliseconds,FPassed,FFailures]));
      if FFailures > 0 then Log('FAIL UIA')
      else if FindCmdLineSwitch('uia-sem-botoes') then Log('PASS UIA REVERSAO')
      else if FBase then Log('BASE UIA')
      else if FFull and (FPassed = 32) then Log('PASS UIA 32/32')
      else Log('UIA PARTIAL');
    except
      on E: Exception do
      begin
        Inc(FFailures);
        Log('FAIL UIA ' + E.ClassName);
      end;
    end;
  finally
    CloseFile(FLog);
  end;
end;

procedure TGalleryClient.Finish(Sender: TObject);
begin
  if (FFailures > 0) or (FatalException <> nil) or
     (FFull and (FPassed <> 32)) then ExitCode := 1
  else ExitCode := 0;
  Application.Terminate;
end;

procedure ValidateUIA(Form: TForm1);
var Client: TGalleryClient;
begin
  ExitCode := 1;
  Client := TGalleryClient.Create(True);
  try
    Client.FForm := Form;
    Client.OnTerminate := Client.Finish;
    Client.Start;
    Application.Run;
  finally
    Client.Free;
  end;
end;

end.
