unit DAC.Components.Controls.QuickPeriodPickerPopup;

interface

uses
  System.Classes,
  System.Skia,
  System.SysUtils,
  System.Types,
  Winapi.Messages,
  Vcl.Controls,
  Vcl.Forms,
  Vcl.Skia,
  DAC.Components.Controls.Button,
  DAC.Components.DesignSystem.ControlTokens,
  DAC.Components.DesignSystem.IconAssets,
  DAC.Components.DesignSystem.Theme,
  DAC.Components.Skia.Renderer;

type
  TDACQuickPeriodChoiceEvent = procedure(Sender: TObject;
    AYear, AMonth: Word) of object;

  TDACQuickPeriodPickerPopup = class(TForm)
  private const
    GridColumns = 4;
    GridRows = 3;
    GridSize = GridColumns * GridRows;
    LastYear = 9999;
    YearPageAnchor = 2020;
    // Keep the pages aligned to the anchor and omit years outside the calendar.
    FirstYearPageStart = 1 - (GridSize + 1 - YearPageAnchor mod GridSize) mod GridSize;
    LastYearPageStart = FirstYearPageStart +
      ((LastYear - FirstYearPageStart) div GridSize) * GridSize;
  private
    FAnchor: TWinControl;
    FAnchorTheme: TDACThemeMode;
    FTokens: TDACControlTokens;
    FLayoutPPI: Integer;
    FDisplayYear: Word;
    FSelectedYear: Word;
    FSelectedMonth: Word;
    FShowingYears: Boolean;
    FYearPageStart: Integer;
    FLocale: TFormatSettings;
    FPaintBox: TSkPaintBox;
    FRenderer: TDACSkiaRenderer;
    FPrevious: TDACButton;
    FNext: TDACButton;
    FYear: TDACButton;
    FCells: array[1..GridSize] of TDACButton;
    FFooter: TDACButton;
    FOnChoose: TDACQuickPeriodChoiceEvent;
    FOnEscape: TNotifyEvent;
    procedure CMChildKey(var AMessage: TCMChildKey); message CM_CHILDKEY;
    function AddButton(const ACaption: string; const AClick: TNotifyEvent): TDACButton;
    procedure SetIcon(const AButton: TDACButton; AIcon: TDACIconKind);
    procedure Navigate(Sender: TObject);
    procedure ChooseCell(Sender: TObject);
    procedure FooterClick(Sender: TObject);
    procedure ToggleYearGrid(Sender: TObject);
    function MoveGridFocus(AKey: Word): Boolean;
    procedure UpdateView;
    procedure ThemeChanged(Sender: TObject);
    procedure PaintSurface(Sender: TObject; const ACanvas: ISkCanvas;
      const ADest: TRectF; const AOpacity: Single);
    function Pixels(AValue: Single): Integer;
    procedure LayoutControls;
    procedure PositionForAnchor;
  protected
    procedure CreateParams(var Params: TCreateParams); override;
    procedure Deactivate; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure ShowFor(const AAnchor: TWinControl; AThemeMode: TDACThemeMode;
      ADisplayYear, ASelectedYear, ASelectedMonth: Word);
    procedure ApplyThemeMode(AThemeMode: TDACThemeMode);
    property OnChoose: TDACQuickPeriodChoiceEvent read FOnChoose write FOnChoose;
    property OnEscape: TNotifyEvent read FOnEscape write FOnEscape;
  end;

implementation

uses
  System.Math,
  Winapi.Windows,
  DAC.Components.DesignSystem.ColorTokens,
  DAC.Components.DesignSystem.ComponentStyle;

type
  TAnchorAccess = class(TWinControl);

constructor TDACQuickPeriodPickerPopup.Create(AOwner: TComponent);
var
  I: Integer;
