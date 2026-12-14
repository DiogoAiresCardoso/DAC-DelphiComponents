unit DAC.Components.Controls.Pagination;

interface

uses
  System.Classes,
  System.Skia,
  System.Types,
  System.UITypes,
  Winapi.Messages,
  Winapi.Windows,
  Vcl.Controls,
  Vcl.Graphics,
  Vcl.Skia,
  DAC.Components.Controls.Button,
  DAC.Components.Controls.ComboBox,
  DAC.Components.DesignSystem.IconAssets,
  DAC.Components.DesignSystem.Theme,
  DAC.Components.Skia.Renderer;

type
  TDACPagination = class(TCustomControl)
  private
    FButtons: array[0..8] of TDACButton;
    FPageCount: Integer;
    FPageIndex: Integer;
    FPageSize: Integer;
    FPageSizeCombo: TDACComboBox;
    FPageSizeItems: TStringList;
    FPageSizeText: string;
    FShowPageSize: Boolean;
    FOnChange: TNotifyEvent;
    FPaintBox: TSkPaintBox;
    FRenderer: TDACSkiaRenderer;
    FThemeMode: TDACThemeMode;
    FUpdatingLayout: Boolean;
    FMeasuredComboWidth: Integer;
    FMeasuredPPI: Integer;
    FScalingPPI: Integer;
    procedure ButtonClick(Sender: TObject);
    procedure CMEnabledChanged(var AMessage: TMessage); message CM_ENABLEDCHANGED;
    procedure CMParentColorChanged(var AMessage: TMessage); message CM_PARENTCOLORCHANGED;
    procedure CMShowingChanged(var AMessage: TMessage); message CM_SHOWINGCHANGED;
    procedure ComboChange(Sender: TObject);
    function CreatePaginationButton(const AIndex: Integer): TDACButton;
    function ExtractPageSize(const AText: string; const ADefault: Integer): Integer;
    function GetPageSizeItems: TStrings;
    function IsParentChainVisible: Boolean;
    function PageButtonCount: Integer;
    function PageButtonStart: Integer;
    function PageSizeComboWidth: Integer;
    function PageSizeDisplayText(const AValue: Integer): string;
    function Pixels(const AValue: Single): Integer;
    function ParentSurfaceColor: TAlphaColor;
    procedure PageSizeItemsChanged(Sender: TObject);
    procedure PaintBoxDraw(Sender: TObject; const ACanvas: ISkCanvas;
      const ADest: TRectF; const AOpacity: Single);
    procedure RefreshChildren(const AUpdateCombo: Boolean = False);
    procedure SelectButton(const AIndex: Integer);
    procedure SetPageCount(const AValue: Integer);
    procedure SetPageIndex(const AValue: Integer);
    procedure SetPageSize(const AValue: Integer);
    procedure SetPageSizeItems(const AValue: TStrings);
    procedure SetPageSizeText(const AValue: string);
    procedure SetShowPageSize(const AValue: Boolean);
    procedure SetThemeMode(const AValue: TDACThemeMode);
    procedure ThemeChanged(Sender: TObject);
    procedure UpdateButtonState;
    procedure UpdateChildZOrder;
    procedure UpdateComboItems;
    procedure UpdateLayout;
    procedure UpdatePaintBoxBounds;
    procedure WMEraseBkgnd(var AMessage: TWMEraseBkgnd); message WM_ERASEBKGND;
  protected
    procedure ChangeScale(M, D: Integer; isDpiChange: Boolean); override;
    procedure CreateWnd; override;
    procedure Loaded; override;
    procedure Resize; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure SetBounds(ALeft, ATop, AWidth, AHeight: Integer); override;
    function ResolvedBackgroundColor: TAlphaColor;
    procedure Redraw;
  published
    property Align;
    property Anchors;
    property Constraints;
    property Enabled;
    property Hint;
    property PageCount: Integer read FPageCount write SetPageCount default 5;
    property PageIndex: Integer read FPageIndex write SetPageIndex default 1;
    property PageSize: Integer read FPageSize write SetPageSize default 10;
    property PageSizeItems: TStrings read GetPageSizeItems write SetPageSizeItems;
    property PageSizeText: string read FPageSizeText write SetPageSizeText;
    property ParentShowHint;
    property PopupMenu;
    property ShowHint;
    property ShowPageSize: Boolean read FShowPageSize write SetShowPageSize default True;
    property TabOrder;
    property TabStop default True;
    property ThemeMode: TDACThemeMode read FThemeMode write SetThemeMode default dtmInherit;
    property Visible;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    property OnClick;
    property OnDblClick;
    property OnEnter;
    property OnExit;
    property OnKeyDown;
    property OnKeyPress;
    property OnKeyUp;
    property OnMouseDown;
    property OnMouseEnter;
    property OnMouseLeave;
    property OnMouseMove;
    property OnMouseUp;
  end;

