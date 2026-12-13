unit DAC.Components.WindowSession;

interface

uses
  System.SysUtils, Winapi.Windows, DAC.Components.TitleBarLayout;

type
  // Times are performance counter ticks on this UI thread. A zero means
  // that the event was not seen by this session.
  TDACWindowTiming = record
    Attached, Applied, Shown, FirstNcPaint: Int64;
    VisibleAtAttach: Boolean;
    Updates: Cardinal;
  end;

  TDACWindowBranding = record
    LogoSvg: string;
    LogoWidth: Integer; // Width in logical units for a height of 16
    ToggleTheme: TProc; // Optional action on the main form only
  end;

  TDACWindowInfo = record
    Mode: TDACWindowMode;
    Generation: Cardinal;
    Timing: TDACWindowTiming;
    CaptionRect, LogoRect: TRect;
    Buttons: TDACButtonRects;
  end;
  TDACWindowRelease = procedure(W: HWND) of object;

  IDACWindowSession = interface
    function Attach: Boolean;
    procedure Detach;
    procedure Refresh(AMode: TDACWindowMode);
    function Info: TDACWindowInfo;
  end;

function CreateWindowSession(W: HWND; AGeneration: Cardinal;
  ARelease: TDACWindowRelease): IDACWindowSession; overload;
function CreateWindowSession(W: HWND; AGeneration: Cardinal;
  ARelease: TDACWindowRelease; const ABranding: TDACWindowBranding): IDACWindowSession; overload;

implementation

uses
  System.Classes, System.Types, Winapi.Messages, Winapi.CommCtrl,
  Vcl.Forms, Vcl.Controls, Vcl.Themes,
  DAC.Components.DesignSystem.Theme, DAC.Components.DesignSystem.WindowTheme,
  DAC.Components.WindowFrame, DAC.Components.WindowDwm;

type
  TFormAccess = class(TCustomForm);
  TDACWindowSession = class(TInterfacedObject, IDACWindowSession)
  private
    FWindow: HWND;
    FBranding: TDACWindowBranding;
    FGeneration: Cardinal;
    FTiming: TDACWindowTiming;
    FRelease: TDACWindowRelease;
    FMode, FRequested: TDACWindowMode;
    FAttached, FBusy, FActive, FFailed: Boolean;
    FDwm: TDACWindowDwm;
    FFrame: TDACWindowFrame;
    function ProcessMessage(Msg: UINT; W: WPARAM; L: LPARAM): LRESULT;
    function Allowed: TDACWindowMode;
    procedure Apply(Repaint: Boolean = True);
    procedure DisableCustom;
    procedure DetachCore(Destroying: Boolean);
  public
    destructor Destroy; override;
    function Attach: Boolean;
    procedure Detach;
    procedure Refresh(AMode: TDACWindowMode);
    function Info: TDACWindowInfo;
  end;

// A click can synchronously destroy its form or uninstall the manager.
// Keep the session alive until the outermost callback returns.
function FrameProc(Wnd: HWND; Msg: UINT; W: WPARAM; L: LPARAM;
  Id: UINT_PTR; Data: DWORD_PTR): LRESULT; stdcall;
var
  Session: TDACWindowSession;
begin
  Session := TDACWindowSession(Pointer(Data));
  Session._AddRef;
  try
    try
      Result := Session.ProcessMessage(Msg, W, L);
    except
      on E: Exception do
      begin
        OutputDebugString(PChar(Format('DAC HWND %p msg %x: %s', [Pointer(Wnd), Msg, E.Message])));
        try
          Session.DisableCustom;
        except
          OutputDebugString('DAC window: could not restore native frame');
        end;
        if (Msg = WM_NCHITTEST) or (Msg = WM_NCPAINT) then
          Result := DefSubclassProc(Wnd, Msg, W, L)
        else Result := 0;
      end;
    end;
  finally
    Session._Release;
  end;
end;

function CreateWindowSession(W: HWND; AGeneration: Cardinal;
  ARelease: TDACWindowRelease): IDACWindowSession;
begin
  Result := CreateWindowSession(W, AGeneration, ARelease, Default(TDACWindowBranding));
end;

function CreateWindowSession(W: HWND; AGeneration: Cardinal;
  ARelease: TDACWindowRelease; const ABranding: TDACWindowBranding): IDACWindowSession;
var
  S: TDACWindowSession;
