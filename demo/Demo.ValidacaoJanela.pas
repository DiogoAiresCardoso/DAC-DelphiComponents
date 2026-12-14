unit Demo.ValidacaoJanela;

interface

uses
  System.Classes, Demo.Principal;

procedure ValidateWindows(AForm: TForm1; ALog: TStrings; const ADirectory: string);

implementation

uses
  System.SysUtils, System.Types, System.IOUtils, System.Math,
  Winapi.Windows, Winapi.Messages, Winapi.DwmApi, Winapi.OleAcc,
  Vcl.Forms, Vcl.Controls, Vcl.ExtCtrls, Vcl.Graphics, Vcl.Imaging.pngimage,
  Demo.Confirmacao, DAC.Components.DesignSystem.Theme,
  DAC.Components.DesignSystem.WindowTheme, DAC.Components.WindowDwm,
  DAC.Components.DesignSystem.ColorTokens,
  DAC.Components.TitleBarLayout, DAC.Components.WindowManager;

type
  TWindowCheck = class
    Directory, Suffix, Error: string;
    Log: TStrings;
    TriedClose: Boolean;
    PreviousProc: TWndMethod;
    Forwarded: Integer;
    procedure ObserveMouse(var Message: TMessage);
    procedure CheckHoverRouting(Form: TForm; const Info: TDACWindowInfo);
    procedure OnDialog(Sender: TObject);
    procedure Veto(Sender: TObject; var CanClose: Boolean);
  end;

procedure Check(ACondition: Boolean; const AName: string);
begin
  if not ACondition then
    raise Exception.Create('Janela: ' + AName);
end;

procedure LogSession(ALog: TStrings; Form: TForm; const Info: TDACWindowInfo);
begin
  with Info.Timing do
  begin
    ALog.Add(Format('frame class=%s mode=%d gen=%d visible=%d attach=%d apply=%d show=%d ncpaint=%d updates=%d',
      [Form.ClassName, Ord(Info.Mode), Info.Generation, Ord(VisibleAtAttach),
       Attached, Applied, Shown, FirstNcPaint, Updates]));
    Check(not VisibleAtAttach and (Attached > 0) and (Applied >= Attached),
      'associacao tardia de ' + Form.ClassName);
    if Shown <> 0 then Check(Applied <= Shown, 'exibicao anterior ao tema');
    if FirstNcPaint <> 0 then Check(Applied <= FirstNcPaint, 'pintura anterior ao tema');
  end;
end;

function PackPoint(P: TPoint): LPARAM;
begin
  Result := MakeLParam(Word(P.X and $FFFF), Word(P.Y and $FFFF));
end;

function Hit(W: HWND; R: TRect): LRESULT;
begin
  Result := SendMessage(W, WM_NCHITTEST, 0, PackPoint(R.CenterPoint));
end;

procedure ClickCaption(W: HWND; R: TRect; Code: Integer; Cancel: Boolean = False);
var
  P: TPoint;
begin
  Check(not R.IsEmpty and (Hit(W, R) = Code), 'hit test ' + IntToStr(Code));
  P := R.CenterPoint;
  SendMessage(W, WM_NCMOUSEMOVE, Code, PackPoint(P));
  SendMessage(W, WM_NCLBUTTONDOWN, Code, PackPoint(P));
  Check(GetCapture = W, 'captura do botao');
  if Cancel then SendMessage(W, WM_CANCELMODE, 0, 0)
  else
  begin
    Winapi.Windows.ScreenToClient(W, P);
    SendMessage(W, WM_LBUTTONUP, 0, PackPoint(P));
  end;
  Check(GetCapture <> W, 'captura retida');
end;

procedure CheckReleaseOutside(W: HWND; const Info: TDACWindowInfo; Probe: TWindowCheck);
var
  P: TPoint;
begin
  Probe.TriedClose := False;
  P := Info.Buttons[tbaClose].CenterPoint;
  SendMessage(W, WM_NCLBUTTONDOWN, HTCLOSE, PackPoint(P));
  Check(GetCapture = W, 'captura de fechar');
  P := Info.CaptionRect.CenterPoint;
  Winapi.Windows.ScreenToClient(W, P);
  SendMessage(W, WM_MOUSEMOVE, MK_LBUTTON, PackPoint(P));
  SendMessage(W, WM_LBUTTONUP, 0, PackPoint(P));
  Check((GetCapture <> W) and not Probe.TriedClose, 'soltar fora de fechar');
end;

var
  DwmWrites: Integer;
  DwmRestored: Boolean;

function RefuseTitleText(W: HWND; Attribute: DWORD; Value: Pointer;
  Size: DWORD): HRESULT; stdcall;