implementation

uses
  DAC.Components.Accessibility.Model, DAC.Components.UIA.Host,
  System.Math,
  System.SysUtils,
  Vcl.Forms,
  DAC.Components.DesignSystem.ColorTokens,
  DAC.Components.DesignSystem.ComponentStyle,
  DAC.Components.DesignSystem.ControlTokens;

constructor TDACPagination.Create(AOwner: TComponent);
var
  I: Integer;
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csAcceptsControls, csClickEvents];
  Width := Round(TDACComponentStyle.Resolve(dtmInherit).Tokens.Controls.PaginationDefaultWidth);
  Height := Round(TDACComponentStyle.Resolve(dtmInherit).Tokens.Controls.PaginationDefaultHeight);
  TabStop := True;
  ParentColor := False;
  StyleElements := [];
  FThemeMode := dtmInherit;

  FPageCount := TDACComponentStyle.ResolveForSurface(Self, FThemeMode).
    Tokens.Controls.PaginationDefaultPageCount;
  FPageIndex := TDACComponentStyle.ResolveForSurface(Self, FThemeMode).
    Tokens.Controls.PaginationDefaultPageIndex;
  FPageSize := TDACComponentStyle.ResolveForSurface(Self, FThemeMode).
    Tokens.Controls.PaginationDefaultPageSize;
  FPageSizeText := PageSizeDisplayText(FPageSize);
  FShowPageSize := True;
  TDACThemeManager.RegisterListener(Self, ThemeChanged);

  FPageSizeItems := TStringList.Create;
  FPageSizeItems.OnChange := PageSizeItemsChanged;
  FPageSizeItems.Add(PageSizeDisplayText(10));
  FPageSizeItems.Add(PageSizeDisplayText(25));
  FPageSizeItems.Add(PageSizeDisplayText(50));
  FPageSizeItems.Add(PageSizeDisplayText(100));

  FRenderer := TDACSkiaRenderer.Create;
  FPaintBox := TSkPaintBox.Create(Self);
  FPaintBox.Parent := Self;
  FPaintBox.SetSubComponent(True);
  FPaintBox.StyleElements := [];
  FPaintBox.OnDraw := PaintBoxDraw;

  for I := Low(FButtons) to High(FButtons) do
    FButtons[I] := CreatePaginationButton(I);

  FPageSizeCombo := TDACComboBox.Create(Self);
  FPageSizeCombo.Parent := Self;
  FPageSizeCombo.SetSubComponent(True);
  FPageSizeCombo.StyleElements := [];
  FPageSizeCombo.TabStop := True;
  FPageSizeCombo.OnChange := ComboChange;

  RefreshChildren(True);
end;

destructor TDACPagination.Destroy;
begin
  TDACThemeManager.UnregisterListener(Self);
  FPaintBox.Free;
  FRenderer.Free;
  FPageSizeItems.Free;
  inherited;
end;

procedure TDACPagination.ButtonClick(Sender: TObject);
begin
  if Sender is TDACButton then
    SelectButton(TDACButton(Sender).Tag);
end;

procedure TDACPagination.ChangeScale(M, D: Integer; isDpiChange: Boolean);
begin
  { VCL scales children before updating their parent's current DPI. Use the
    target DPI during this pass so Resize does not restore the old metrics. }
  if isDpiChange then
    FScalingPPI := M;
  try
    inherited;
    Redraw;
  finally
    FScalingPPI := 0;
  end;
end;
procedure TDACPagination.CMEnabledChanged(var AMessage: TMessage);
begin
  inherited;
  UpdateButtonState;
end;

procedure TDACPagination.CMParentColorChanged(var AMessage: TMessage);
begin
  inherited;
  Redraw;
end;

procedure TDACPagination.CMShowingChanged(var AMessage: TMessage);
begin
  inherited;
  if Showing then
    Redraw;
  if not Showing then
    RefreshChildren(False);
