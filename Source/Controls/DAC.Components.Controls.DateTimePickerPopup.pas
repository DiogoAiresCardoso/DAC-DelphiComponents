unit DAC.Components.Controls.DateTimePickerPopup;

interface

uses
  System.Classes,
  System.Skia,
  System.SysUtils,
  System.Types,
  System.UITypes,
  Winapi.Windows,
  Vcl.ComCtrls,
  Vcl.Controls,
  Vcl.Forms,
  Vcl.Skia,
  DAC.Components.Controls.SystemText,
  DAC.Components.DesignSystem.ControlTokens,
  DAC.Components.DesignSystem.Theme,
  DAC.Components.Skia.Renderer;

type
  // Borderless, modeless Skia popup. This is deliberately a top-level host
  // window: it has no Parent, stays hidden until ShowFor validates a real
  // runtime control handle, and never appears in the taskbar. The editable
  // value remains in the native TMaskEdit inherited from TDACEdit, preserving
  // caret, IME and accessibility semantics.
  TDACDateTimePickerPopup = class(TForm)
  private
    FAccept: TNotifyEvent;
    FCancel: TNotifyEvent;
    FClear: TNotifyEvent;
    FMonth: TDateTime;
    FPaintBox: TSkPaintBox;
    FPickerKind: TDateTimeKind;
    FRenderer: TDACSkiaRenderer;
    FTextOverlay: TDACSystemTextOverlay;
    FSelected: TDateTime;
    FThemeMode: TDACThemeMode;
    FTimeStepMinutes: Integer;
    function StepLabel(const Sign: string): string;
    procedure FooterAction(Index: Integer);
    procedure AdjustSelection(const ADays, AHours, AMinutes: Integer);
    procedure DrawCalendar(const ACanvas: ISkCanvas; const ADest: TRectF);
    procedure DrawTime(const ACanvas: ISkCanvas; const ADest: TRectF);
    function FooterActionRect(const AAction: Integer): TRectF;
    function HeaderActionRect(const AAction: Integer): TRectF;
    procedure NavigateCalendar(const AMonthDelta: Integer);
    procedure PaintBoxDraw(Sender: TObject; const ACanvas: ISkCanvas;
      const ADest: TRectF; const AOpacity: Single);
    procedure PaintBoxMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure SelectDay(const ADay: Integer);
    procedure ThemeChanged(Sender: TObject);
  protected
    procedure CreateWnd; override;
    procedure CreateParams(var Params: TCreateParams); override;
    procedure Deactivate; override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure ApplyThemeMode(const AThemeMode: TDACThemeMode);
    function ResolvedBackground: TAlphaColor;
    procedure ShowFor(const AControl: TControl; const AThemeMode: TDACThemeMode;
      const AKind: TDateTimeKind; const AValue: TDateTime;
      const ATimeStepMinutes: Integer);
    procedure SimulateDayClick(const ADay: Integer);
    procedure SimulateKey(const AKey: Word);
    procedure SimulateClick(const X, Y: Integer);
    procedure SimulateFooterAction(const AAction: Integer);
    procedure SimulateExternalDeactivate;
    property OnAccept: TNotifyEvent read FAccept write FAccept;
    property OnCancel: TNotifyEvent read FCancel write FCancel;
    property OnClear: TNotifyEvent read FClear write FClear;
    property SelectedDateTime: TDateTime read FSelected;
    property DisplayMonth: TDateTime read FMonth;
    property TimeStepMinutes: Integer read FTimeStepMinutes;
  end;

implementation

uses
  DAC.Components.Accessibility.Model, DAC.Components.UIA.Host,
  System.DateUtils,
  System.Math,
  Vcl.Graphics,
  DAC.Components.DesignSystem.ComponentStyle,
  DAC.Components.DesignSystem.Fonts;

const
  DateTimeNavigationPreviousYear = 0;
  DateTimeNavigationPreviousMonth = 1;
  DateTimeNavigationNextMonth = 2;
  DateTimeNavigationNextYear = 3;

function TDACDateTimePickerPopup.StepLabel(const Sign: string): string;
begin
  Result := Sign + ' ' + IntToStr(FTimeStepMinutes) + ' min';
end;

procedure TDACDateTimePickerPopup.FooterAction(Index: Integer);
var Callback: TNotifyEvent;
begin
  if Index = 0 then
  begin
    FSelected := Date + Frac(FSelected);
    FMonth := StartOfTheMonth(FSelected);
    FPaintBox.Redraw;
    DacUIAChanged(Self);
    Exit;
  end;
  if Index = 1 then Callback := FClear else Callback := FAccept;
  Hide;
  if Assigned(Callback) then Callback(Self);