begin
  S := TDACWindowSession.Create;
  Result := S;
  S.FWindow := W;
  S.FBranding := ABranding;
  S.FGeneration := AGeneration;
  S.FRelease := ARelease;
  S.FDwm.Attach(W);
  S.FActive := GetActiveWindow = W;
end;

destructor TDACWindowSession.Destroy;
begin
  FFrame.Free;
  inherited;
end;

function TDACWindowSession.Attach: Boolean;
begin
  QueryPerformanceCounter(FTiming.Attached);
  FTiming.VisibleAtAttach := IsWindowVisible(FWindow);
  FAttached := SetWindowSubclass(FWindow, @FrameProc, UINT_PTR(Self), DWORD_PTR(Self));
  Result := FAttached;
end;

procedure TDACWindowSession.DetachCore(Destroying: Boolean);
var
  Changed: Boolean;
begin
  if not FAttached then Exit;
  FAttached := False;
  RemoveWindowSubclass(FWindow, @FrameProc, UINT_PTR(Self));
  Changed := FMode in [dwmNative, dwmSkia];
  FMode := dwmSystem;
  if not Destroying then
  begin
    if Assigned(FFrame) then FFrame.Cancel;
    FDwm.Restore;
    if Assigned(FFrame) then FFrame.SetExpanded(False);
    if Changed then RedrawWindow(FWindow, nil, 0, RDW_INVALIDATE or RDW_FRAME);
  end;
end;

procedure TDACWindowSession.Detach;
begin
  FRelease := nil;
  DetachCore(False);
end;

function TDACWindowSession.Allowed: TDACWindowMode;
var
  Control: TWinControl;
  Form: TCustomForm;
  Style, ExStyle: NativeInt;
begin
  Result := dwmSystem;
  if FRequested in [dwmSystem, dwmObserve] then Exit(FRequested);
  Control := FindControl(FWindow);
  if not (Control is TCustomForm) or (csDestroying in Control.ComponentState) then Exit;
  Form := TCustomForm(Control);
  Style := GetWindowLongPtr(FWindow, GWL_STYLE);
  ExStyle := GetWindowLongPtr(FWindow, GWL_EXSTYLE);
  if ((Style and WS_CHILD) <> 0) or ((Style and WS_CAPTION) <> WS_CAPTION) or
    (Form.BorderStyle = bsNone) or (Form.Parent <> nil) or DACWindowHighContrast or
    (TStyleManager.IsCustomStyleActive and (seBorder in Form.StyleElements)) then Exit;
  Result := dwmNative;
  // Keep the system menu bar, tool windows, MDI and third-party glass intact.
  if (FRequested = dwmSkia) and not FFailed and
    (GetMenu(FWindow) = 0) and not TFormAccess(Form).GlassFrame.Enabled and
    (TFormAccess(Form).FormStyle <> fsMDIForm) and
    ((Style and (WS_HSCROLL or WS_VSCROLL)) = 0) and
    ((ExStyle and (WS_EX_TOOLWINDOW or WS_EX_CONTEXTHELP or
      WS_EX_LAYERED or WS_EX_LAYOUTRTL)) = 0) then Result := dwmSkia;
end;

procedure TDACWindowSession.Apply(Repaint: Boolean);
var
  Target, Previous: TDACWindowMode;
  Colors: TDACWindowPalette;
  Control: TWinControl;
begin
  if FBusy or not FAttached then Exit;
  FBusy := True;
  try
    Previous := FMode;
    Target := Allowed;
    if Target <> Previous then
    begin
      FMode := dwmSystem;
      if Assigned(FFrame) then FFrame.Cancel;
      FDwm.Restore;
    end;
    if Target in [dwmSkia, dwmNative] then
    begin
      Colors := TDACWindowPalette.Resolve(TDACThemeManager.ApplicationMode, FActive);
      if Target = dwmSkia then
      begin
        if FFrame = nil then FFrame := TDACWindowFrame.Create(FWindow);
        if (Application.MainForm <> nil) and (FindControl(FWindow) = Application.MainForm) then
          FFrame.ThemeCommand := FBranding.ToggleTheme
        else FFrame.ThemeCommand := nil;
        FFrame.SetLogo(FBranding.LogoSvg, FBranding.LogoWidth);
        FFrame.SetPalette(Colors);
        if not FDwm.UseCustomFrame then Target := dwmNative;
      end;
      if (Target = dwmNative) and not FDwm.ApplyColors(Colors) then Target := dwmSystem;
    end;
    FMode := Target;
    if FAttached and (FFrame <> nil) and ((Previous = dwmSkia) <> (Target = dwmSkia)) then
    begin
      Control := FindControl(FWindow);
      FFrame.SetExpanded(Target = dwmSkia, (Target = dwmSkia) and Assigned(Control) and
        (csRecreating in Control.ControlState));
    end;
    if FTiming.Applied = 0 then QueryPerformanceCounter(FTiming.Applied);
  finally
    FBusy := False;
  end;
  if FMode = dwmSkia then
  begin
    if Repaint then FFrame.Paint;
  end
  else if (Previous = dwmSkia) and FAttached then
    RedrawWindow(FWindow, nil, 0, RDW_INVALIDATE or RDW_FRAME);