end;

procedure TDACPagination.ComboChange(Sender: TObject);
begin
  if FPageSizeCombo = nil then
    Exit;

  SetPageSize(ExtractPageSize(FPageSizeCombo.Text, FPageSize));
end;

function TDACPagination.CreatePaginationButton(
  const AIndex: Integer): TDACButton;
begin
  Result := TDACButton.Create(Self);
  Result.Parent := Self;
  Result.SetSubComponent(True);
  Result.Cursor := crHandPoint;
  Result.Kind := mbkSecondary;
  Result.Size := mbsSmall;
  Result.TabStop := True;
  Result.Tag := AIndex;
  Result.OnClick := ButtonClick;
end;

procedure DescribePagination(Control: TObject; M: TDACAccessibilityModel);
var C: TDACPagination;
begin
  C := TDACPagination(Control);
  M.Root.Kind := acGroup;
  M.Root.Name := 'Paginador';
  M.Root.Status := IntToStr(C.PageIndex);
end;

procedure TDACPagination.CreateWnd;
begin
  inherited;
  DacUIAAttach(Self,DescribePagination);
  Redraw;
end;

function TDACPagination.ExtractPageSize(const AText: string;
  const ADefault: Integer): Integer;
var
  I: Integer;
  LDigits: string;
begin
  LDigits := '';
  for I := 1 to Length(AText) do
  begin
    if CharInSet(AText[I], ['0'..'9']) then
      LDigits := LDigits + AText[I]
    else if LDigits <> '' then
      Break;
  end;

  if not TryStrToInt(LDigits, Result) then
    Result := ADefault;
  Result := Max(1, Result);
end;

function TDACPagination.GetPageSizeItems: TStrings;
begin
  Result := FPageSizeItems;
end;

function TDACPagination.IsParentChainVisible: Boolean;
var
  LParent: TWinControl;
begin
  Result := Visible;
  LParent := Parent;
  while Result and (LParent <> nil) do
  begin
    Result := LParent.Visible;
    LParent := LParent.Parent;
  end;
end;

procedure TDACPagination.Loaded;
begin
  inherited;
  Redraw;
end;

procedure TDACPagination.PaintBoxDraw(Sender: TObject; const ACanvas: ISkCanvas;
  const ADest: TRectF; const AOpacity: Single);
var
  LTokens: TDACControlTokens;
  LBounds: TRectF;
  LBorderWidth: Integer;
begin
  if ACanvas = nil then
    Exit;
  LTokens := TDACComponentStyle.ResolveForSurface(Self, FThemeMode).Tokens.Controls;
  LBorderWidth := Pixels(LTokens.PaginationBorderWidth);
  LBounds := TRectF.Create(LBorderWidth / 2, LBorderWidth / 2,
    ADest.Width - LBorderWidth / 2, ADest.Height - LBorderWidth / 2);
  ACanvas.Clear(ParentSurfaceColor);
  FRenderer.FillRoundRect(ACanvas, LBounds, LTokens.PaginationBackground,
    Pixels(LTokens.PaginationRadius), LTokens.AlphaOpaque);
  FRenderer.StrokeRoundRect(ACanvas, LBounds, LTokens.PaginationBorder,
    Pixels(LTokens.PaginationRadius), LBorderWidth, LTokens.AlphaOpaque);
end;

function TDACPagination.ParentSurfaceColor: TAlphaColor;
begin
  Result := TDACComponentColors.ResolveParentSurface(Self);
end;

function TDACPagination.ResolvedBackgroundColor: TAlphaColor;
begin
  Result := TDACComponentStyle.ResolveForSurface(Self, FThemeMode).Tokens.Controls.PaginationBackground;
end;

function TDACPagination.PageButtonCount: Integer;
var
  LAvailable: Integer;
  LButtonSize: Integer;
  LComboWidth: Integer;
  LGap: Integer;
  LTokens: TDACControlTokens;
