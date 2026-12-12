unit DAC.Components.WindowFrame;

interface

uses
  System.Types, Winapi.Windows, DAC.Components.TitleBarLayout,
  DAC.Components.DesignSystem.WindowTheme, DAC.Components.Skia.RasterSurface,
  DAC.Components.Skia.Renderer;

type
  TDACWindowFrame = class
  private
    FWindow: HWND;
    FRenderer: TDACSkiaRenderer;
    FBuffer: TDACRasterSurface;
    FPalette: TDACWindowPalette;
    FLayout: TDACTitleLayout;
    FWindowRect, FClient: TRect;
    FDisabled: TDACBarActions;
    FHot, FPressed: TDACBarAction;
    FFont: HFONT;
    FIcon: HICON;
    FDpi: Integer;
    FMaximized, FPainting: Boolean;
    function LocalPoint(L: LPARAM; Client: Boolean): TPoint;
    function ScreenRect(const R: TRect): TRect;
    function Prepare: Boolean;
    procedure PaintText(DC: HDC);
    procedure UpdateHot(AAction: TDACBarAction);
    procedure TitleBarInfo(L: LPARAM);
  public
    constructor Create(AWindow: HWND);
    destructor Destroy; override;
    procedure SetPalette(const APalette: TDACWindowPalette);
    procedure Paint;
    procedure Cancel;
    procedure GetRects(out ATitle: TRect; out AButtons: TDACButtonRects);
    function Handle(Msg: UINT; W: WPARAM; L: LPARAM; out Value: LRESULT): Boolean;
  end;

implementation

uses
  System.Math, System.SysUtils, Winapi.Messages, Winapi.CommCtrl,
  DAC.Components.WindowDwm, DAC.Components.Skia.TitleBarPainter,
  DAC.Components.DesignSystem.ColorTokens;

const
  HitCodes: array[TDACBarAction] of Integer =
    (HTNOWHERE, HTMINBUTTON, HTMAXBUTTON, HTHELP, HTCLOSE);
  Commands: array[TDACBarAction] of UINT =
    (0, SC_MINIMIZE, SC_MAXIMIZE, SC_CONTEXTHELP, SC_CLOSE);

constructor TDACWindowFrame.Create(AWindow: HWND);
begin
  inherited Create;
  FWindow := AWindow;
  FRenderer := TDACSkiaRenderer.Create;
  FBuffer := TDACRasterSurface.Create;
end;

destructor TDACWindowFrame.Destroy;
begin
  if FFont <> 0 then DeleteObject(FFont);
  FBuffer.Free;
  FRenderer.Free;
  inherited;
end;

procedure TDACWindowFrame.SetPalette(const APalette: TDACWindowPalette);
begin
  if FPalette.Family <> APalette.Family then FDpi := 0;
  FPalette := APalette;
end;

function TDACWindowFrame.ScreenRect(const R: TRect): TRect;
begin
  Result := R;
  if not R.IsEmpty then OffsetRect(Result, FWindowRect.Left, FWindowRect.Top);
end;

function TDACWindowFrame.LocalPoint(L: LPARAM; Client: Boolean): TPoint;
begin
  Result := SmallPointToPoint(TSmallPoint(Longint(L)));
  if Client then ClientToScreen(FWindow, Result);
  Dec(Result.X, FWindowRect.Left);
  Dec(Result.Y, FWindowRect.Top);
end;

function TDACWindowFrame.Prepare: Boolean;
var
  Actions: TDACBarActions;
  Style, ExStyle: NativeInt;
  A: TDACBarAction;
  P: TPoint;
  Bounds: TRect;
  Dpi, Offset: Integer;
  Menu: HMENU;
  State: UINT;
  Font: HFONT;