begin
  inherited CreateNew(AOwner);
  BorderStyle := bsNone;
  Position := poDesigned;
  PopupMode := pmExplicit;
  StyleElements := [];
  AutoScroll := False;
  FLayoutPPI := USER_DEFAULT_SCREEN_DPI;
  FRenderer := TDACSkiaRenderer.Create;
  FPaintBox := TSkPaintBox.Create(Self);
  FPaintBox.Parent := Self;
  FPaintBox.Align := alClient;
  FPaintBox.OnDraw := PaintSurface;

  FPrevious := AddButton('', Navigate);
  SetIcon(FPrevious, mikChevronLeft);
  FPrevious.ShowHint := True;
  FPrevious.Tag := -1;
  FYear := AddButton('', ToggleYearGrid);
  FYear.IconKind := mikChevronDown;
  FYear.IconPosition := mipRight;
  FYear.ShowHint := True;
  FNext := AddButton('', Navigate);
  SetIcon(FNext, mikChevronRight);
  FNext.ShowHint := True;
  FNext.Tag := 1;
  for I := Low(FCells) to High(FCells) do
    FCells[I] := AddButton('', ChooseCell);
  FFooter := AddButton('', FooterClick);
  TDACThemeManager.RegisterListener(Self, ThemeChanged);
end;

destructor TDACQuickPeriodPickerPopup.Destroy;
begin
  TDACThemeManager.UnregisterListener(Self);
  FPaintBox.Free;
  FRenderer.Free;
  inherited;
end;

function TDACQuickPeriodPickerPopup.AddButton(const ACaption: string;
  const AClick: TNotifyEvent): TDACButton;
begin
  Result := TDACButton.Create(Self);
  Result.Parent := Self;
  Result.Kind := mbkGhost;
  Result.Size := mbsSmall;
  Result.Caption := ACaption;
  Result.OnClick := AClick;
end;

procedure TDACQuickPeriodPickerPopup.SetIcon(const AButton: TDACButton;
  AIcon: TDACIconKind);
begin
  AButton.IconKind := AIcon;
  AButton.ShowIcon := True;
end;

procedure TDACQuickPeriodPickerPopup.CreateParams(var Params: TCreateParams);
begin
  inherited;
  Params.ExStyle := (Params.ExStyle or WS_EX_TOOLWINDOW) and not WS_EX_APPWINDOW;
end;

procedure TDACQuickPeriodPickerPopup.Deactivate;
begin
  inherited;
  if Visible then
    Hide;
end;

procedure TDACQuickPeriodPickerPopup.CMChildKey(var AMessage: TCMChildKey);
begin
  case AMessage.CharCode of
    VK_ESCAPE:
      if Assigned(FOnEscape) then
      begin
        AMessage.Result := 1;
        FOnEscape(Self);
        Exit;
      end;
    VK_LEFT, VK_RIGHT, VK_UP, VK_DOWN:
      if MoveGridFocus(AMessage.CharCode) then
      begin
        AMessage.Result := 1;
        Exit;
      end;
  end;
  inherited;
end;

function TDACQuickPeriodPickerPopup.MoveGridFocus(AKey: Word): Boolean;
var
  I, LTarget: Integer;
begin
  for I := Low(FCells) to High(FCells) do
    if FCells[I].Focused then
    begin
      LTarget := I;
      case AKey of
        VK_LEFT: if (I - 1) mod GridColumns <> 0 then Dec(LTarget);
        VK_RIGHT: if I mod GridColumns <> 0 then Inc(LTarget);
        VK_UP: Dec(LTarget, GridColumns);
        VK_DOWN: Inc(LTarget, GridColumns);
      end;
      if (LTarget >= Low(FCells)) and (LTarget <= High(FCells)) and
        FCells[LTarget].CanFocus then
        FCells[LTarget].SetFocus;
      Exit(True);
    end;
  Result := False;
end;