end;

procedure DescribeDateTimePickerPopup(Control: TObject; M: TDACAccessibilityModel);
var C: TDACDateTimePickerPopup;
    T: TDACControlTokens; I,Col,Row,First,Days,D: Integer;
    W,H,Y: Single; R: TRect; A: TDACAccessibleItem; MonthId: string;

  function Command(Code: Integer): TDACAction;
  begin
    Result := procedure(Op: TDACOperation; const Key: string; X,Y: Double; const Text: string)
      begin
        if not C.Visible then Exit;
        case Code of
          0..2: begin C.FooterAction(Code); Exit; end;
          3: C.AdjustSelection(0,0,-C.FTimeStepMinutes);
          4: C.AdjustSelection(0,0,C.FTimeStepMinutes);
          5: C.NavigateCalendar(-12);
          6: C.NavigateCalendar(-1);
          7: C.NavigateCalendar(1);
          8: C.NavigateCalendar(12);
          11..41: C.SelectDay(Code - 10);
        end;
        C.FPaintBox.Redraw;
      end;
  end;

  procedure Button(Code: Integer; const Name: string; const Bounds: TRect);
  var N: TDACAccessibleItem;
  begin
    N := M.Add('command.' + IntToStr(Code),Name,acButton,Bounds);
    N.Patterns := [apInvoke];
    N.Act := Command(Code);
  end;
begin
  C := TDACDateTimePickerPopup(Control);
  M.Root.Enabled := M.Root.Enabled and C.Visible;
  T := TDACComponentStyle.ResolveForSurface(C,C.FThemeMode).Tokens.Controls;
  if C.FPickerKind = dtkTime then
  begin
    M.Root.Kind := acGroup;
    M.Root.Name := 'Hora selecionada';
    M.Root.Status := FormatDateTime('hh:nn',C.FSelected);
    M.Add('time',M.Root.Status,acText,Rect(0,0,C.ClientWidth,Round(T.DateTimePopupTimeActionTop)));
    R := Rect(Round(T.DateTimePopupInset + T.DateTimePopupTimeActionInset),
      Round(T.DateTimePopupTimeActionTop),Round(C.ClientWidth/2 - T.DateTimePopupTimeActionGap),
      Round(T.DateTimePopupTimeActionTop + T.DateTimePopupTimeActionHeight));
    Button(3,C.StepLabel('-'),R);
    R.Left := Round(C.ClientWidth/2 + T.DateTimePopupTimeActionGap);
    R.Right := Round(C.ClientWidth - T.DateTimePopupInset - T.DateTimePopupTimeActionInset);
    Button(4,C.StepLabel('+'),R);
  end
  else
  begin
    M.Root.Kind := acCalendar;
    M.Root.Name := FormatDateTime('mmmm yyyy',C.FMonth);
    M.Root.Patterns := [apSelection,apGrid,apTable];
    MonthId := FormatDateTime('yyyymm',C.FMonth);
    Button(5,'Ano anterior',C.HeaderActionRect(0).Round);
    Button(6,'Mes anterior',C.HeaderActionRect(1).Round);
    Button(7,'Proximo mes',C.HeaderActionRect(2).Round);
    Button(8,'Proximo ano',C.HeaderActionRect(3).Round);
    First := DayOfTheWeek(StartOfTheMonth(C.FMonth)) - 1;
    Days := DaysInMonth(C.FMonth);
    M.Root.Cols := 7;
    M.Root.Rows := (First + Days + 6) div 7;
    W := (C.ClientWidth - 2*T.DateTimePopupInset)/7;
    H := T.DateTimePopupCalendarCellHeight;
    Y := T.DateTimePopupHeaderHeight + T.DateTimePopupWeekHeaderHeight +
      T.DateTimePopupCalendarTopGap;
    for Col := 0 to 6 do
    begin
      R := Rect(Round(T.DateTimePopupInset + Col*W),Round(T.DateTimePopupHeaderHeight),
        Round(T.DateTimePopupInset + (Col+1)*W),Round(Y));
      A := M.Add('weekday.' + IntToStr(Col),FormatSettings.LongDayNames[(Col+1) mod 7 + 1],
        acHeaderItem,R);
      A.Col := Col;
    end;
    for I := 0 to M.Root.Rows * 7 - 1 do
    begin
      Col := I mod 7;
      Row := I div 7;
      D := I - First + 1;
      R := Rect(Round(T.DateTimePopupInset + Col*W),Round(Y + Row*H),
        Round(T.DateTimePopupInset + (Col+1)*W),Round(Y + (Row+1)*H));
      A := M.Add(MonthId + '.day.' + IntToStr(D),'',acDataItem,R);
      A.Row := Row;
      A.Col := Col;
      A.Patterns := [apGridItem,apTableItem];
      if (D < 1) or (D > Days) then
      begin
        A.Enabled := False;
        A.IsContent := False;
      end
      else
      begin
        A.Name := DateToStr(IncDay(StartOfTheMonth(C.FMonth),D-1));
        A.Selected := SameDate(C.FSelected,IncDay(StartOfTheMonth(C.FMonth),D-1));
        Include(A.Patterns,apSelect);
        A.Act := Command(D+10);
      end;
    end;
  end;
  Button(0,'Hoje',C.FooterActionRect(0).Round);
  Button(1,'Limpar',C.FooterActionRect(1).Round);
  Button(2,'OK',C.FooterActionRect(2).Round);