begin
  LTokens := TDACComponentStyle.ResolveForSurface(Self, FThemeMode).Tokens.Controls;
  LButtonSize := Pixels(LTokens.PaginationButtonSize);
  LGap := Pixels(LTokens.PaginationGap);
  LAvailable := Width - LGap;
  LComboWidth := PageSizeComboWidth;
  { Keep all four navigation actions and the selected page. On narrower hosts
    reduce the number of page shortcuts before moving the selector below. }
  if FShowPageSize and (LAvailable >= 5 * LButtonSize + 4 * LGap +
    Pixels(LTokens.PaginationPageSizeGap) + LComboWidth) then
    Dec(LAvailable, Pixels(LTokens.PaginationPageSizeGap) + LComboWidth);
  Result := Min(LTokens.PaginationVisiblePageButtonCount, Max(1, FPageCount));
  Result := Min(Result, Max(1, (LAvailable + LGap) div
    Max(1, LButtonSize + LGap) - 4));
end;

function TDACPagination.PageButtonStart: Integer;
var
  LHalf: Integer;
begin
  if FPageCount <= PageButtonCount then
    Exit(1);

  LHalf := PageButtonCount div 2;
  Result := FPageIndex - LHalf;
  Result := Max(1, Result);
  Result := Min(Result, FPageCount - PageButtonCount + 1);
end;

function TDACPagination.PageSizeComboWidth: Integer;
var
  I: Integer;
  LBitmap: TBitmap;
  LTextWidth: Integer;
  LTokens: TDACControlTokens;
begin
  LTokens := TDACComponentStyle.ResolveForSurface(Self, FThemeMode).Tokens.Controls;
  if (FMeasuredComboWidth > 0) and (FMeasuredPPI = Pixels(96)) then
    Exit(FMeasuredComboWidth);
  Result := Pixels(LTokens.PaginationComboWidth);
  LBitmap := TBitmap.Create;
  try
    { A separate canvas also works before Parent/Handle exist in the designer. }
    LBitmap.Canvas.Font.Name := TDACComponentStyle.FontFamily;
    LBitmap.Canvas.Font.Height := -MulDiv(Round(LTokens.ComboBoxSmallTextSize),
      Pixels(96), 72);
    LTextWidth := LBitmap.Canvas.TextWidth(PageSizeDisplayText(FPageSize));
    if FPageSizeItems <> nil then
      for I := 0 to FPageSizeItems.Count - 1 do
        LTextWidth := Max(LTextWidth, LBitmap.Canvas.TextWidth(FPageSizeItems[I]));
    { These are the selector's actual native text/arrow reserves. Its field
      chrome owns those metrics; do not let page shortcuts consume them. }
    Result := Max(Result, LTextWidth + Round(LTokens.InputNativeHorizontalPadding +
      LTokens.ComboBoxNativeRightReserve) + Pixels(LTokens.PaginationGap));
    FMeasuredComboWidth := Result;
    FMeasuredPPI := Pixels(96);
  finally
    LBitmap.Free;
  end;
end;

function TDACPagination.Pixels(const AValue: Single): Integer;
var
  LPPI: Integer;
begin
  LPPI := FScalingPPI;
  if LPPI <= 0 then
    LPPI := GetParentCurrentDpi;
  if LPPI <= 0 then
    LPPI := Screen.PixelsPerInch;
  if LPPI <= 0 then
    LPPI := 96;
  Result := MulDiv(Round(AValue), LPPI, 96);
end;

function TDACPagination.PageSizeDisplayText(const AValue: Integer): string;
begin
  Result := Format('%d / pagina', [AValue]);
end;

procedure TDACPagination.PageSizeItemsChanged(Sender: TObject);
begin
  FMeasuredComboWidth := 0;
  if csDestroying in ComponentState then
    Exit;

  RefreshChildren(True);
  Redraw;
end;

procedure TDACPagination.Resize;
begin
  inherited;
  Redraw;
end;

procedure TDACPagination.Redraw;
var
  I: Integer;
begin
  DacUIAChanged(Self);
  if FUpdatingLayout then
    Exit;
  if not (not (csLoading in ComponentState) and not (csDestroying in ComponentState) and
    not (csDesigning in ComponentState) and (Parent <> nil) and HandleAllocated and
    Parent.HandleAllocated) then
    Exit;
  RefreshChildren(False);
  if FPaintBox <> nil then
    FPaintBox.Redraw;
  for I := Low(FButtons) to High(FButtons) do
    if FButtons[I] <> nil then
      FButtons[I].Redraw;
  if FPageSizeCombo <> nil then
    FPageSizeCombo.Redraw;
  Invalidate;
end;

procedure TDACPagination.SelectButton(const AIndex: Integer);
var
  LPage: Integer;
  LPageCount: Integer;
