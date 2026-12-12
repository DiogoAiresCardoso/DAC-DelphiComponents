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
  DAC.Components.TitleBarLayout, DAC.Components.WindowManager;

type
  TWindowCheck = class
    Directory, Suffix, Error: string;
    Log: TStrings;
    TriedClose: Boolean;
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

procedure CheckLayout;
const
  DPIs: array[0..3] of Integer = (96, 120, 144, 192);
var
  D: Integer;
  L: TDACTitleLayout;
  RTL: Boolean;
begin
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

procedure WaitForWindowAnimation;
var
  Finish, Now: UInt64;
  NoHandles: THandle;
begin
  if not FindCmdLineSwitch('capturar') then Exit;
  NoHandles := 0;
  Finish := GetTickCount64 + 400;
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
      Check(Info.Buttons[tbaMaximize].IsEmpty, 'modal tem maximizar');
      Check(Hit(D.Handle, Info.Buttons[tbaClose]) = HTCLOSE, 'fechar do modal');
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
  LClient, LTop: TRect;
  LInfo: TDACWindowInfo;
  LProbe: TWindowCheck;
  LDialog: TConfirmacaoPedido;
  LTimer: TTimer;
  LForm: TForm;
  LGeneration, LUpdates: Cardinal;
  LStartGdi, LStartUser: Integer;
  LTitle: TTitleBarInfoEx;
  LMenu: HMENU;
  I, LCount: Integer;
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
  TDACWindowManager.Uninstall;
  TDACWindowManager.Uninstall;
  Check(TDACWindowManager.SessionCount = 0, 'encerramento');
  TDACWindowManager.Install(dwmSkia,
    function(Form: TCustomForm): Boolean
    begin
      Result := Form <> AForm;
    end);
  Check(not TDACWindowManager.TryGetInfo(AForm, LInfo), 'filtro de exclusao');
  TDACWindowManager.Uninstall;
  Check(AForm.ClientRect = LClient, 'cliente depois de desligar');
  TDACWindowManager.Install(dwmObserve);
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
      AForm.ApplyTheme(LMode);
      AForm.Update;
      Application.ProcessMessages;
      Check(TDACWindowManager.TryGetInfo(AForm, LInfo), 'sessao ausente');
      Check(LInfo.Mode = dwmSkia, 'modo DAC indisponivel');
      Check(LInfo.Timing.Updates = LUpdates + 1, 'quantidade de notificacoes de tema');
      Check((AForm.ClientRect = LClient) and (AForm.TopBar.BoundsRect = LTop), 'area util alterada');
      Check(Hit(AForm.Handle, LInfo.Buttons[tbaClose]) = HTCLOSE, 'fechar');
      Check(Hit(AForm.Handle, LInfo.Buttons[tbaMaximize]) = HTMAXBUTTON, 'maximizar');
      Check(Hit(AForm.Handle, LInfo.Buttons[tbaMinimize]) = HTMINBUTTON, 'minimizar');
      Check(Hit(AForm.Handle, LInfo.CaptionRect) = HTCAPTION, 'arraste');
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
        LForm.Perform(CM_RECREATEWND, 0, 0);
        Application.ProcessMessages;
        Check(TDACWindowManager.TryGetInfo(LForm, LInfo) and
          (LInfo.Generation <> LGeneration), 'recriacao da janela');
        Check(LInfo.Mode = dwmSkia, 'barra depois de recriar a janela');
        LogSession(ALog, LForm, LInfo);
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
          WaitForWindowAnimation;
          Check(TDACWindowManager.TryGetInfo(LForm, LInfo), 'maximizada');
          CaptureButtons(LForm.Handle, ADirectory, 'restaurar', LInfo, tbaMaximize, HTMAXBUTTON);
          ClickCaption(LForm.Handle, LInfo.Buttons[tbaMaximize], HTMAXBUTTON);
          Check(not IsZoomed(LForm.Handle), 'restaurar');
          Check(TDACWindowManager.TryGetInfo(LForm, LInfo), 'restaurada');
          ClickCaption(LForm.Handle, LInfo.Buttons[tbaMinimize], HTMINBUTTON);
          Check(IsIconic(LForm.Handle), 'minimizar');
          SendMessage(LForm.Handle, WM_SYSCOMMAND, SC_RESTORE, 0);
          Check(not IsIconic(LForm.Handle), 'restaurar de minimizada');
          LForm.Hide;
          LForm.Show;
          Check(TDACWindowManager.TryGetInfo(LForm, LInfo), 'reexibida');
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