procedure TDACQuickPeriodPickerPopup.Navigate(Sender: TObject);
begin
  if FShowingYears then
    FYearPageStart := EnsureRange(FYearPageStart + TDACButton(Sender).Tag * GridSize,
      FirstYearPageStart, LastYearPageStart)
  else
    FDisplayYear := EnsureRange(FDisplayYear + TDACButton(Sender).Tag, 1, LastYear);
  UpdateView;
end;

procedure TDACQuickPeriodPickerPopup.ChooseCell(Sender: TObject);
begin
  if FShowingYears then
  begin
    FDisplayYear := TDACButton(Sender).Tag;
    ToggleYearGrid(Sender);
  end
  else if Assigned(FOnChoose) then
    FOnChoose(Self, FDisplayYear, TDACButton(Sender).Tag);
end;

procedure TDACQuickPeriodPickerPopup.FooterClick(Sender: TObject);
begin
  if FShowingYears then
    ToggleYearGrid(Sender)
  else if Assigned(FOnChoose) then
    FOnChoose(Self, FDisplayYear, 0);
end;

procedure TDACQuickPeriodPickerPopup.ToggleYearGrid(Sender: TObject);
begin
  FShowingYears := not FShowingYears;
  if FShowingYears then
    FYearPageStart := FirstYearPageStart +
      ((FDisplayYear - FirstYearPageStart) div GridSize) * GridSize;
  UpdateView;
  if FShowingYears then
    FCells[FDisplayYear - Max(1, FYearPageStart) + 1].SetFocus
  else
    FYear.SetFocus;
end;

procedure TDACQuickPeriodPickerPopup.UpdateView;
var
  I, LYear, LFirstYear, LLastYear: Integer;
  LCanGoBack, LCanGoForward, LSelected: Boolean;
begin
  LFirstYear := Max(1, FYearPageStart);
  LLastYear := Min(LastYear, FYearPageStart + GridSize - 1);
  FYear.ShowIcon := not FShowingYears;
  if FShowingYears then
  begin
    FYear.Caption := Format('%d - %d', [LFirstYear, LLastYear]);
    FYear.Hint := 'Voltar aos meses';
    FFooter.Caption := 'Voltar aos meses';
    FPrevious.Hint := 'Grupo de anos anterior';
    FNext.Hint := 'Grupo de anos seguinte';
    LCanGoBack := FYearPageStart > FirstYearPageStart;
    LCanGoForward := FYearPageStart < LastYearPageStart;
  end
  else
  begin
    FYear.Caption := IntToStr(FDisplayYear);
    FYear.Hint := 'Escolher ano';
    FFooter.Caption := 'Usar ano inteiro';
    FPrevious.Hint := 'Ano anterior';
    FNext.Hint := 'Ano seguinte';
    LCanGoBack := FDisplayYear > 1;
    LCanGoForward := FDisplayYear < LastYear;
  end;
  if (not LCanGoBack and FPrevious.Focused) or
    (not LCanGoForward and FNext.Focused) then
    FYear.SetFocus;
  FPrevious.Enabled := LCanGoBack;
  FNext.Enabled := LCanGoForward;

  for I := Low(FCells) to High(FCells) do
  begin
    if FShowingYears then
    begin
      LYear := LFirstYear + I - 1;
      FCells[I].Visible := LYear <= LLastYear;
      FCells[I].Caption := IntToStr(LYear);
      FCells[I].Hint := IntToStr(LYear);
      FCells[I].Tag := LYear;
      LSelected := LYear = FDisplayYear;
    end
    else
    begin
      FCells[I].Visible := True;
      FCells[I].Caption := FLocale.ShortMonthNames[I];
      FCells[I].Hint := FLocale.LongMonthNames[I] + ' ' + IntToStr(FDisplayYear);
      FCells[I].Tag := I;
      LSelected := (FSelectedYear = FDisplayYear) and (FSelectedMonth = I);
    end;
    if LSelected then
      FCells[I].Kind := mbkPrimary
    else
      FCells[I].Kind := mbkGhost;
    // Four-digit labels need the full text area of a grid cell.
    FCells[I].ShowIcon := LSelected and not FShowingYears;
  end;
  LSelected := not FShowingYears and (FSelectedYear = FDisplayYear) and
    (FSelectedMonth = 0);
  if LSelected then
    FFooter.Kind := mbkPrimary
  else
    FFooter.Kind := mbkSecondary;
  FFooter.ShowIcon := LSelected;