begin
  // Simulate caption success followed by a refused text color. The last
  // write must undo the caption change. No real window attributes are set.
  Inc(DwmWrites);
  if (DwmWrites = 3) and (Attribute = 35) then DwmRestored := True;
  if Attribute = 36 then Result := E_INVALIDARG else Result := S_OK;
end;

procedure CheckRollback(W: HWND);
var
  Dwm: TDACWindowDwm;
begin
  Dwm := Default(TDACWindowDwm);
  DwmWrites := 0;
  DwmRestored := False;
  Dwm.Attach(W, RefuseTitleText);
  Check(not Dwm.ApplyColors(TDACWindowPalette.Resolve(dtmLight, True)), 'falha DWM');
  Dwm.Restore;
  Check(DwmRestored and (DwmWrites = 3), 'reversao parcial do DWM');
end;

procedure CheckAccessible(AForm: TForm; Probe: TWindowCheck; Log: TStrings);
var
  Bar: IAccessible;
  Name, Action: WideString;
  ID: Integer;
  State: OleVariant;
begin
  Check(AccessibleObjectFromWindow(AForm.Handle, OBJID_TITLEBAR,
    IID_IAccessible, Bar) = S_OK, 'acesso MSAA ao titulo');
  for ID in [2, 3, 5] do
  begin
    Check((Bar.Get_accName(ID, Name) = S_OK) and (Name <> ''), 'nome MSAA ' + IntToStr(ID));
    Check((Bar.Get_accDefaultAction(ID, Action) = S_OK) and (Action <> ''),
      'acao MSAA ' + IntToStr(ID));
    Check((Bar.Get_accState(ID, State) = S_OK) and ((Integer(State) and 1) = 0),
      'estado MSAA ' + IntToStr(ID));
    Log.Add(Format('frame MSAA %d %s (%s)', [ID, string(Name), string(Action)]));
  end;
  Probe.TriedClose := False;
  Check(Bar.accDoDefaultAction(5) = S_OK, 'acao de fechar MSAA');
  Application.ProcessMessages;
  Check(Probe.TriedClose and AForm.Visible, 'veto ao fechar por MSAA');
end;

function TitleHeight(W: HWND): Integer;
var
  R: TRect;
  P: TPoint;
begin
  Check(GetWindowRect(W, R), 'limites para altura da barra');
  P := Point(0, 0);
  Check(Winapi.Windows.ClientToScreen(W, P), 'origem para altura da barra');
  Result := P.Y - R.Top;
  if IsZoomed(W) then Dec(Result, P.X - R.Left);
end;

procedure CheckLayout;
const
  DPIs: array[0..3] of Integer = (96, 120, 144, 192);
var
  D: Integer;
  L: TDACTitleLayout;
  RTL: Boolean;
begin
  Check((TDACTitleLayout.ExpandedHeight(31) = 43) and
    (TDACTitleLayout.ExpandedHeight(26) = 36) and
    (TDACTitleLayout.ExpandedHeight(0) = 0), 'altura de 140 por cento');
  for D in DPIs do
    for RTL in [False, True] do
    begin
      L := TDACTitleLayout.Prepare(Rect(0, 0, 620, MulDiv(33, D, 96)),
        D, [tbaMinimize, tbaMaximize, tbaClose], True, RTL);
      Check(not L.TextRect.IsEmpty, 'largura do titulo');
      Check(L.ActionAt(L.Buttons[tbaClose].CenterPoint) = tbaClose, 'fechar');
      Check(L.ActionAt(L.Buttons[tbaMaximize].CenterPoint) = tbaMaximize, 'maximizar');
      Check(L.ActionAt(L.Buttons[tbaMinimize].CenterPoint) = tbaMinimize, 'minimizar');
      Check(L.ActionAt(L.TextRect.CenterPoint) = tbaNone, 'arraste');
      L := TDACTitleLayout.Prepare(Rect(0, 0, MulDiv(640,D,96), MulDiv(36,D,96)),
        D, [tbaMinimize, tbaMaximize, tbaClose, tbaTheme], True, RTL, 48);
      Check(L.IconRect.IsEmpty and not L.LogoRect.IsEmpty, 'logo substitui icone');
      Check(not L.TextRect.IntersectsWith(L.LogoRect) and
        not L.TextRect.IntersectsWith(L.Buttons[tbaTheme]), 'limites de marca e tema');
      Check(L.ActionAt(L.Buttons[tbaTheme].CenterPoint) = tbaTheme, 'alternar tema');
      L := TDACTitleLayout.Prepare(Rect(0, 0, 80, 28), D, [tbaTheme, tbaClose], True, RTL, 48);
      Check(L.Buttons[tbaTheme].IsEmpty and L.LogoRect.IsEmpty and
        L.IconRect.IsEmpty and not L.Buttons[tbaClose].IsEmpty, 'prioridade dos comandos');
      L := TDACTitleLayout.Prepare(Rect(0, 0, 80, 28), D, [tbaClose], False, RTL);
      Check(L.Buttons[tbaMaximize].IsEmpty and not L.Buttons[tbaClose].IsEmpty,
        'dialogo estreito');
    end;