begin
  LPageCount := PageButtonCount;
  case AIndex of
    0:
      LPage := 1;
    1:
      LPage := FPageIndex - 1;
  else
    if AIndex = 2 + LPageCount then
      LPage := FPageIndex + 1
    else if AIndex = 3 + LPageCount then
      LPage := FPageCount
    else
      LPage := PageButtonStart + (AIndex - 2);
  end;

  SetPageIndex(LPage);
end;

procedure TDACPagination.RefreshChildren(const AUpdateCombo: Boolean);
begin
  if (csLoading in ComponentState) or (csDestroying in ComponentState) or
    (csDesigning in ComponentState) or (Parent = nil) or not HandleAllocated or
    not Parent.HandleAllocated then
    Exit;

  if AUpdateCombo or (FPageSizeCombo.Items.Count = 0) then
    UpdateComboItems;
  UpdateLayout;
  UpdateButtonState;
  UpdateChildZOrder;
end;

procedure TDACPagination.SetBounds(ALeft, ATop, AWidth, AHeight: Integer);
var
  LButtonSize: Integer;
  LComboHeight: Integer;
  LComboWidth: Integer;
  LGap: Integer;
  LMinimumWidth: Integer;
  LMinimumHeight: Integer;
  LTokens: TDACControlTokens;
begin
  LTokens := TDACComponentStyle.ResolveForSurface(Self, FThemeMode).Tokens.Controls;
  LButtonSize := Pixels(LTokens.PaginationButtonSize);
  LGap := Pixels(LTokens.PaginationGap);
  LMinimumWidth := 5 * LButtonSize + 5 * LGap;
  LMinimumHeight := LButtonSize + LGap;
  if FShowPageSize then
  begin
    LComboWidth := PageSizeComboWidth;
    { TDACComboBox exposes a fixed tokenized chrome height. Center that visible
      chrome itself, rather than a taller host with an empty bottom strip. }
    LComboHeight := Round(LTokens.ComboBoxSmallChromeHeight);
    AWidth := Max(AWidth, LComboWidth + LGap);
    LMinimumHeight := Max(LButtonSize, LComboHeight) + LGap;
    if AWidth < LMinimumWidth + Pixels(LTokens.PaginationPageSizeGap) + LComboWidth then
      LMinimumHeight := LButtonSize + LComboHeight + 2 * LGap;
  end;
  inherited SetBounds(ALeft, ATop, Max(AWidth, LMinimumWidth),
    Max(AHeight, LMinimumHeight));
end;

procedure TDACPagination.SetPageCount(const AValue: Integer);
var
  LValue: Integer;
begin
  LValue := Max(1, AValue);
  if FPageCount = LValue then
    Exit;

  FPageCount := LValue;
  if FPageIndex > FPageCount then
    FPageIndex := FPageCount;
  Redraw;
end;

procedure TDACPagination.SetPageIndex(const AValue: Integer);
var
  LValue: Integer;
begin
  LValue := Max(1, Min(AValue, FPageCount));
  if FPageIndex = LValue then
    Exit;

  FPageIndex := LValue;
  Redraw;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TDACPagination.SetPageSize(const AValue: Integer);
var
  LValue: Integer;
begin
  LValue := Max(1, AValue);
  if FPageSize = LValue then
  begin
    FPageSizeText := PageSizeDisplayText(FPageSize);
    RefreshChildren(True);
    Exit;
  end;

  FPageSize := LValue;
  FMeasuredComboWidth := 0;
  FPageSizeText := PageSizeDisplayText(FPageSize);
  RefreshChildren(True);
  Redraw;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TDACPagination.SetPageSizeItems(const AValue: TStrings);
begin
  FPageSizeItems.Assign(AValue);
  RefreshChildren(True);
  Redraw;
end;

procedure TDACPagination.SetPageSizeText(const AValue: string);
begin
  if FPageSizeText = AValue then
    Exit;

  FPageSizeText := AValue;
  FPageSize := ExtractPageSize(AValue, FPageSize);
  FMeasuredComboWidth := 0;
  RefreshChildren(True);
  Redraw;
end;

procedure TDACPagination.SetShowPageSize(const AValue: Boolean);
begin
  if FShowPageSize = AValue then
    Exit;

  FShowPageSize := AValue;
  Redraw;
end;

