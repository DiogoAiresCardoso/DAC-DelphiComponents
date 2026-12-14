unit DAC.Components.Controls.QuickPeriodPicker;

interface

uses
  System.Classes,
  Winapi.Messages,
  Vcl.Controls,
  DAC.Components.Controls.Button,
  DAC.Components.Controls.DateTimePicker,
  DAC.Components.Controls.QuickPeriodPickerPopup,
  DAC.Components.DesignSystem.IconAssets,
  DAC.Components.DesignSystem.Theme;

type
  TDACQuickPeriodKind = (qpkMonth, qpkYear);

  TDACQuickPeriodSelectedEvent = procedure(Sender: TObject;
    AKind: TDACQuickPeriodKind; const AStartDate, AEndDate: TDateTime) of object;

  TDACQuickPeriodPicker = class(TDACButton)
  private
    FStartDatePicker: TDACDateTimePicker;
    FEndDatePicker: TDACDateTimePicker;
    FPopup: TDACQuickPeriodPickerPopup;
    FUpdatingPickers: Boolean;
    FOnPeriodSelected: TDACQuickPeriodSelectedEvent;
    procedure CMEnabledChanged(var AMessage: TMessage); message CM_ENABLEDCHANGED;
    procedure CMShowingChanged(var AMessage: TMessage); message CM_SHOWINGCHANGED;
    procedure SetDatePicker(var ASlot: TDACDateTimePicker;
      const AOther, AValue: TDACDateTimePicker);
    procedure SetStartDatePicker(const AValue: TDACDateTimePicker);
    procedure SetEndDatePicker(const AValue: TDACDateTimePicker);
    function GetThemeMode: TDACThemeMode;
    procedure SetThemeMode(const AValue: TDACThemeMode);
    function CanSelectPeriod: Boolean;
    procedure CommitPeriod(AKind: TDACQuickPeriodKind;
      const AStartDate, AEndDate: TDateTime);
    procedure CloseFromChoice;
    procedure PopupChoose(Sender: TObject; AYear, AMonth: Word);
    procedure PopupEscape(Sender: TObject);
  protected
    procedure CreateWnd; override;
    procedure DestroyWnd; override;
    procedure WndProc(var Message: TMessage); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer); override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Click; override;
    procedure OpenPopup;
    procedure ClosePopup;
    procedure SelectMonth(AYear, AMonth: Word);
    procedure SelectYear(AYear: Word);
    property UpdatingPickers: Boolean read FUpdatingPickers;
  published
    property StartDatePicker: TDACDateTimePicker read FStartDatePicker write SetStartDatePicker;
    property EndDatePicker: TDACDateTimePicker read FEndDatePicker write SetEndDatePicker;
    property IconKind default mikChevronDown;
    property IconPosition default mipRight;
    property Kind default mbkGhost;
    property ShowIcon default True;
    property Size default mbsSmall;
    property ThemeMode: TDACThemeMode read GetThemeMode write SetThemeMode default dtmInherit;
    property OnPeriodSelected: TDACQuickPeriodSelectedEvent
      read FOnPeriodSelected write FOnPeriodSelected;
  end;

implementation

uses
  DAC.Components.Accessibility.Model, DAC.Components.UIA.Host,
  System.DateUtils,
  System.SysUtils,
  Winapi.Windows,
  Vcl.ComCtrls;

function IsEnabledThroughParents(AControl: TControl): Boolean;
begin
  while AControl <> nil do
  begin
    if not AControl.Enabled then
      Exit(False);
    AControl := AControl.Parent;
  end;
  Result := True;
end;

function CanAssignDate(const APicker: TDACDateTimePicker): Boolean;
begin
  Result := (APicker <> nil) and (APicker.PickerKind = dtkDate) and
    (APicker.ComponentState * [csLoading, csDestroying, csDesigning] = []) and
    APicker.CanModifyValue and IsEnabledThroughParents(APicker);
end;

procedure DescribeQuickPeriodPicker(Control: TObject; M: TDACAccessibilityModel);
var C: TDACQuickPeriodPicker;
begin
  C := TDACQuickPeriodPicker(Control);
  M.Root.Kind := acButton;
  M.Root.Name := C.Caption;
  M.Root.Enabled := M.Root.Enabled and C.CanSelectPeriod and not C.Loading;
  M.Root.Patterns := [apExpand];
  M.Root.State := Ord((C.FPopup <> nil) and C.FPopup.Visible);
  M.Root.Act := procedure(Op: TDACOperation; const Key: string; X,Y: Double; const Text: string)
    begin
      if Op = opExpand then C.OpenPopup else C.ClosePopup;
    end;