end;

procedure TDACDateTimePickerPopup.CreateWnd;
begin
  inherited;
  DacUIAAttach(Self,DescribeDateTimePickerPopup);
end;

constructor TDACDateTimePickerPopup.Create(AOwner: TComponent);
var
  LControls: TDACControlTokens;
begin
  inherited CreateNew(AOwner);
  StyleElements := [];
  BorderStyle := bsNone;
  Position := poDesigned;
  PopupMode := pmExplicit;
  LControls := TDACComponentStyle.Resolve(dtmInherit).Tokens.Controls;
  Width := Round(LControls.DateTimePopupWidth);
  Height := Round(LControls.DateTimePopupCalendarHeight);
  KeyPreview := True;
  FRenderer := TDACSkiaRenderer.Create;
  FPaintBox := TSkPaintBox.Create(Self);
  FPaintBox.StyleElements := [];
  FPaintBox.Parent := Self;
  FPaintBox.Align := alClient;
  FPaintBox.OnDraw := PaintBoxDraw;
  FPaintBox.OnMouseUp := PaintBoxMouseUp;
  FTextOverlay := TDACSystemTextOverlay.Create(Self);
  FTextOverlay.Parent := Self;
  FTextOverlay.SetSubComponent(True);
  FTextOverlay.Align := alClient;
  { The native text layer is visually above the Skia paintbox. A disabled
    window still wins VCL hit-testing and discards the physical click, so route
    its mouse-up through the single popup hit-test handler. }
  FTextOverlay.Enabled := True;
  FTextOverlay.OnMouseUp := PaintBoxMouseUp;
  FThemeMode := dtmInherit;
  FTimeStepMinutes := TDACComponentStyle.ResolveForSurface(Self, FThemeMode).Tokens.Controls.DateTimeTimeStepMinutes;
  TDACThemeManager.RegisterListener(Self, ThemeChanged);
end;

procedure TDACDateTimePickerPopup.CreateParams(var Params: TCreateParams);
begin
  inherited;
  Params.ExStyle := (Params.ExStyle or WS_EX_TOOLWINDOW) and
    not WS_EX_APPWINDOW;
end;

destructor TDACDateTimePickerPopup.Destroy;
begin
  TDACThemeManager.UnregisterListener(Self);
  FTextOverlay.Free;
  FPaintBox.Free;
  FRenderer.Free;
  inherited;
end;

procedure TDACDateTimePickerPopup.ApplyThemeMode(const AThemeMode: TDACThemeMode);
begin
  if FThemeMode = AThemeMode then
    Exit;
  FThemeMode := AThemeMode;
  if Visible and (FPaintBox <> nil) and not (csDesigning in ComponentState) and
    not (csDestroying in ComponentState) and (WindowHandle <> 0) then
    FPaintBox.Redraw;
end;

function TDACDateTimePickerPopup.ResolvedBackground: TAlphaColor;
begin
  Result := TDACComponentStyle.ResolveForSurface(Self, FThemeMode).Tokens.Controls.DateTimePopupBackground;
end;

procedure TDACDateTimePickerPopup.Deactivate;
begin
  inherited;
  if Visible then
    Hide;
end;

procedure TDACDateTimePickerPopup.AdjustSelection(const ADays, AHours,
  AMinutes: Integer);
begin
  DacUIAChanged(Self);
  FSelected := IncMinute(IncHour(FSelected, AHours), AMinutes) + ADays;
  // Keyboard navigation that crosses a month must leave the calendar header
  // synchronized with the selected day instead of keeping a stale grid.
  FMonth := StartOfTheMonth(FSelected);
end;

procedure TDACDateTimePickerPopup.DrawCalendar(const ACanvas: ISkCanvas;
  const ADest: TRectF);