begin
  Result := False;
  if IsIconic(FWindow) or not GetWindowRect(FWindow, FWindowRect)
    or not GetClientRect(FWindow, FClient) then Exit;
  P := Point(0,0);
  if not ClientToScreen(FWindow, P) then Exit;
  OffsetRect(FClient, P.X-FWindowRect.Left, P.Y-FWindowRect.Top);
  if (FClient.Top <= 0) or (FWindowRect.Width <= 0) then Exit;
  Dpi := DACWindowDpi(FWindow);
  if Dpi <> FDpi then
  begin
    Font := CreateFont(-MulDiv(13, Dpi, 96), 0, 0, 0, FW_SEMIBOLD, 0, 0, 0,
      DEFAULT_CHARSET, OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS, CLEARTYPE_QUALITY,
      DEFAULT_PITCH, PChar(FPalette.Family));
    if Font = 0 then RaiseLastOSError;
    if FFont <> 0 then DeleteObject(FFont);
    FFont := Font;
    FDpi := Dpi;
  end;
  FMaximized := IsZoomed(FWindow);
  Style := GetWindowLongPtr(FWindow, GWL_STYLE);
  ExStyle := GetWindowLongPtr(FWindow, GWL_EXSTYLE);
  Offset := 0;
  if FMaximized then Offset := Max(0, FClient.Left);
  Bounds := Rect(Offset, Offset, FWindowRect.Width - Offset, FClient.Top);
  Actions := [];
  FDisabled := [];
  FIcon := 0;
  if (Style and WS_SYSMENU) <> 0 then
  begin
    Include(Actions, tbaClose);
    if (Style and (WS_MAXIMIZEBOX or WS_MINIMIZEBOX)) <> 0 then
    begin
      Include(Actions, tbaMinimize);
      Include(Actions, tbaMaximize);
      if (Style and WS_MINIMIZEBOX) = 0 then Include(FDisabled, tbaMinimize);
      if (Style and WS_MAXIMIZEBOX) = 0 then Include(FDisabled, tbaMaximize);
    end;
    if (ExStyle and WS_EX_DLGMODALFRAME) = 0 then
    begin
      FIcon := SendMessage(FWindow, WM_GETICON, ICON_SMALL, 0);
      if FIcon = 0 then FIcon := SendMessage(FWindow, WM_GETICON, ICON_BIG, 0);
      if FIcon = 0 then FIcon := GetClassLongPtr(FWindow, GCL_HICON);
    end;
    Menu := GetSystemMenu(FWindow, False);
    if Menu <> 0 then
      for A := tbaMinimize to tbaClose do
        if A in Actions then
        begin
          if (A = tbaMaximize) and FMaximized then
            State := GetMenuState(Menu, SC_RESTORE, MF_BYCOMMAND)
          else State := GetMenuState(Menu, Commands[A], MF_BYCOMMAND);
          if ((State = UINT(-1)) and (A = tbaClose)) or
            ((State <> UINT(-1)) and ((State and (MF_DISABLED or MF_GRAYED)) <> 0)) then
            Include(FDisabled, A);
        end;
  end;
  FLayout := TDACTitleLayout.Prepare(Bounds, Dpi, Actions, FIcon <> 0,
    (ExStyle and WS_EX_RTLREADING) <> 0);
  Result := not Bounds.IsEmpty;
end;

procedure TDACWindowFrame.GetRects(out ATitle: TRect; out AButtons: TDACButtonRects);
var
  A: TDACBarAction;
begin
  ATitle := Default(TRect);
  AButtons := Default(TDACButtonRects);
  if not Prepare then Exit;
  ATitle := ScreenRect(FLayout.TextRect);
  for A := tbaMinimize to tbaClose do AButtons[A] := ScreenRect(FLayout.Buttons[A]);
end;

procedure TDACWindowFrame.PaintText(DC: HDC);
var
  Text: string;
  Flags: Cardinal;
  R: TRect;
  Save: Integer;
begin
  R := FLayout.IconRect;
  if (FIcon <> 0) and not R.IsEmpty then
    DrawIconEx(DC, R.Left, R.Top, FIcon, R.Width, R.Height, 0, 0, DI_NORMAL);
  R := FLayout.TextRect;
  if R.IsEmpty then Exit;
  SetLength(Text, GetWindowTextLength(FWindow) + 1);
  SetLength(Text, GetWindowText(FWindow, PChar(Text), Length(Text)));
  if Text = '' then Exit;
  Save := SaveDC(DC);
  if Save = 0 then RaiseLastOSError;
  try
    SelectObject(DC, FFont);
    SetBkMode(DC, TRANSPARENT);
    SetTextColor(DC, TDACComponentColors.ToVclColor(FPalette.Title));
    Flags := DT_NOPREFIX or DT_SINGLELINE or DT_VCENTER or DT_END_ELLIPSIS;
    if FLayout.RTL then Flags := Flags or DT_RIGHT or DT_RTLREADING;
    DrawText(DC, PChar(Text), Length(Text), R, Flags);
  finally
    RestoreDC(DC, Save);
  end;