end;

// Read the actual composed window. A client-only GetDC cannot see the title.
procedure Capture(W: HWND; const ADirectory, AName: string; ATitle: Boolean; Region: PRect = nil);
var
  R: TRect;
  P: TPoint;
  DC: HDC;
  B: TBitmap;
  PNG: TPngImage;
begin
  if not FindCmdLineSwitch('capturar') then Exit;
  DwmFlush;
  Check(GetWindowRect(W, R), 'limites da captura');
  P := Point(0, 0);
  Winapi.Windows.ClientToScreen(W, P);
  if ATitle then R.Bottom := P.Y;
  if Region <> nil then R := Region^;
  Check(not R.IsEmpty and (WindowFromPoint(Point(R.CenterPoint.X, Min(R.Bottom - 1, P.Y - 10))) = W),
    'barra encoberta na captura ' + AName);
  B := TBitmap.Create;
  try
    B.PixelFormat := pf24bit;
    B.SetSize(R.Width, R.Height);
    DC := GetDC(0);
    try
      Check((DC <> 0) and BitBlt(B.Canvas.Handle, 0, 0, R.Width, R.Height,
        DC, R.Left, R.Top, SRCCOPY), 'captura ' + AName);
    finally
      if DC <> 0 then ReleaseDC(0, DC);
    end;
    PNG := TPngImage.Create;
    try
      PNG.Assign(B);
      PNG.SaveToFile(TPath.Combine(ADirectory, AName + '.png'));
    finally
      PNG.Free;
    end;
  finally
    B.Free;
  end;
end;

// Capture the actual non-client surface at a smaller width for close review.
// The temporary width applies only while saving the caption, never to a DFM.
procedure CaptureCompactTitle(Form: TForm1; const Directory, Suffix: string);
var
  Original: TRect;
  MinWidth: Integer;
  Info: TDACWindowInfo;
begin
  if not FindCmdLineSwitch('capturar') then Exit;
  Original := Form.BoundsRect;
  MinWidth := Form.Constraints.MinWidth;
  try
    Form.Constraints.MinWidth := 0;
    Form.Width := Min(Form.Width, MulDiv(540, DACWindowDpi(Form.Handle), 96));
    Application.ProcessMessages;
    Check(TDACWindowManager.TryGetInfo(Form, Info) and
      not Info.LogoRect.IsEmpty and not Info.Buttons[tbaTheme].IsEmpty and
      not Info.CaptionRect.IntersectsWith(Info.Buttons[tbaTheme]), 'barra compacta');
    Capture(Form.Handle, Directory, 'titulo-' + Suffix, True);
  finally
    Form.Constraints.MinWidth := MinWidth;
    Form.BoundsRect := Original;
    Application.ProcessMessages;
  end;
  Check(Form.BoundsRect = Original, 'restauracao da largura da galeria');
end;

procedure WaitWithMessages(Milliseconds: Cardinal);
var
  Finish, Now: UInt64;
  NoHandles: THandle;
begin
  NoHandles := 0;
  Finish := GetTickCount64 + Milliseconds;
  repeat
    Application.ProcessMessages;
    Now := GetTickCount64;
    if Now >= Finish then Break;
    MsgWaitForMultipleObjects(0, NoHandles, False, DWORD(Finish - Now), QS_ALLINPUT);
  until False;
end;

procedure CaptureButtons(W: HWND; const ADirectory, AName: string;
  const Info: TDACWindowInfo; AButton: TDACBarAction; Code: Integer);
var
  R: TRect;
begin
  R := Info.Buttons[tbaClose];
  R.Left := Info.Buttons[tbaMinimize].Left - 8;
  SendMessage(W, WM_NCMOUSEMOVE, Code, PackPoint(Info.Buttons[AButton].CenterPoint));
  try
    Capture(W, ADirectory, AName, True, @R);
  finally
    SendMessage(W, WM_NCMOUSELEAVE, 0, 0);
  end;
end;

procedure TWindowCheck.ObserveMouse(var Message: TMessage);
begin
  case Message.Msg of
    WM_NCMOUSEMOVE, WM_NCMOUSEHOVER, WM_NCMOUSELEAVE: Inc(Forwarded);
  end;
  PreviousProc(Message);
end;

procedure TWindowCheck.CheckHoverRouting(Form: TForm; const Info: TDACWindowInfo);
var
  W: HWND;
  Button: TDACBarAction;
  P: LPARAM;
  Code: LRESULT;