end;

procedure TDACWindowSession.DisableCustom;
begin
  if not FAttached then Exit;
  FFailed := True;
  FMode := dwmSystem;
  if FFrame <> nil then FFrame.Cancel;
  FDwm.Restore;
  if FFrame <> nil then FFrame.SetExpanded(False);
  RedrawWindow(FWindow, nil, 0, RDW_INVALIDATE or RDW_FRAME);
end;

procedure TDACWindowSession.Refresh(AMode: TDACWindowMode);
begin
  Inc(FTiming.Updates);
  FRequested := AMode;
  FActive := GetActiveWindow = FWindow;
  try
    Apply;
  except
    on E: Exception do
    begin
      OutputDebugString(PChar('DAC window setup: ' + E.Message));
      DisableCustom;
    end;
  end;
end;

function TDACWindowSession.Info: TDACWindowInfo;
begin
  Result := Default(TDACWindowInfo);
  Result.Mode := FMode;
  Result.Generation := FGeneration;
  Result.Timing := FTiming;
  if FMode = dwmSkia then
  begin
    FFrame.GetRects(Result.CaptionRect, Result.Buttons);
    Result.LogoRect := FFrame.LogoRect;
  end;
end;

function TDACWindowSession.ProcessMessage(Msg: UINT; W: WPARAM; L: LPARAM): LRESULT;
var
  Outer: TRect;
begin
  if Msg = WM_NCDESTROY then
  begin
    DetachCore(True);
    if Assigned(FRelease) then FRelease(FWindow);
    Exit(DefSubclassProc(FWindow, Msg, W, L));
  end;
  if (Msg = WM_NCCALCSIZE) and (L <> 0) and FAttached and (FFrame <> nil) then
  begin
    // Both message variants start with the proposed window rectangle.
    // Compute from the native reply every time, including SWP_FRAMECHANGED.
    Outer := PRect(L)^;
    Result := DefSubclassProc(FWindow, Msg, W, L);
    if FAttached then FFrame.AdjustClient(Outer, PRect(L)^);
    Exit;
  end;
  if FBusy or not FAttached then Exit(DefSubclassProc(FWindow, Msg, W, L));
  if (Msg = WM_SHOWWINDOW) and (W <> 0) and (FTiming.Shown = 0) then
    QueryPerformanceCounter(FTiming.Shown);
  if (Msg = WM_NCPAINT) and (FTiming.FirstNcPaint = 0) then
    QueryPerformanceCounter(FTiming.FirstNcPaint);
  if Msg = WM_NCACTIVATE then
  begin
    FActive := W <> 0;
    if not FActive and (FMode = dwmSkia) then FFrame.Cancel;
    if FMode in [dwmNative, dwmSkia] then Apply(False);
  end;
  if (FMode = dwmSkia) and FFrame.Handle(Msg, W, L, Result) then Exit;
  Result := DefSubclassProc(FWindow, Msg, W, L);
  if not FAttached then Exit;
  case Msg of
    WM_THEMECHANGED, WM_SYSCOLORCHANGE, WM_SETTINGCHANGE,
    WM_DWMCOMPOSITIONCHANGED, WM_STYLECHANGED: Apply;
    WM_SETTEXT, WM_SETICON, WM_SIZE, WM_SHOWWINDOW, WM_DPICHANGED,
    WM_INITMENUPOPUP, WM_EXITSIZEMOVE:
      if FMode = dwmSkia then FFrame.Paint;
  end;
end;

end.