const
  DayNames: array[0..6] of string = ('S', 'T', 'Q', 'Q', 'S', 'S', 'D');
var
  LCellHeight: Single;
  LCellWidth: Single;
  LCol: Integer;
  LControls: TDACControlTokens;
  LCursor: TDateTime;
  LDay: Integer;
  LDays: Integer;
  LFirstColumn: Integer;
  LHeaderRect: TRectF;
  LMonthText: string;
  LRect: TRectF;
  LRow: Integer;
begin
  LControls := TDACComponentStyle.ResolveForSurface(Self, FThemeMode).Tokens.Controls;
  LMonthText := FormatDateTime('mmmm yyyy', FMonth);
  FTextOverlay.QueueCenteredText('<<', TDACComponentFontInstaller.FontFamily,
    HeaderActionRect(DateTimeNavigationPreviousYear),
    LControls.DateTimePopupCaptionTextSize, LControls.DateTimePopupHeaderText, True);
  FTextOverlay.QueueCenteredText('<', TDACComponentFontInstaller.FontFamily,
    HeaderActionRect(DateTimeNavigationPreviousMonth),
    LControls.DateTimePopupCaptionTextSize, LControls.DateTimePopupHeaderText, True);
  LHeaderRect := TRectF.Create(HeaderActionRect(DateTimeNavigationPreviousMonth).Right +
    LControls.DateTimePopupHeaderGap, LControls.DateTimePopupInset,
    HeaderActionRect(DateTimeNavigationNextMonth).Left - LControls.DateTimePopupHeaderGap,
    LControls.DateTimePopupHeaderHeight);
  FTextOverlay.QueueCenteredText(LMonthText, TDACComponentFontInstaller.FontFamily,
    LHeaderRect,
    LControls.DateTimePopupCaptionTextSize, LControls.DateTimePopupHeaderText, True);
  FTextOverlay.QueueCenteredText('>', TDACComponentFontInstaller.FontFamily,
    HeaderActionRect(DateTimeNavigationNextMonth), LControls.DateTimePopupCaptionTextSize,
    LControls.DateTimePopupHeaderText, True);
  FTextOverlay.QueueCenteredText('>>', TDACComponentFontInstaller.FontFamily,
    HeaderActionRect(DateTimeNavigationNextYear), LControls.DateTimePopupCaptionTextSize,
    LControls.DateTimePopupHeaderText, True);
  LCellWidth := (ADest.Width - (LControls.DateTimePopupInset * 2)) / LControls.DateTimePopupWeekColumns;
  for LCol := 0 to LControls.DateTimePopupWeekColumns - 1 do
    FTextOverlay.QueueCenteredText(DayNames[LCol], TDACComponentFontInstaller.FontFamily,
      TRectF.Create(LControls.DateTimePopupInset + LCol * LCellWidth,
        LControls.DateTimePopupHeaderHeight + LControls.DateTimePopupWeekTopGap,
        LControls.DateTimePopupInset + (LCol + 1) * LCellWidth,
        LControls.DateTimePopupHeaderHeight + LControls.DateTimePopupWeekTopGap + LControls.DateTimePopupWeekHeaderHeight),
      LControls.DateTimePopupBodyTextSize, LControls.DateTimePopupWeekText, True);
  LDays := DaysInAMonth(YearOf(FMonth), MonthOf(FMonth));
  LFirstColumn := DayOfTheWeek(StartOfTheMonth(FMonth)) - 1;
  LCellHeight := LControls.DateTimePopupCalendarCellHeight;
  for LDay := 1 to LDays do
  begin
    LCol := (LFirstColumn + LDay - 1) mod LControls.DateTimePopupWeekColumns;
    LRow := (LFirstColumn + LDay - 1) div LControls.DateTimePopupWeekColumns;
    LRect := TRectF.Create(LControls.DateTimePopupInset + LCol * LCellWidth,
      LControls.DateTimePopupHeaderHeight + LControls.DateTimePopupWeekHeaderHeight + LControls.DateTimePopupCalendarTopGap + LRow * LCellHeight,
      LControls.DateTimePopupInset + (LCol + 1) * LCellWidth,
      LControls.DateTimePopupHeaderHeight + LControls.DateTimePopupWeekHeaderHeight + LControls.DateTimePopupCalendarTopGap + (LRow + 1) * LCellHeight);
    LCursor := EncodeDate(YearOf(FMonth), MonthOf(FMonth), LDay);
    if SameDate(LCursor, FSelected) then
      FRenderer.FillRoundRect(ACanvas, LRect, LControls.DateTimePopupSelectedBackground,
        LControls.DateTimePopupDayRadius, LControls.DateTimePopupSelectedAlpha)
    else if SameDate(LCursor, Date) then
      FRenderer.StrokeRoundRect(ACanvas, LRect, LControls.DateTimePopupTodayBorder,
        LControls.DateTimePopupDayRadius, LControls.DateTimePopupTodayBorderWidth,
        LControls.DateTimePopupTodayAlpha);
    if SameDate(LCursor, FSelected) then
      FTextOverlay.QueueCenteredText(IntToStr(LDay), TDACComponentFontInstaller.FontFamily,
        LRect, LControls.DateTimePopupBodyTextSize, LControls.DateTimePopupSelectedText, True)
    else
      FTextOverlay.QueueCenteredText(IntToStr(LDay), TDACComponentFontInstaller.FontFamily,
        LRect, LControls.DateTimePopupBodyTextSize, LControls.DateTimePopupDayText);
  end;