begin
  W := Form.Handle;
  PreviousProc := Form.WindowProc;
  Form.WindowProc := ObserveMouse;
  try
    Forwarded := 0;
    // The caption outside the buttons must still use the native procedure.
    SendMessage(W, WM_NCMOUSEMOVE, HTCAPTION, PackPoint(Info.CaptionRect.CenterPoint));
    Check(Forwarded = 1, 'movimento na area de arraste');
    Forwarded := 0;
    for Button in [tbaMinimize,tbaMaximize,tbaClose] do
    begin
      if Info.Buttons[Button].IsEmpty then Continue;
      P := PackPoint(Info.Buttons[Button].CenterPoint);
      Code := Hit(W,Info.Buttons[Button]);
      SendMessage(W, WM_NCMOUSEMOVE, Code, P);
      SendMessage(W, WM_NCMOUSEMOVE, Code, P);
      SendMessage(W, WM_NCMOUSEHOVER, Code, P);
    end;
    SendMessage(W, WM_NCMOUSELEAVE, 0, 0);
    Check(Forwarded = 0, Format('hover dos botoes repassado a VCL %d vezes',[Forwarded]));
    Log.Add('PASS hover dos botoes exclusivo da DAC em ' + Form.ClassName);
  finally
    Form.WindowProc := PreviousProc;
    PreviousProc := nil;
  end;
end;

// Optional desktop check. A single synthetic move misses native hover timers.
procedure CheckPointerHover(W: HWND; const Info: TDACWindowInfo;
  const Directory, Suffix: string; Log: TStrings);
const
  Names: array[tbaMinimize..tbaClose] of string =
    ('minimizar', 'maximizar', 'ajuda', 'fechar');
var
  A: TDACBarAction;
  Palette: TDACWindowPalette;
  Saved, Target, Actual: TPoint;
  Strip: TRect;
  Delay: Cardinal;
  Failures: Integer;
  Name: string;

  procedure MoveTo(const P: TPoint; WaitMs: Cardinal);
  begin
    Check(WindowFromPoint(P) = W, 'alvo encoberto ' + Name);
    Target := P;
    Check(SetCursorPos(P.X, P.Y), 'posicionar cursor ' + Name);
    WaitWithMessages(WaitMs);
    Check(GetCursorPos(Actual) and (Actual = Target), 'cursor deslocado ' + Name);
    DwmFlush;
  end;

  procedure CheckFace(Button, Hot: TDACBarAction);
  var
    DC: HDC;
    Expected: COLORREF;
    Center: TPoint;
    Offset: Integer;
  begin
    Expected := TDACComponentColors.ToVclColor(Palette.Background);
    if Button = Hot then
      if Hot = tbaClose then Expected := TDACComponentColors.ToVclColor(Palette.Danger)
      else Expected := TDACComponentColors.ToVclColor(Palette.Hover);
    Center := Info.Buttons[Button].CenterPoint;
    // The flat face on either side of the glyph includes the area where
    // the native mini-buttons used to overwrite the DAC background.
    Offset := Info.Buttons[Button].Width div 4;
    DC := GetDC(0);
    try
      if (GetPixel(DC,Center.X-Offset,Center.Y) <> Expected) or
         (GetPixel(DC,Center.X+Offset,Center.Y) <> Expected) then
      begin
        Inc(Failures);
        Log.Add('hover divergente ' + Name + ' em ' + Names[Button]);
      end;
    finally
      ReleaseDC(0, DC);
    end;
  end;

  procedure CheckStrip(Hot: TDACBarAction);
  begin
    if not Info.Buttons[tbaMinimize].IsEmpty then CheckFace(tbaMinimize,Hot);
    if not Info.Buttons[tbaMaximize].IsEmpty then CheckFace(tbaMaximize,Hot);
    CheckFace(tbaClose,Hot);
  end;