end;

procedure TDACQuickPeriodPicker.CreateWnd;
begin
  inherited;
  DacUIAAttach(Self,DescribeQuickPeriodPicker);
end;

constructor TDACQuickPeriodPicker.Create(AOwner: TComponent);
begin
  inherited;
  ControlStyle := ControlStyle - [csSetCaption];
  Caption := 'Per'#237'odo r'#225'pido';
  Kind := mbkGhost;
  Size := mbsSmall;
  IconKind := mikChevronDown;
  IconPosition := mipRight;
  ShowIcon := True;
end;

destructor TDACQuickPeriodPicker.Destroy;
begin
  FreeAndNil(FPopup);
  inherited;
end;

procedure TDACQuickPeriodPicker.DestroyWnd;
begin
  ClosePopup;
  inherited;
end;

procedure TDACQuickPeriodPicker.CMEnabledChanged(var AMessage: TMessage);
begin
  inherited;
  if not Enabled then
    ClosePopup;
end;

procedure TDACQuickPeriodPicker.CMShowingChanged(var AMessage: TMessage);
begin
  inherited;
  if not Showing then
    ClosePopup;
end;

procedure TDACQuickPeriodPicker.SetDatePicker(var ASlot: TDACDateTimePicker;
  const AOther, AValue: TDACDateTimePicker);
begin
  if ASlot = AValue then
    Exit;
  if (ASlot <> nil) and (ASlot <> AOther) then
    ASlot.RemoveFreeNotification(Self);
  ASlot := AValue;
  if (ASlot <> nil) and (ASlot <> AOther) then
    ASlot.FreeNotification(Self);
  ClosePopup;
end;

procedure TDACQuickPeriodPicker.SetStartDatePicker(const AValue: TDACDateTimePicker);
begin
  SetDatePicker(FStartDatePicker, FEndDatePicker, AValue);
end;

procedure TDACQuickPeriodPicker.SetEndDatePicker(const AValue: TDACDateTimePicker);
begin
  SetDatePicker(FEndDatePicker, FStartDatePicker, AValue);
end;

procedure TDACQuickPeriodPicker.Notification(AComponent: TComponent;
  Operation: TOperation);
begin
  inherited;
  if Operation <> opRemove then
    Exit;
  if (AComponent = FStartDatePicker) or (AComponent = FEndDatePicker) then
  begin
    if AComponent = FStartDatePicker then
      FStartDatePicker := nil;
    if AComponent = FEndDatePicker then
      FEndDatePicker := nil;
    ClosePopup;
  end;
end;

function TDACQuickPeriodPicker.GetThemeMode: TDACThemeMode;
begin
  Result := TDACButton(Self).ThemeMode;
end;

procedure TDACQuickPeriodPicker.SetThemeMode(const AValue: TDACThemeMode);
begin
  TDACButton(Self).ThemeMode := AValue;
  if FPopup <> nil then
    FPopup.ApplyThemeMode(AValue);
end;

function TDACQuickPeriodPicker.CanSelectPeriod: Boolean;
begin
  Result := not UpdatingPickers and not Loading and IsEnabledThroughParents(Self) and
    (ComponentState * [csLoading, csDestroying, csDesigning] = []) and
    (FStartDatePicker <> FEndDatePicker) and
    CanAssignDate(FStartDatePicker) and CanAssignDate(FEndDatePicker);
end;

procedure TDACQuickPeriodPicker.WndProc(var Message: TMessage);
begin
  // Eat a click on the anchor before Windows deactivates the owned popup.
  // Otherwise the click arrives at the button after the popup has hidden.
  if (Message.Msg = WM_MOUSEACTIVATE) and
    (TWMMouseActivate(Message).MouseMsg = WM_LBUTTONDOWN) and
    (FPopup <> nil) and FPopup.Visible then
  begin
    CloseFromChoice;
    Message.Result := MA_ACTIVATEANDEAT;
    Exit;
  end;
  inherited;
end;