end;

procedure TDACWindowFrame.Paint;
var
  DC, Memory: HDC;
  W, H, T: Integer;
  procedure Edge(X, Y, Width, Height, Sample: Integer);
  begin
    if (Width > 0) and (Height > 0) then
      StretchBlt(DC, X, Y, Width, Height, Memory, 0, Sample, 1, 1, SRCCOPY);
  end;
begin
  if FPainting or not IsWindowVisible(FWindow) then Exit;
  FPainting := True;
  try
    if not Prepare then Exit;
    W := FWindowRect.Width;
    H := FWindowRect.Height;
    T := FClient.Top;
    FBuffer.EnsureSize(W, T+1);
    TDACTitleBarPainter.Draw(FBuffer.Surface.Canvas, FRenderer, FLayout,
      FPalette, FDisabled, FHot, FPressed, FMaximized);
    FRenderer.FillRoundRect(FBuffer.Surface.Canvas, RectF(0,T,W,T+1), FPalette.Surround, 0);
    Memory := FBuffer.BeginNativeText;
    PaintText(Memory);
    DC := GetWindowDC(FWindow);
    if DC = 0 then Exit;
    try
      // Never cover the form's client area. The frame consumes the existing
      // non-client geometry, including its maximized off-screen insets.
      BitBlt(DC, 0, 0, W, T, Memory, 0, 0, SRCCOPY);
      Edge(0, T, FClient.Left, H-T, T);
      Edge(FClient.Right, T, W-FClient.Right, H-T, T);
      Edge(FClient.Left, FClient.Bottom, FClient.Width, H-FClient.Bottom, T);
      if FClient.Left > 0 then Edge(0, T, 1, H-T, T-1);
      if W > FClient.Right then Edge(W-1, T, 1, H-T, T-1);
      if H > FClient.Bottom then Edge(0, H-1, W, 1, T-1);
      GdiFlush;
    finally
      ReleaseDC(FWindow, DC);
    end;
  finally
    FPainting := False;
  end;
end;

procedure TDACWindowFrame.TitleBarInfo(L: LPARAM);
const
  Slots: array[TDACBarAction] of Byte = (0, 2, 3, 4, 5);
var
  Info: PTitleBarInfoEx;
  A: TDACBarAction;
  I: Integer;
begin
  Info := Pointer(L);
  if (Info = nil) or (Info.cbSize <> SizeOf(TTitleBarInfoEx)) then Exit;
  Info.rcTitleBar := ScreenRect(FLayout.Bounds);
  for A := tbaMinimize to tbaClose do
  begin
    I := Slots[A];
    Info.rgrect[I] := ScreenRect(FLayout.Buttons[A]);
    if FLayout.Buttons[A].IsEmpty then Info.rgstate[I] := $8000 // invisible
    else if A in FDisabled then Info.rgstate[I] := 1 // unavailable
    else if A = FPressed then Info.rgstate[I] := 8 // pressed
    else Info.rgstate[I] := 0;
  end;
end;

procedure TDACWindowFrame.UpdateHot(AAction: TDACBarAction);
begin
  if AAction in FDisabled then AAction := tbaNone;
  if AAction = FHot then Exit;
  FHot := AAction;
  Paint;
end;

procedure TDACWindowFrame.Cancel;
var
  Captured: Boolean;
begin
  Captured := (FPressed <> tbaNone) and (GetCapture = FWindow);
  FPressed := tbaNone;
  FHot := tbaNone;
  if Captured then ReleaseCapture;
end;

function TDACWindowFrame.Handle(Msg: UINT; W: WPARAM; L: LPARAM;
  out Value: LRESULT): Boolean;
var
  P: TPoint;
  A, WasPressed: TDACBarAction;
  Track: Winapi.Windows.TTrackMouseEvent;
  Command: UINT;
  Border: Integer;
  Origin: TPoint;