begin
  if not FindCmdLineSwitch('hover-janela') then Exit;
  Check(GetCursorPos(Saved), 'posicao inicial do cursor');
  Target := Saved;
  Palette := TDACWindowPalette.Resolve(TDACThemeManager.ApplicationMode, GetActiveWindow = W);
  Strip := Info.Buttons[tbaClose];
  if not Info.Buttons[tbaMinimize].IsEmpty then Strip.Left := Info.Buttons[tbaMinimize].Left;
  Dec(Strip.Left, 8);
  Delay := 400;
  SystemParametersInfo(SPI_GETMOUSEHOVERTIME,0,@Delay,0);
  Failures := 0;
  try
    for A in [tbaMinimize,tbaMaximize,tbaClose] do
    begin
      if Info.Buttons[A].IsEmpty then Continue;
      Name := 'hover-' + Names[A] + '-' + Suffix;
      MoveTo(Info.Buttons[A].CenterPoint, Max(900, Integer(Delay) + 300));
      Capture(W,Directory,Name,True,@Strip);
      CheckStrip(A);
      // Keep the area below Maximize for visual inspection of Snap Layouts.
      if (A = tbaMaximize) and not IsZoomed(W) then
        Capture(W,Directory,'encaixe-' + Suffix,False);
    end;
    Name := 'saida-' + Suffix;
    MoveTo(Info.CaptionRect.CenterPoint, 100);
    CheckStrip(tbaNone);
  finally
    if GetCursorPos(Actual) and (Actual = Target) then SetCursorPos(Saved.X,Saved.Y);
  end;
  Check(Failures = 0, 'pintura exclusiva do hover ' + Suffix);
  Log.Add('PASS hover sustentado e saida ' + Suffix);
end;

procedure TWindowCheck.Veto(Sender: TObject; var CanClose: Boolean);
begin
  TriedClose := True;
  CanClose := False;
end;

procedure TWindowCheck.OnDialog(Sender: TObject);
var
  D: TConfirmacaoPedido;
  Info: TDACWindowInfo;
begin
  TTimer(Sender).Enabled := False;
  D := TConfirmacaoPedido(TTimer(Sender).Owner);
  try
    try
      Check(TDACWindowManager.TryGetInfo(D, Info), 'modal sem sessao');
      LogSession(Log, D, Info);
      Check(Info.Mode = dwmSkia, 'modal sem barra DAC');
      Log.Add(Format('frame modal height=%d client=%d', [TitleHeight(D.Handle), D.ClientHeight]));
      Check((D.ClientHeight = 192) and (Info.Buttons[tbaClose].Height = TitleHeight(D.Handle)),
        'altura util do modal e area do botao');
      Check(not Info.LogoRect.IsEmpty and Info.Buttons[tbaTheme].IsEmpty, 'logo do modal');
      Check(Info.Buttons[tbaMaximize].IsEmpty, 'modal tem maximizar');
      Check(Hit(D.Handle, Info.Buttons[tbaClose]) = HTCLOSE, 'fechar do modal');
      CheckHoverRouting(D, Info);
      CheckPointerHover(D.Handle, Info, Directory, 'dialogo-' + Suffix, Log);
      Capture(D.Handle, Directory, 'dialogo-' + Suffix, False);
      SendMessage(D.Handle, WM_NCMOUSEMOVE, HTCLOSE, PackPoint(Info.Buttons[tbaClose].CenterPoint));
      Capture(D.Handle, Directory, 'dialogo-fechar-' + Suffix, False);
      SendMessage(D.Handle, WM_NCMOUSELEAVE, 0, 0);
    except
      on E: Exception do Error := E.Message;
    end;
  finally
    D.Cancelar.Click;
  end;
end;

procedure ValidateWindows(AForm: TForm1; ALog: TStrings; const ADirectory: string);
var
  LMode: TDACThemeMode;
  LClient, LTop, LBand: TRect;
  LInfo: TDACWindowInfo;
  LProbe: TWindowCheck;
  LDialog: TConfirmacaoPedido;
  LTimer: TTimer;
  LForm: TForm;
  LGeneration, LUpdates: Cardinal;
  LStartGdi, LStartUser: Integer;
  LTitle: TTitleBarInfoEx;
  LMenu: HMENU;
  I, LCount, LNativeHeight, LStartupHeight, LFormHeight, LFormClient: Integer;