procedure TDACQuickPeriodPicker.MouseDown(Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  if (Button = mbLeft) and (FPopup <> nil) and FPopup.Visible then
  begin
    CloseFromChoice;
    Exit;
  end;
  if (Button = mbLeft) and CanSelectPeriod then
    DACWithDatePickerPopupFocus(FStartDatePicker, FEndDatePicker,
      procedure
      begin
        inherited MouseDown(Button, Shift, X, Y);
      end)
  else
    inherited;
end;

procedure TDACQuickPeriodPicker.Click;
begin
  if (FPopup <> nil) and FPopup.Visible then
    CloseFromChoice
  else
    OpenPopup;
  inherited;
end;

procedure TDACQuickPeriodPicker.OpenPopup;
var
  LHasStart, LHasEnd: Boolean;
  LStart, LEnd: TDateTime;
  LDisplayYear, LSelectedYear, LSelectedMonth: Word;
begin
  DacUIAChanged(Self);
  if not CanSelectPeriod or not Showing or not HandleAllocated or
    ((FPopup <> nil) and FPopup.Visible) then
    Exit;

  LHasStart := FStartDatePicker.TryGetEditedDateTime(LStart);
  LHasEnd := FEndDatePicker.TryGetEditedDateTime(LEnd);
  if LHasEnd then
    LDisplayYear := YearOf(LEnd)
  else if LHasStart then
    LDisplayYear := YearOf(LStart)
  else
    LDisplayYear := YearOf(Date);

  LSelectedYear := 0;
  LSelectedMonth := 0;
  if LHasStart and LHasEnd then
  begin
    if (DateOf(LStart) = EncodeDate(LDisplayYear, 1, 1)) and
      (DateOf(LEnd) = EncodeDate(LDisplayYear, 12, 31)) then
      LSelectedYear := LDisplayYear
    else if (DateOf(LStart) = EncodeDate(LDisplayYear, MonthOf(LEnd), 1)) and
      (DayOf(LEnd) = DaysInAMonth(LDisplayYear, MonthOf(LEnd))) then
    begin
      LSelectedYear := LDisplayYear;
      LSelectedMonth := MonthOf(LEnd);
    end;
  end;

  if FPopup = nil then
  begin
    FPopup := TDACQuickPeriodPickerPopup.Create(Self);
    FPopup.OnChoose := PopupChoose;
    FPopup.OnEscape := PopupEscape;
  end;
  DACWithDatePickerPopupFocus(FStartDatePicker, FEndDatePicker,
    procedure
    begin
      FPopup.ShowFor(Self, ThemeMode, LDisplayYear, LSelectedYear, LSelectedMonth);
    end);
end;

procedure TDACQuickPeriodPicker.ClosePopup;
begin
  DacUIAChanged(Self);
  if (FPopup <> nil) and FPopup.Visible then
    FPopup.Hide;
end;

procedure TDACQuickPeriodPicker.CloseFromChoice;
begin
  if (FPopup = nil) or not FPopup.Visible then
    Exit;
  DACWithDatePickerPopupFocus(FStartDatePicker, FEndDatePicker,
    procedure
    begin
      ClosePopup;
      if CanFocus then
        SetFocus;
    end);
end;

procedure TDACQuickPeriodPicker.PopupChoose(Sender: TObject; AYear, AMonth: Word);
begin
  if AMonth = 0 then
    SelectYear(AYear)
  else
    SelectMonth(AYear, AMonth);
end;

procedure TDACQuickPeriodPicker.PopupEscape(Sender: TObject);
begin
  CloseFromChoice;
end;

procedure TDACQuickPeriodPicker.SelectMonth(AYear, AMonth: Word);
var
  LStart: TDateTime;
begin
  if TryEncodeDate(AYear, AMonth, 1, LStart) then
    CommitPeriod(qpkMonth, LStart, EncodeDate(AYear, AMonth, DaysInAMonth(AYear, AMonth)));
end;

procedure TDACQuickPeriodPicker.SelectYear(AYear: Word);
var
  LStart: TDateTime;
begin
  if TryEncodeDate(AYear, 1, 1, LStart) then
    CommitPeriod(qpkYear, LStart, EncodeDate(AYear, 12, 31));
end;

procedure TDACQuickPeriodPicker.CommitPeriod(AKind: TDACQuickPeriodKind;
  const AStartDate, AEndDate: TDateTime);
var
  LStart, LEnd: TDateTime;
begin
  if not CanSelectPeriod then
    Exit;
  if FStartDatePicker.TryGetEditedDateTime(LStart) and (DateOf(LStart) = AStartDate) and
    FEndDatePicker.TryGetEditedDateTime(LEnd) and (DateOf(LEnd) = AEndDate) then
  begin
    CloseFromChoice;
    Exit;
  end;

  FUpdatingPickers := True;
  try
    DACAssignDatePickerPair(FStartDatePicker, FEndDatePicker, AStartDate, AEndDate);
  finally
    FUpdatingPickers := False;
  end;
  CloseFromChoice;
  if Assigned(FOnPeriodSelected) then
    FOnPeriodSelected(Self, AKind, AStartDate, AEndDate);
end;

end.