procedure TDACPagination.SetThemeMode(const AValue: TDACThemeMode);
var
  I: Integer;
begin
  if FThemeMode = AValue then
  begin
    ThemeChanged(Self);
    Exit;
  end;
  FThemeMode := AValue;
  for I := Low(FButtons) to High(FButtons) do
    if FButtons[I] <> nil then
      FButtons[I].ThemeMode := AValue;
  if FPageSizeCombo <> nil then
    FPageSizeCombo.ThemeMode := AValue;
  ThemeChanged(Self);
end;

procedure TDACPagination.ThemeChanged(Sender: TObject);
var
  I: Integer;
begin
  FMeasuredComboWidth := 0;
  for I := Low(FButtons) to High(FButtons) do
    if FButtons[I] <> nil then
      FButtons[I].ThemeMode := FThemeMode;
  if FPageSizeCombo <> nil then
    FPageSizeCombo.ThemeMode := FThemeMode;
  Redraw;
end;

procedure TDACPagination.UpdateButtonState;
var
  I: Integer;
  LEnabled: Boolean;
  LPage: Integer;
  LPageCount: Integer;
begin
  LPageCount := PageButtonCount;

  for I := Low(FButtons) to High(FButtons) do
  begin
    if FButtons[I] = nil then
      Continue;

    LEnabled := Enabled and (FPageCount > 0);
    case I of
      0, 1:
        LEnabled := LEnabled and (FPageIndex > 1);
    else
      if I = 2 + LPageCount then
        LEnabled := LEnabled and (FPageIndex < FPageCount)
      else if I = 3 + LPageCount then
        LEnabled := LEnabled and (FPageIndex < FPageCount)
      else if (I >= 2) and (I < 2 + LPageCount) then
      begin
        LPage := PageButtonStart + (I - 2);
        FButtons[I].Caption := IntToStr(LPage);
        FButtons[I].Kind := mbkSecondary;
        FButtons[I].ShowIcon := False;
        if LPage = FPageIndex then
          FButtons[I].Kind := mbkPrimary;
      end
      else
        LEnabled := False;
    end;

    FButtons[I].Enabled := LEnabled;
  end;

  if FPageSizeCombo <> nil then
    FPageSizeCombo.Enabled := Enabled and FShowPageSize;
end;

procedure TDACPagination.UpdateChildZOrder;
var
  I: Integer;
begin
  if (csLoading in ComponentState) or (csDestroying in ComponentState) then
    Exit;
  if csDesigning in ComponentState then
    Exit;
  if (Parent = nil) or not HandleAllocated or not Parent.HandleAllocated or
    not Showing then
    Exit;

  if FPaintBox <> nil then
    FPaintBox.SendToBack;

  for I := Low(FButtons) to High(FButtons) do
    if (FButtons[I] <> nil) and FButtons[I].Visible then
      FButtons[I].BringToFront;

  if (FPageSizeCombo <> nil) and FPageSizeCombo.Visible then
    FPageSizeCombo.BringToFront;
end;

procedure TDACPagination.UpdateComboItems;
var
  LIndex: Integer;
  LText: string;
begin
  if FPageSizeCombo = nil then
    Exit;

  LText := PageSizeDisplayText(FPageSize);
  FPageSizeText := LText;
  FPageSizeCombo.Items.Assign(FPageSizeItems);
  LIndex := FPageSizeCombo.Items.IndexOf(LText);
  if LIndex < 0 then
  begin
    FPageSizeCombo.Items.Add(LText);
    LIndex := FPageSizeCombo.Items.IndexOf(LText);
  end;
  FPageSizeCombo.ItemIndex := LIndex;
  FPageSizeCombo.Text := LText;
end;

procedure TDACPagination.UpdateLayout;
var
  I: Integer;
  LTokens: TDACControlTokens;
  LButtonSize: Integer;
  LComboHeight: Integer;
  LComboWidth: Integer;
  LGap: Integer;
  LInset: Integer;
  LLeft: Integer;
  LPage: Integer;
  LPageCount: Integer;
  LShowChildren: Boolean;
  LTop: Integer;
  LWrapCombo: Boolean;