end;

procedure TDACDateTimePickerPopup.DrawTime(const ACanvas: ISkCanvas;
  const ADest: TRectF);
var
  LControls: TDACControlTokens;
begin
  LControls := TDACComponentStyle.ResolveForSurface(Self, FThemeMode).Tokens.Controls;
  FTextOverlay.QueueCenteredText('Hora selecionada', TDACComponentFontInstaller.FontFamily,
    TRectF.Create(LControls.DateTimePopupInset, LControls.DateTimePopupInset + LControls.DateTimePopupTimeCaptionOffset,
      ADest.Width - LControls.DateTimePopupInset, LControls.DateTimePopupHeaderHeight + LControls.DateTimePopupHeaderGap),
    LControls.DateTimePopupCaptionTextSize, LControls.DateTimePopupHeaderText, True);
  FTextOverlay.QueueCenteredText(FormatDateTime('hh:nn', FSelected),
    TDACComponentFontInstaller.FontFamily, TRectF.Create(LControls.DateTimePopupInset,
      LControls.DateTimePopupHeaderHeight + LControls.DateTimePopupTimeValueTopOffset, ADest.Width - LControls.DateTimePopupInset,
      LControls.DateTimePopupHeaderHeight + LControls.DateTimePopupTimeValueTopOffset + LControls.DateTimePopupTimeValueHeight), LControls.DateTimePopupTimeTextSize, LControls.DateTimePopupTimeValue, True);
  FTextOverlay.QueueCenteredText(StepLabel('-'), TDACComponentFontInstaller.FontFamily,
    TRectF.Create(LControls.DateTimePopupInset + LControls.DateTimePopupTimeActionInset, LControls.DateTimePopupTimeActionTop,
      ADest.Width / 2 - LControls.DateTimePopupTimeActionGap, LControls.DateTimePopupTimeActionTop + LControls.DateTimePopupTimeActionHeight),
    LControls.DateTimePopupBodyTextSize, LControls.DateTimePopupActionText);
  FTextOverlay.QueueCenteredText(StepLabel('+'), TDACComponentFontInstaller.FontFamily,
    TRectF.Create(ADest.Width / 2 + LControls.DateTimePopupTimeActionGap, LControls.DateTimePopupTimeActionTop,
      ADest.Width - LControls.DateTimePopupInset - LControls.DateTimePopupTimeActionInset,
      LControls.DateTimePopupTimeActionTop + LControls.DateTimePopupTimeActionHeight),
    LControls.DateTimePopupBodyTextSize, LControls.DateTimePopupActionText);
end;

function TDACDateTimePickerPopup.FooterActionRect(
  const AAction: Integer): TRectF;
var
  LControls: TDACControlTokens;
  LFooter: TRectF;
begin
  LControls := TDACComponentStyle.ResolveForSurface(Self,
    FThemeMode).Tokens.Controls;
  LFooter := TRectF.Create(LControls.DateTimePopupInset,
    Height - LControls.DateTimePopupFooterHeight -
      LControls.DateTimePopupInset,
    Width - LControls.DateTimePopupInset,
    Height - LControls.DateTimePopupInset);
  case AAction of
    0:
      Result := TRectF.Create(LFooter.Left, LFooter.Top,
        LFooter.Left + LControls.DateTimePopupFooterActionWidth,
        LFooter.Bottom);
    1:
      Result := TRectF.Create(
        LFooter.Left + LControls.DateTimePopupFooterActionWidth +
          LControls.DateTimePopupFooterActionGap,
        LFooter.Top,
        LFooter.Left + (LControls.DateTimePopupFooterActionWidth * 2) +
          LControls.DateTimePopupFooterActionGap,
        LFooter.Bottom);
  else
    Result := TRectF.Create(
      LFooter.Right - LControls.DateTimePopupFooterActionWidth,
      LFooter.Top, LFooter.Right, LFooter.Bottom);
  end;