end;

procedure TDACQuickPeriodPickerPopup.ThemeChanged(Sender: TObject);
var
  I: Integer;
  LMode: TDACThemeMode;
begin
  if FAnchor = nil then
    Exit;
  LMode := FAnchorTheme;
  FTokens := TDACComponentStyle.ResolveForSurface(FAnchor, LMode).Tokens.Controls;
  if LMode = dtmInherit then
    if FTokens.DateTimePopupBackground =
      TDACComponentStyle.Resolve(dtmLight).Tokens.Controls.DateTimePopupBackground then
      LMode := dtmLight
    else
      LMode := dtmDark;
  Color := TDACComponentColors.ToVclColor(FTokens.DateTimePopupBackground);
  for I := 0 to ControlCount - 1 do
    if Controls[I] is TDACButton then
      TDACButton(Controls[I]).ThemeMode := LMode;
  if Visible and HandleAllocated then
    FPaintBox.Redraw;
end;

procedure TDACQuickPeriodPickerPopup.ApplyThemeMode(AThemeMode: TDACThemeMode);
begin
  FAnchorTheme := AThemeMode;
  ThemeChanged(Self);
end;

procedure TDACQuickPeriodPickerPopup.PaintSurface(Sender: TObject;
  const ACanvas: ISkCanvas; const ADest: TRectF; const AOpacity: Single);
var
  LRect: TRectF;
begin
  ACanvas.Clear(FTokens.DateTimePopupCanvasBackground);
  LRect := ADest;
  FRenderer.FillRoundRect(ACanvas, LRect, FTokens.DateTimePopupBackground,
    Pixels(FTokens.DateTimePopupRadius), FTokens.DateTimePopupBackgroundAlpha);
  FRenderer.StrokeRoundRect(ACanvas, LRect, FTokens.DateTimePopupBorder,
    Pixels(FTokens.DateTimePopupRadius), Pixels(FTokens.DateTimePopupBorderWidth),
    FTokens.DateTimePopupBorderAlpha);
end;

function TDACQuickPeriodPickerPopup.Pixels(AValue: Single): Integer;
begin
  Result := MulDiv(Round(AValue), FLayoutPPI, USER_DEFAULT_SCREEN_DPI);
end;

procedure TDACQuickPeriodPickerPopup.LayoutControls;
var
  I, LInset, LGap, LWidth, LContentHeight, LHeader, LCell, LFooter, LNav: Integer;
  LCol, LLeft, LRight, LTop, LIcon: Integer;
begin
  LInset := Min(Pixels(FTokens.DateTimePopupInset), Min(Width, Height) div 8);
  LGap := Pixels(FTokens.DateTimePopupHeaderGap);
  LWidth := Width - 2 * LInset;
  LContentHeight := Height - 2 * LInset - (GridRows + 1) * LGap;
  LHeader := Max(1, Min(Pixels(FTokens.DateTimePopupHeaderHeight), LContentHeight div 3));
  LFooter := Max(1, Min(Pixels(FTokens.DateTimePopupFooterHeight), LContentHeight div 3));
  LCell := Max(1, Min(Pixels(FTokens.DateTimePopupCalendarCellHeight),
    (LContentHeight - LHeader - LFooter) div GridRows));
  LNav := Min(Pixels(FTokens.DateTimePopupNavigationSize), LWidth div GridColumns);
  LIcon := Pixels(FTokens.ButtonSmall.IconSize);
  FPrevious.SetBounds(LInset, LInset, LNav, LHeader);
  FPrevious.IconSize := LIcon;
  FNext.SetBounds(Width - LInset - LNav, LInset, LNav, LHeader);
  FNext.IconSize := LIcon;
  FYear.SetBounds(LInset + LNav + LGap, LInset, LWidth - 2 * (LNav + LGap), LHeader);
  FYear.IconSize := LIcon;

  for I := Low(FCells) to High(FCells) do
  begin
    LCol := (I - 1) mod GridColumns;
    LLeft := LInset + LCol * (LWidth + LGap) div GridColumns;
    LRight := LInset + (LCol + 1) * (LWidth + LGap) div GridColumns - LGap;
    LTop := LInset + LHeader + LGap + (I - 1) div GridColumns * (LCell + LGap);
    FCells[I].SetBounds(LLeft, LTop, LRight - LLeft, LCell);
    FCells[I].IconSize := LIcon;
  end;

  FFooter.SetBounds(LInset, Height - LInset - LFooter, LWidth, LFooter);
  FFooter.IconSize := LIcon;