begin
  if (csLoading in ComponentState) or (csDestroying in ComponentState) or
    (csDesigning in ComponentState) or (Parent = nil) or not HandleAllocated or
    not Parent.HandleAllocated or FUpdatingLayout then
    Exit;
  FUpdatingLayout := True;
  DisableAlign;
  try
    SetBounds(Left, Top, Width, Height);
    UpdatePaintBoxBounds;
    LTokens := TDACComponentStyle.ResolveForSurface(Self, FThemeMode).Tokens.Controls;
    LButtonSize := Pixels(LTokens.PaginationButtonSize);
    LGap := Pixels(LTokens.PaginationGap);
    LInset := LGap div 2;
    LComboWidth := PageSizeComboWidth;
    LComboHeight := Round(LTokens.ComboBoxSmallChromeHeight);
    LWrapCombo := FShowPageSize and (Width < 5 * LButtonSize + 5 * LGap +
      Pixels(LTokens.PaginationPageSizeGap) + LComboWidth);
    LTop := Max(0, (Height - LButtonSize) div 2);
    if LWrapCombo then
      LTop := LInset;
    LLeft := LInset;
    LPageCount := PageButtonCount;
    LShowChildren := IsParentChainVisible or (csDesigning in ComponentState);

    for I := Low(FButtons) to High(FButtons) do
    begin
      if FButtons[I] = nil then
        Continue;

      if FButtons[I].Parent <> Self then
        FButtons[I].Parent := Self;
      FButtons[I].Visible := LShowChildren and (I < LPageCount + 4);
      if not FButtons[I].Visible then
        Continue;

      FButtons[I].SetBounds(LLeft, LTop, LButtonSize, LButtonSize);
      FButtons[I].ShowIcon := I < 2;
      FButtons[I].IconSize := Pixels(LTokens.PaginationIconSize);
      FButtons[I].Kind := mbkSecondary;

      case I of
        0:
          begin
            FButtons[I].Caption := '';
            FButtons[I].IconKind := mikFirstPage;
            FButtons[I].ShowIcon := True;
          end;
        1:
          begin
            FButtons[I].Caption := '';
            FButtons[I].IconKind := mikChevronLeft;
            FButtons[I].ShowIcon := True;
          end;
      else
        if I = 2 + LPageCount then
        begin
          FButtons[I].Caption := '';
          FButtons[I].IconKind := mikChevronRight;
          FButtons[I].ShowIcon := True;
        end
        else if I = 3 + LPageCount then
        begin
          FButtons[I].Caption := '';
          FButtons[I].IconKind := mikLastPage;
          FButtons[I].ShowIcon := True;
        end
        else
        begin
          LPage := PageButtonStart + (I - 2);
          FButtons[I].Caption := IntToStr(LPage);
          FButtons[I].ShowIcon := False;
        end;
      end;

      Inc(LLeft, LButtonSize + LGap);
    end;

    if FPageSizeCombo <> nil then
    begin
      if FPageSizeCombo.Parent <> Self then
        FPageSizeCombo.Parent := Self;
      FPageSizeCombo.Visible := LShowChildren and FShowPageSize;
      if FPageSizeCombo.Visible then
      begin
        LTop := Max(LInset, (Height - LComboHeight) div 2);
        if LWrapCombo then
          LTop := Height - LInset - LComboHeight;
        FPageSizeCombo.SetBounds(Width - LInset - LComboWidth,
          LTop, LComboWidth, LComboHeight);
      end;
    end;
  finally
    EnableAlign;
    FUpdatingLayout := False;
  end;
end;

procedure TDACPagination.UpdatePaintBoxBounds;
var
  LHeight: Integer;
  LWidth: Integer;
begin
  if (FPaintBox = nil) or (csLoading in ComponentState) or
    (csDestroying in ComponentState) or (csDesigning in ComponentState) or
    (Parent = nil) or not HandleAllocated or not Parent.HandleAllocated then
    Exit;
  LWidth := ClientWidth;
  LHeight := ClientHeight;
  FPaintBox.SetBounds(0, 0, LWidth, LHeight);
end;

procedure TDACPagination.WMEraseBkgnd(var AMessage: TWMEraseBkgnd);
var
  LBrush: HBRUSH;
begin
  LBrush := CreateSolidBrush(ColorToRGB(
    TDACComponentColors.ToVclColor(ParentSurfaceColor)));
  try
    Winapi.Windows.FillRect(AMessage.DC, ClientRect, LBrush);
  finally
    DeleteObject(LBrush);
  end;
  AMessage.Result := 1;
end;

end.