end;

function TDACDateTimePickerPopup.HeaderActionRect(
  const AAction: Integer): TRectF;
var
  LControls: TDACControlTokens;
  LLeft: Single;
  LSize: Single;
begin
  LControls := TDACComponentStyle.ResolveForSurface(Self,
    FThemeMode).Tokens.Controls;
  LSize := LControls.DateTimePopupNavigationSize;
  case AAction of
    DateTimeNavigationPreviousYear:
      LLeft := LControls.DateTimePopupInset;
    DateTimeNavigationPreviousMonth:
      LLeft := LControls.DateTimePopupInset + LSize;
    DateTimeNavigationNextMonth:
      LLeft := Width - LControls.DateTimePopupInset - (LSize * 2);
  else
    LLeft := Width - LControls.DateTimePopupInset - LSize;
  end;
  Result := TRectF.Create(LLeft, LControls.DateTimePopupInset,
    LLeft + LSize, LControls.DateTimePopupInset + LSize);
end;

procedure TDACDateTimePickerPopup.NavigateCalendar(
  const AMonthDelta: Integer);
begin
  DacUIAChanged(Self);
  if AMonthDelta = 0 then
    Exit;
  FMonth := StartOfTheMonth(IncMonth(FMonth, AMonthDelta));
end;

procedure TDACDateTimePickerPopup.KeyDown(var Key: Word; Shift: TShiftState);
var
  LCallback: TNotifyEvent;
begin
  inherited;
  if FPickerKind = dtkTime then
  begin
    case Key of
      VK_LEFT: AdjustSelection(0, 0, -FTimeStepMinutes);
      VK_RIGHT: AdjustSelection(0, 0, FTimeStepMinutes);
      VK_UP: AdjustSelection(0, 1, 0);
      VK_DOWN: AdjustSelection(0, -1, 0);
    end;
  end
  else
  begin
    case Key of
      VK_LEFT: AdjustSelection(-1, 0, 0);
      VK_RIGHT: AdjustSelection(1, 0, 0);
      VK_UP: AdjustSelection(-7, 0, 0);
      VK_DOWN: AdjustSelection(7, 0, 0);
      VK_PRIOR:
        if (ssCtrl in Shift) or (ssShift in Shift) then
          NavigateCalendar(-12)
        else
          NavigateCalendar(-1);
      VK_NEXT:
        if (ssCtrl in Shift) or (ssShift in Shift) then
          NavigateCalendar(12)
        else
          NavigateCalendar(1);
    end;
  end;
  case Key of
    VK_ESCAPE:
      begin
        LCallback := FCancel;
        Hide;
        if Assigned(LCallback) then
          LCallback(Self);
        Exit;
      end;
    VK_RETURN:
      begin
        LCallback := FAccept;
        Hide;
        if Assigned(LCallback) then
          LCallback(Self);
        Exit;
      end;
    Ord('T'):
      begin
        FSelected := Date + Frac(FSelected);
        FMonth := StartOfTheMonth(FSelected);
      end;
  end;
  if (FPaintBox <> nil) and not (csDesigning in ComponentState) and
    not (csDestroying in ComponentState) and (WindowHandle <> 0) then
    FPaintBox.Redraw;
end;

procedure TDACDateTimePickerPopup.SimulateKey(const AKey: Word);
var
  LKey: Word;
begin
  LKey := AKey;
  KeyDown(LKey, []);
end;

procedure TDACDateTimePickerPopup.SimulateClick(const X, Y: Integer);
begin
  PaintBoxMouseUp(FPaintBox, mbLeft, [], X, Y);
end;

procedure TDACDateTimePickerPopup.SimulateDayClick(const ADay: Integer);
var
  LCellWidth: Integer;
  LCol: Integer;
  LControls: TDACControlTokens;
  LFirstColumn: Integer;
  LRow: Integer;
  X: Integer;
  Y: Integer;