end;

procedure TDACQuickPeriodPickerPopup.PositionForAnchor;
var
  LAnchor, LWork: TRect;
  LMonitor: TMonitor;
  LWidth, LHeight, LTop, LLeft, LOffset: Integer;
begin
  GetWindowRect(FAnchor.Handle, LAnchor);
  LMonitor := Screen.MonitorFromRect(LAnchor, mdNearest);
  LWork := LMonitor.WorkareaRect;
  FLayoutPPI := LMonitor.PixelsPerInch;
  if (PopupParent <> nil) and (PopupParent.Monitor.Handle = LMonitor.Handle) then
    FLayoutPPI := TAnchorAccess(FAnchor).GetParentCurrentDpi;
  if FLayoutPPI <= 0 then
    FLayoutPPI := USER_DEFAULT_SCREEN_DPI;
  ScaleForPPI(FLayoutPPI);
  LWidth := Min(LWork.Width, Max(LAnchor.Width, Pixels(FTokens.DateTimePopupWidth)));
  LHeight := Min(LWork.Height, Pixels(2 * FTokens.DateTimePopupInset +
    FTokens.DateTimePopupHeaderHeight +
    GridRows * FTokens.DateTimePopupCalendarCellHeight +
    (GridRows + 1) * FTokens.DateTimePopupHeaderGap + FTokens.DateTimePopupFooterHeight));
  LOffset := Pixels(FTokens.DateTimePopupOffset);
  LTop := LAnchor.Bottom + LOffset;
  if LTop + LHeight > LWork.Bottom then
    LTop := LAnchor.Top - LOffset - LHeight;
  LTop := EnsureRange(LTop, LWork.Top, LWork.Bottom - LHeight);
  LLeft := EnsureRange(LAnchor.Left, LWork.Left, LWork.Right - LWidth);
  SetBounds(LLeft, LTop, LWidth, LHeight);
  LayoutControls;
end;

procedure TDACQuickPeriodPickerPopup.ShowFor(const AAnchor: TWinControl;
  AThemeMode: TDACThemeMode; ADisplayYear, ASelectedYear, ASelectedMonth: Word);
begin
  FAnchor := AAnchor;
  PopupParent := GetParentForm(AAnchor);
  FSelectedYear := ASelectedYear;
  FSelectedMonth := ASelectedMonth;
  FDisplayYear := ADisplayYear;
  FLocale := TFormatSettings.Create;
  FShowingYears := False;
  ApplyThemeMode(AThemeMode);
  UpdateView;
  PositionForAnchor;
  ActiveControl := FYear;
  if FSelectedYear = FDisplayYear then
    if FSelectedMonth = 0 then
      ActiveControl := FFooter
    else
      ActiveControl := FCells[FSelectedMonth];
  Show;
  // A hidden popup can retain the last Skia frame through a theme change.
  if Visible and HandleAllocated then
    FPaintBox.Redraw;
end;

end.