begin
  Value := 0;
  Result := True;
  case Msg of
    WM_NCPAINT: Paint;
    WM_NCACTIVATE:
      begin
        Value := DefSubclassProc(FWindow, Msg, W, -1);
        Paint;
      end;
    WM_GETTITLEBARINFOEX:
      begin
        Value := DefSubclassProc(FWindow, Msg, W, L);
        if Prepare then TitleBarInfo(L);
      end;
    WM_NCHITTEST:
      begin
        // Let the system handle the client and lower resize borders without
        // querying the title, icon, menu or font on every mouse movement.
        Origin := Point(0, 0);
        if ClientToScreen(FWindow, Origin) and
          (SmallPointToPoint(TSmallPoint(Longint(L))).Y >= Origin.Y) then Exit(False);
        if not Prepare then Exit(False);
        P := LocalPoint(L, False);
        if not FLayout.Bounds.Contains(P) then Exit(False);
        Border := Max(2, MulDiv(4, FDpi, 96));
        if not FMaximized and ((GetWindowLongPtr(FWindow, GWL_STYLE) and WS_THICKFRAME) <> 0)
          and ((P.Y < Border) or (P.X < Border) or (P.X >= FWindowRect.Width - Border)) then
          Exit(False);
        A := FLayout.ActionAt(P);
        if A in FDisabled then Value := HTBORDER
        else if A <> tbaNone then Value := HitCodes[A]
        else if FLayout.IconRect.Contains(P) then Value := HTSYSMENU
        else Value := HTCAPTION;
      end;
    WM_NCMOUSEMOVE:
      begin
        if not Prepare then Exit(False);
        A := FLayout.ActionAt(LocalPoint(L, False));
        if (A <> tbaNone) and (HitCodes[A] <> Integer(W)) then A := tbaNone;
        if (A <> tbaNone) and (FHot = tbaNone) then
        begin
          Track := Default(Winapi.Windows.TTrackMouseEvent);
          Track.cbSize := SizeOf(Track);
          Track.dwFlags := TME_LEAVE or TME_NONCLIENT;
          Track.hwndTrack := FWindow;
          Winapi.Windows.TrackMouseEvent(Track);
        end;
        UpdateHot(A);
        Exit(False);
      end;
    WM_NCMOUSELEAVE:
      begin
        UpdateHot(tbaNone);
        Exit(False);
      end;
    WM_NCLBUTTONDOWN, WM_NCLBUTTONDBLCLK:
      begin
        if not Prepare then Exit(False);
        A := FLayout.ActionAt(LocalPoint(L, False));
        if (A = tbaNone) or (HitCodes[A] <> Integer(W)) then Exit(False);
        if A in FDisabled then Exit;
        SetCapture(FWindow);
        if GetCapture <> FWindow then Exit;
        FPressed := A;
        FHot := A;
        Paint;
      end;
    WM_MOUSEMOVE:
      begin
        if FPressed = tbaNone then Exit(False);
        UpdateHot(FLayout.ActionAt(LocalPoint(L, True)));
      end;
    WM_LBUTTONUP, WM_NCLBUTTONUP:
      begin
        if FPressed = tbaNone then Exit(False);
        WasPressed := FPressed;
        A := FLayout.ActionAt(LocalPoint(L, Msg = WM_LBUTTONUP));
        Cancel;
        Paint;
        if (A <> WasPressed) or (A in FDisabled) then Exit;
        Command := Commands[A];
        if (A = tbaMaximize) and IsZoomed(FWindow) then Command := SC_RESTORE;
        // Run VCL close queries, main-form minimize and modal semantics.
        SendMessage(FWindow, WM_SYSCOMMAND, Command, GetMessagePos);
      end;
    WM_CANCELMODE, WM_CAPTURECHANGED, WM_KEYDOWN:
      begin
        if (FPressed = tbaNone) or ((Msg = WM_KEYDOWN) and (W <> VK_ESCAPE)) then Exit(False);
        Cancel;
        Paint;
        Result := Msg = WM_KEYDOWN;
      end;
  else
    Result := False;
  end;
end;

end.