begin
  if (FPickerKind <> dtkDate) or
    (ADay < 1) or (ADay > DaysInAMonth(YearOf(FMonth), MonthOf(FMonth))) then
    Exit;
  LControls := TDACComponentStyle.ResolveForSurface(Self,
    FThemeMode).Tokens.Controls;
  LCellWidth := Round((Width - (LControls.DateTimePopupInset * 2)) /
    LControls.DateTimePopupWeekColumns);
  LFirstColumn := DayOfTheWeek(StartOfTheMonth(FMonth)) - 1;
  LCol := (LFirstColumn + ADay - 1) mod
    LControls.DateTimePopupWeekColumns;
  LRow := (LFirstColumn + ADay - 1) div
    LControls.DateTimePopupWeekColumns;
  X := Round(LControls.DateTimePopupInset) + (LCol * LCellWidth) +
    (LCellWidth div 2);
  Y := Round(LControls.DateTimePopupHeaderHeight +
    LControls.DateTimePopupWeekHeaderHeight +
    LControls.DateTimePopupCalendarTopGap) +
    (LRow * Round(LControls.DateTimePopupCalendarCellHeight)) +
    (Round(LControls.DateTimePopupCalendarCellHeight) div 2);
  SimulateClick(X, Y);
end;

procedure TDACDateTimePickerPopup.SimulateFooterAction(
  const AAction: Integer);
var
  LRect: TRectF;
begin
  LRect := FooterActionRect(AAction);
  SimulateClick(Round((LRect.Left + LRect.Right) / 2),
    Round((LRect.Top + LRect.Bottom) / 2));
end;

procedure TDACDateTimePickerPopup.SimulateExternalDeactivate;
begin
  Deactivate;
end;

procedure TDACDateTimePickerPopup.PaintBoxDraw(Sender: TObject;
  const ACanvas: ISkCanvas; const ADest: TRectF; const AOpacity: Single);
var
  LControls: TDACControlTokens;
  LAcceptRect: TRectF;
  LClearRect: TRectF;
  LTodayRect: TRectF;
begin
  if ACanvas = nil then Exit;
  FTextOverlay.BeginNativeTextFrame;
  try
  LControls := TDACComponentStyle.ResolveForSurface(Self, FThemeMode).Tokens.Controls;
  ACanvas.Clear(LControls.DateTimePopupCanvasBackground);
  FRenderer.FillRoundRect(ACanvas, TRectF.Create(0, 0, ADest.Width,
    ADest.Height), LControls.DateTimePopupBackground, LControls.DateTimePopupRadius,
    LControls.DateTimePopupBackgroundAlpha);
  FRenderer.StrokeRoundRect(ACanvas, TRectF.Create(0, 0, ADest.Width,
    ADest.Height), LControls.DateTimePopupBorder, LControls.DateTimePopupRadius,
    LControls.DateTimePopupBorderWidth, LControls.DateTimePopupBorderAlpha);
  if FPickerKind = dtkTime then
    DrawTime(ACanvas, ADest)
  else
    DrawCalendar(ACanvas, ADest);
  LTodayRect := FooterActionRect(0);
  LClearRect := FooterActionRect(1);
  LAcceptRect := FooterActionRect(2);
  FTextOverlay.QueueCenteredText('Hoje', TDACComponentFontInstaller.FontFamily,
    LTodayRect, LControls.DateTimePopupBodyTextSize,
    LControls.DateTimePopupTimeValue, True);
  FTextOverlay.QueueCenteredText('Limpar', TDACComponentFontInstaller.FontFamily,
    LClearRect, LControls.DateTimePopupBodyTextSize,
    LControls.DateTimePopupActionSecondaryText);
  FRenderer.FillRoundRect(ACanvas, LAcceptRect,
    LControls.DateTimePopupAcceptBackground,
    LControls.DateTimePopupRadius, LControls.DateTimePopupActionAlpha);
  FTextOverlay.QueueCenteredText('OK', TDACComponentFontInstaller.FontFamily,
    LAcceptRect, LControls.DateTimePopupBodyTextSize,
    LControls.DateTimePopupAcceptText, True);
  finally
    FTextOverlay.EndNativeTextFrame;
  end;
end;