begin
  CheckLayout;
  CheckRollback(AForm.Handle);
  LClient := AForm.ClientRect;
  LTop := AForm.TopBar.BoundsRect;
  Check(TDACWindowManager.TryGetInfo(AForm, LInfo), 'descoberta da galeria');
  LogSession(ALog, AForm, LInfo);
  if DACWindowHighContrast then
  begin
    Check(LInfo.Mode = dwmSystem, 'alto contraste sem moldura do sistema');
    ALog.Add('SKIP moldura DAC em alto contraste');
    Exit;
  end;
  Check(LInfo.Mode = dwmSkia, 'modo inicial da galeria');
  Check(AForm.Caption = 'Galeria de componentes', 'titulo sem repeticao da marca');
  LStartupHeight := TitleHeight(AForm.Handle);
  TDACWindowManager.Uninstall;
  TDACWindowManager.Uninstall;
  LNativeHeight := TitleHeight(AForm.Handle);
  ALog.Add(Format('frame native=%d custom=%d client=%d after=%d',
    [LNativeHeight, LStartupHeight, LClient.Height, AForm.ClientHeight]));
  Check(LStartupHeight = MulDiv(LNativeHeight, 140, 100), 'altura inicial da barra');
  Check(TDACWindowManager.SessionCount = 0, 'encerramento');
  TDACWindowManager.Install(dwmSkia,
    function(Form: TCustomForm): Boolean
    begin
      Result := Form <> AForm;
    end);
  Check(not TDACWindowManager.TryGetInfo(AForm, LInfo), 'filtro de exclusao');
  TDACWindowManager.Uninstall;
  Check(AForm.ClientRect = LClient, 'cliente depois de desligar');
  TDACWindowManager.Install(dwmObserve, GalleryBranding);
  Check(TDACWindowManager.TryGetInfo(AForm, LInfo) and (LInfo.Mode = dwmObserve),
    'observacao sem pintura');
  TDACWindowManager.SetMode(dwmNative);
  AForm.ApplyTheme(dtmLight);
  AForm.GalleryTabs.ActiveIndex := AForm.tsSelections.PageIndex;
  Application.ProcessMessages;
  Check(TDACWindowManager.TryGetInfo(AForm, LInfo), 'modo nativo');
  ALog.Add('frame DWM mode=' + IntToStr(Ord(LInfo.Mode)));
  Capture(AForm.Handle, ADirectory, 'barra-nativa', True);
  TDACWindowManager.SetMode(dwmSkia);
  Check(TDACWindowManager.TryGetInfo(AForm, LInfo), 'modo Skia');
  Check(TitleHeight(AForm.Handle) = LStartupHeight, 'altura apos nova instalacao');
  LCount := TDACWindowManager.SessionCount;
  TDACWindowManager.Install(dwmSkia);
  Check(TDACWindowManager.SessionCount = LCount, 'instalacao repetida');
  LProbe := TWindowCheck.Create;
  try
    LProbe.Directory := ADirectory;
    LProbe.Log := ALog;
    for LMode in [dtmLight, dtmDark] do
    begin
      if LMode = dtmLight then LProbe.Suffix := 'claro' else LProbe.Suffix := 'escuro';
      Check(TDACWindowManager.TryGetInfo(AForm, LInfo), 'sessao antes do tema');
      LUpdates := LInfo.Timing.Updates;
      Check(not LInfo.LogoRect.IsEmpty and not AForm.TopBar.Visible, 'marca unica da galeria');
      Check(Hit(AForm.Handle, LInfo.LogoRect) = HTSYSMENU, 'menu da marca');
      ClickCaption(AForm.Handle, LInfo.Buttons[tbaTheme], HTBORDER);
      Check(TDACThemeManager.ApplicationMode = LMode, 'clique de tema');
      AForm.Update;
      Application.ProcessMessages;
      Check(TDACWindowManager.TryGetInfo(AForm, LInfo), 'sessao ausente');
      Check(LInfo.Mode = dwmSkia, 'modo DAC indisponivel');
      Check(LInfo.Timing.Updates = LUpdates + 1, 'quantidade de notificacoes de tema');
      Check((AForm.ClientRect = LClient) and (AForm.TopBar.BoundsRect = LTop), 'area util alterada');
      Check((TitleHeight(AForm.Handle) = LStartupHeight) and
        (LInfo.Buttons[tbaClose].Height = LStartupHeight) and
        (LInfo.Buttons[tbaTheme].Height = LStartupHeight), 'altura dos comandos');
      Check(Abs(LInfo.LogoRect.CenterPoint.Y - LInfo.CaptionRect.CenterPoint.Y) <= 1,
        'alinhamento da marca');
      Check(Hit(AForm.Handle, LInfo.Buttons[tbaClose]) = HTCLOSE, 'fechar');
      Check(Hit(AForm.Handle, LInfo.Buttons[tbaMaximize]) = HTMAXBUTTON, 'maximizar');
      Check(Hit(AForm.Handle, LInfo.Buttons[tbaMinimize]) = HTMINBUTTON, 'minimizar');
      Check(Hit(AForm.Handle, LInfo.CaptionRect) = HTCAPTION, 'arraste');
      // Exercise the newly added strip, below the old native caption.
      LBand := LInfo.Buttons[tbaClose];
      Inc(LBand.Top, LNativeHeight);
      Check(not LBand.IsEmpty and (Hit(AForm.Handle, LBand) = HTCLOSE), 'faixa extra de fechar');
      LBand := LInfo.CaptionRect;
      Inc(LBand.Top, LNativeHeight);
      Check(not LBand.IsEmpty and (Hit(AForm.Handle, LBand) = HTCAPTION), 'faixa extra de arraste');
      LBand := LInfo.Buttons[tbaTheme];
      Inc(LBand.Top, LNativeHeight);
      ClickCaption(AForm.Handle, LBand, HTBORDER, True);
      Check(TDACThemeManager.ApplicationMode = LMode, 'cancelar na faixa extra');
      ALog.Add('PASS altura, arraste e comandos na faixa adicional ' + LProbe.Suffix);
      ALog.Add('PASS logo e comando de tema ' + LProbe.Suffix);
      Capture(AForm.Handle, ADirectory, 'galeria-' + LProbe.Suffix, False);
      Capture(AForm.Handle, ADirectory, 'barra-' + LProbe.Suffix, True);
      LTitle := Default(TTitleBarInfoEx);
      LTitle.cbSize := SizeOf(LTitle);
      SendMessage(AForm.Handle, WM_GETTITLEBARINFOEX, 0, LPARAM(@LTitle));
      Check((LTitle.rgrect[2] = LInfo.Buttons[tbaMinimize]) and
        (LTitle.rgrect[3] = LInfo.Buttons[tbaMaximize]) and
        (LTitle.rgrect[5] = LInfo.Buttons[tbaClose]), 'retangulos dos comandos');
      CaptureButtons(AForm.Handle, ADirectory, 'botoes-' + LProbe.Suffix,
        LInfo, tbaClose, HTCLOSE);
      LProbe.CheckHoverRouting(AForm, LInfo);
      CheckPointerHover(AForm.Handle,LInfo,ADirectory,LProbe.Suffix,ALog);
      CaptureCompactTitle(AForm, ADirectory, LProbe.Suffix);
      LDialog := TConfirmacaoPedido.Create(AForm);
      try
        LTimer := TTimer.Create(LDialog);
        LTimer.Interval := 420;
        LTimer.OnTimer := LProbe.OnDialog;
        Check(AForm.Backdrop.ShowModalWithBackdrop(LDialog,
          AForm.Backdrop.CreateRequest(AForm, AForm)) = mrCancel, 'resultado do dialogo');
        Check(LProbe.Error = '', LProbe.Error);
      finally
        LDialog.Free;
      end;
      Application.ProcessMessages;
      Check(TDACWindowManager.SessionCount = LCount, 'sessao modal retida');
      AForm.demoPeriodStart.OpenPopup;
      Application.ProcessMessages;
      Check(TDACWindowManager.SessionCount = LCount, 'calendario com titulo');
      AForm.demoPeriodStart.SimulatePopupKey(VK_ESCAPE);
      ALog.Add('PASS frame ' + LProbe.Suffix + ' area, botoes, modal e popup');
    end;

    // Exercise real top-level VCL forms without DAC controls, within Demo.exe.
    for I := 1 to 3 do
    begin
      LStartGdi := GetGuiResources(GetCurrentProcess, 0);
      LStartUser := GetGuiResources(GetCurrentProcess, 1);
      LForm := TForm.CreateNew(AForm);
      try
        TDACWindowManager.Refresh;
        Check(not LForm.HandleAllocated, 'descoberta criou handle');
        LForm.Position := poOwnerFormCenter;
        LForm.Caption := 'P&D | Teste da barra';
        LForm.OnCloseQuery := LProbe.Veto;
        LForm.Show;
        Application.ProcessMessages;
        Check(TDACWindowManager.TryGetInfo(LForm, LInfo), 'formulario sem DAC');
        LGeneration := LInfo.Generation;
        LFormHeight := LForm.Height;
        LFormClient := LForm.ClientHeight;
        LForm.Perform(CM_RECREATEWND, 0, 0);
        Application.ProcessMessages;
        Check(TDACWindowManager.TryGetInfo(LForm, LInfo) and
          (LInfo.Generation <> LGeneration), 'recriacao da janela');
        Check(LInfo.Mode = dwmSkia, 'barra depois de recriar a janela');
        LogSession(ALog, LForm, LInfo);
        ALog.Add(Format('frame recreate height=%d/%d client=%d/%d',
          [LFormHeight, LForm.Height, LFormClient, LForm.ClientHeight]));
        Check((LForm.Height = LFormHeight) and (LForm.ClientHeight = LFormClient),
          'altura acumulada na recriacao');
        if I = 1 then
        begin
          CheckAccessible(LForm, LProbe, ALog);
          LMenu := GetSystemMenu(LForm.Handle, False);
          Check(LMenu <> 0, 'menu do sistema');
          EnableMenuItem(LMenu, SC_CLOSE, MF_BYCOMMAND or MF_GRAYED);
          try
            Check(Hit(LForm.Handle, LInfo.Buttons[tbaClose]) <> HTCLOSE, 'fechar bloqueado');
          finally
            EnableMenuItem(LMenu, SC_CLOSE, MF_BYCOMMAND or MF_ENABLED);
          end;
          ClickCaption(LForm.Handle, LInfo.Buttons[tbaMaximize], HTMAXBUTTON);
          Check(IsZoomed(LForm.Handle), 'maximizar');
          if FindCmdLineSwitch('capturar') or FindCmdLineSwitch('hover-janela') then
            WaitWithMessages(400);
          ALog.Add(Format('frame maximized visible=%d', [TitleHeight(LForm.Handle)]));
          Check(TDACWindowManager.TryGetInfo(LForm, LInfo), 'maximizada');
          Check(LInfo.Buttons[tbaMaximize].Height = TitleHeight(LForm.Handle),
            'altura visivel maximizada');
          CaptureButtons(LForm.Handle, ADirectory, 'restaurar', LInfo, tbaMaximize, HTMAXBUTTON);
          LProbe.CheckHoverRouting(LForm, LInfo);
          CheckPointerHover(LForm.Handle,LInfo,ADirectory,'maximizada',ALog);
          TDACWindowManager.SetMode(dwmNative);
          LNativeHeight := TitleHeight(LForm.Handle);
          TDACWindowManager.SetMode(dwmSkia);
          Check(IsZoomed(LForm.Handle) and (TitleHeight(LForm.Handle) =
            MulDiv(LNativeHeight, 140, 100)), 'altura de 140 por cento maximizada');
          Check(TDACWindowManager.TryGetInfo(LForm, LInfo), 'maximizada apos troca de modo');
          ClickCaption(LForm.Handle, LInfo.Buttons[tbaMaximize], HTMAXBUTTON);
          Check(not IsZoomed(LForm.Handle), 'restaurar');
          Check((LForm.Height = LFormHeight) and (LForm.ClientHeight = LFormClient), 'altura restaurada');
          Check(TDACWindowManager.TryGetInfo(LForm, LInfo), 'restaurada');
          ClickCaption(LForm.Handle, LInfo.Buttons[tbaMinimize], HTMINBUTTON);
          Check(IsIconic(LForm.Handle), 'minimizar');
          TDACWindowManager.SetMode(dwmNative);
          Check(IsIconic(LForm.Handle), 'mudanca nativa restaurou janela minimizada');
          TDACWindowManager.SetMode(dwmSkia);
          Check(IsIconic(LForm.Handle), 'mudanca DAC restaurou janela minimizada');
          Check(TDACWindowManager.TryGetInfo(LForm, LInfo) and LInfo.CaptionRect.IsEmpty and
            LInfo.LogoRect.IsEmpty and LInfo.Buttons[tbaClose].IsEmpty, 'alvos minimizados');
          SendMessage(LForm.Handle, WM_SYSCOMMAND, SC_RESTORE, 0);
          Check(not IsIconic(LForm.Handle), 'restaurar de minimizada');
          Check((LForm.Height = LFormHeight) and (LForm.ClientHeight = LFormClient),
            'altura apos trocar modo com janela minimizada');
          LForm.Hide;
          TDACWindowManager.SetMode(dwmNative);
          Check(not IsWindowVisible(LForm.Handle), 'modo nativo exibiu janela oculta');
          TDACWindowManager.SetMode(dwmSkia);
          Check(not IsWindowVisible(LForm.Handle), 'modo DAC exibiu janela oculta');
          LForm.Show;
          Check((LForm.Height = LFormHeight) and (LForm.ClientHeight = LFormClient),
            'altura apos trocar modo com janela oculta');
          Check(TDACWindowManager.TryGetInfo(LForm, LInfo), 'reexibida');
          CheckReleaseOutside(LForm.Handle, LInfo, LProbe);
          ALog.Add('PASS modo minimizado, janela oculta e soltar fora de fechar');
        end;
        LProbe.TriedClose := False;
        ClickCaption(LForm.Handle, LInfo.Buttons[tbaClose], HTCLOSE, True);
        Check(not LProbe.TriedClose, 'cancelar clique');
        ClickCaption(LForm.Handle, LInfo.Buttons[tbaClose], HTCLOSE);
        Check(LProbe.TriedClose and LForm.Visible, 'OnCloseQuery');
      finally
        LForm.Free;
      end;
      Application.ProcessMessages;
      Check(TDACWindowManager.SessionCount = LCount, 'sessao retida');
      ALog.Add(Format('frame cycle=%d sessions=%d gdi_delta=%d user_delta=%d', [I, LCount,
        Integer(GetGuiResources(GetCurrentProcess, 0)) - LStartGdi,
        Integer(GetGuiResources(GetCurrentProcess, 1)) - LStartUser]));
    end;
  finally
    LProbe.Free;
  end;
  ALog.Add('PASS frame instalacao, maximizar, restaurar, minimizar, recriacao e veto ao fechar');
end;

end.