procedure TDACDateTimePickerPopup.PaintBoxMouseUp(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  LCol, LDay, LFirstColumn, LRow: Integer;
  LControls: TDACControlTokens;
  LPoint: TPointF;
begin
  if Button <> mbLeft then Exit;
  LControls := TDACComponentStyle.ResolveForSurface(Self, FThemeMode).Tokens.Controls;
  LPoint := TPointF.Create(X, Y);
  if FooterActionRect(0).Contains(LPoint) then begin FooterAction(0); Exit; end
  else if FooterActionRect(1).Contains(LPoint) then begin FooterAction(1); Exit; end
  else if FooterActionRect(2).Contains(LPoint) then begin FooterAction(2); Exit; end
  else if FPickerKind = dtkTime then
  begin
    if (Y >= Round(LControls.DateTimePopupTimeActionTop - LControls.DateTimePopupTimeHitPadding)) and
      (Y <= Round(LControls.DateTimePopupTimeActionTop + LControls.DateTimePopupTimeActionHeight + LControls.DateTimePopupTimeHitPadding)) then
      if X < Width div 2 then FSelected := IncMinute(FSelected, -FTimeStepMinutes)
      else FSelected := IncMinute(FSelected, FTimeStepMinutes);
  end
  else if Y < Round(LControls.DateTimePopupHeaderHeight) then
  begin
    if HeaderActionRect(DateTimeNavigationPreviousYear).Contains(LPoint) then
      NavigateCalendar(-12)
    else if HeaderActionRect(DateTimeNavigationPreviousMonth).Contains(LPoint) then
      NavigateCalendar(-1)
    else if HeaderActionRect(DateTimeNavigationNextMonth).Contains(LPoint) then
      NavigateCalendar(1)
    else if HeaderActionRect(DateTimeNavigationNextYear).Contains(LPoint) then
      NavigateCalendar(12);
  end
  else if Y >= Round(LControls.DateTimePopupHeaderHeight + LControls.DateTimePopupWeekHeaderHeight + LControls.DateTimePopupCalendarTopGap) then
  begin
    LCol := EnsureRange((X - Round(LControls.DateTimePopupInset)) div
      Round((Width - (LControls.DateTimePopupInset * 2)) / LControls.DateTimePopupWeekColumns), 0,
      LControls.DateTimePopupWeekColumns - 1);
    LRow := (Y - Round(LControls.DateTimePopupHeaderHeight + LControls.DateTimePopupWeekHeaderHeight + LControls.DateTimePopupCalendarTopGap)) div
      Round(LControls.DateTimePopupCalendarCellHeight);
    LFirstColumn := DayOfTheWeek(StartOfTheMonth(FMonth)) - 1;
    LDay := LRow * LControls.DateTimePopupWeekColumns + LCol - LFirstColumn + 1;
    SelectDay(LDay);
  end;
  if (FPaintBox <> nil) and not (csDesigning in ComponentState) and
    not (csDestroying in ComponentState) and (WindowHandle <> 0) then
    FPaintBox.Redraw;
end;

procedure TDACDateTimePickerPopup.SelectDay(const ADay: Integer);
begin
  DacUIAChanged(Self);
  if (ADay < 1) or (ADay > DaysInAMonth(YearOf(FMonth), MonthOf(FMonth))) then Exit;
  FSelected := EncodeDate(YearOf(FMonth), MonthOf(FMonth), ADay) + Frac(FSelected);
end;

procedure TDACDateTimePickerPopup.ShowFor(const AControl: TControl;
  const AThemeMode: TDACThemeMode; const AKind: TDateTimeKind;
  const AValue: TDateTime; const ATimeStepMinutes: Integer);
var
  LPoint: TPoint;
  LControls: TDACControlTokens;
begin
  DacUIAChanged(Self);
  if (AControl = nil) or (csDesigning in ComponentState) or
    (csLoading in ComponentState) or (csDestroying in ComponentState) or
    (AControl.Parent = nil) or not TWinControl(AControl).HandleAllocated or
    not AControl.Parent.HandleAllocated then
    Exit;
  FThemeMode := AThemeMode;
  PopupParent := GetParentForm(AControl);
  FPickerKind := AKind;
  FSelected := AValue;
  FMonth := StartOfTheMonth(AValue);
  LControls := TDACComponentStyle.ResolveForSurface(Self, FThemeMode).Tokens.Controls;
  FTimeStepMinutes := Max(1, ATimeStepMinutes);
  if AKind = dtkTime then Height := Round(LControls.DateTimePopupTimeHeight)
  else Height := Round(LControls.DateTimePopupCalendarHeight);
  LPoint := AControl.ClientToScreen(Point(0, AControl.Height));
  SetBounds(LPoint.X, LPoint.Y + Round(LControls.DateTimePopupOffset),
    Max(Round(LControls.DateTimePopupWidth), AControl.Width), Height);
  Show;
  SetFocus;
  if (FPaintBox <> nil) and not (csDesigning in ComponentState) and
    not (csDestroying in ComponentState) and (WindowHandle <> 0) then
    FPaintBox.Redraw;
end;

procedure TDACDateTimePickerPopup.ThemeChanged(Sender: TObject);
begin
  if Visible and (FPaintBox <> nil) and not (csDesigning in ComponentState) and
    not (csDestroying in ComponentState) and (WindowHandle <> 0) then
    FPaintBox.Redraw;
end;

end.
