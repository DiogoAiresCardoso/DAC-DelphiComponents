program DACBackdropTests;

{$APPTYPE CONSOLE}
{$MINSTACKSIZE $00200000}

uses
  System.Classes,
  System.SysUtils,
  System.Types,
  System.UITypes,
  Winapi.Messages,
  Winapi.Windows,
  Vcl.Controls,
  Vcl.Dialogs,
  Vcl.ExtCtrls,
  Vcl.Forms,
  Vcl.Graphics,
  Vcl.StdCtrls,
  Vcl.Themes,
  Vcl.Styles,
  DAC.Components.Controls.Backdrop,
  DAC.Components.Controls.Backdrop.Types,
  DAC.Components.Controls.Backdrop.Geometry;

const
  WM_TEST_DIALOG = WM_APP + 51;

type
  TTestDialog = class(TForm)
  private
    procedure RunDialog(var AMessage: TMessage); message WM_TEST_DIALOG;
    procedure Shown(Sender: TObject);
  public
    OnRun: TNotifyEvent;
    constructor Create(AOwner: TComponent); override;
    procedure RecreateNativeWindow;
    procedure ApplyDPI(const APPI: Integer);
  end;

  TDriver = class
  public
    Backdrop: TDACBackdrop;
    Runs: Integer;
    QueryCount: Integer;
    procedure ModalRun(Sender: TObject);
    procedure SimpleRun(Sender: TObject);
    procedure ExitRun(Sender: TObject);
    procedure RaiseOnShow(Sender: TObject);
    procedure CloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure QueryRun(Sender: TObject);
    procedure MessageShown(Sender: TObject);
    procedure Unhandled(Sender: TObject; E: Exception);
  end;

  TReleaseWorker = class(TThread)
  private
    FSession: IDACBackdropSession;
  protected
    procedure Execute; override;
  public
    Rejected: Boolean;
    constructor Create(const ASession: IDACBackdropSession);
  end;

  TMDIRoot = class(TForm)
  public
    constructor Create(AOwner: TComponent); override;
  end;

  TMDIChild = class(TForm)
  public
    constructor Create(AOwner: TComponent); override;
  end;

var
  Assertions: Integer;

procedure Require(const ACondition: Boolean; const AMessage: string);
begin
  Inc(Assertions);
  if not ACondition then raise Exception.Create(AMessage);
end;

procedure Pump;
var
  I: Integer;
  LMessage: TMsg;
  LNoHandle: THandle;
  LDispatched: Integer;
begin
  LNoHandle := 0;
  LDispatched := 0;
  CheckSynchronize;
  for I := 1 to 500 do
  begin
    if PeekMessage(LMessage, 0, 0, 0, PM_NOREMOVE) then
    begin
      Inc(LDispatched);
      Application.HandleMessage;
    end
    else if MsgWaitForMultipleObjects(0, LNoHandle, False, 20, QS_ALLINPUT) = WAIT_TIMEOUT then
      Exit;
  end;
  if not PeekMessage(LMessage, 0, 0, 0, PM_NOREMOVE) then Exit;
  raise Exception.CreateFmt('Ciclo continuo de mensagens: dispatched=%d last=%x hwnd=%x.',
    [LDispatched, LMessage.message, LMessage.hwnd]);
end;

constructor TTestDialog.Create(AOwner: TComponent);
var
  LButton: TButton;
begin
  inherited CreateNew(AOwner);
  Position := poDesigned;
  SetBounds(-800, -800, 520, 360);
  OnShow := Shown;
  LButton := TButton.Create(Self);
  LButton.Parent := Self;
  LButton.Default := True;
  LButton.ModalResult := mrOk;
  LButton.SetBounds(12, 12, 100, 30);
  LButton := TButton.Create(Self);
  LButton.Parent := Self;
  LButton.Cancel := True;
  LButton.ModalResult := mrCancel;
  LButton.SetBounds(120, 12, 100, 30);
end;

procedure TTestDialog.Shown(Sender: TObject);
begin
  if Assigned(OnRun) then PostMessage(Handle, WM_TEST_DIALOG, 0, 0);
end;

procedure TTestDialog.RunDialog(var AMessage: TMessage);
begin
  if Assigned(OnRun) then OnRun(Self);
end;

procedure TTestDialog.RecreateNativeWindow;
begin
  RecreateWnd;
end;

procedure TTestDialog.ApplyDPI(const APPI: Integer);
begin
  ScaleForPPI(APPI);
end;

procedure TDriver.SimpleRun(Sender: TObject);
begin
  Inc(Runs);
  TForm(Sender).ModalResult := mrOk;
end;

procedure TDriver.ExitRun(Sender: TObject);
begin
  case TForm(Sender).Tag of
    0: SendMessage(TForm(Sender).Handle, WM_CLOSE, 0, 0);
    1: SendMessage(TForm(Sender).Handle, CM_DIALOGKEY, VK_ESCAPE, 0);
    2: SendMessage(TForm(Sender).Handle, WM_SYSCOMMAND, SC_CLOSE, 0);
    3: SendMessage(TForm(Sender).Handle, CM_DIALOGKEY, VK_RETURN, 0);
  end;
end;

procedure TDriver.ModalRun(Sender: TObject);
var
  LDialog, LNext: TTestDialog;
  LRequest: TDACBackdropRequest;
  LMask: TCustomForm;
begin
  LDialog := TTestDialog(Sender);
  Inc(Runs);
  Require(Backdrop.ActiveSessionCount = LDialog.Tag, 'Quantidade de niveis incorreta.');
  LMask := LDialog.PopupParent;
  Require(LMask <> nil, 'Dialogo sem PopupParent.');
  Require(GetWindow(LDialog.Handle, GW_OWNER) = LMask.Handle, 'Owner HWND do dialogo incorreto.');
  Require(GetWindow(LMask.Handle, GW_OWNER) <> 0, 'Mascara sem owner HWND.');
  Require(GetFocus <> LMask.Handle, 'Mascara recebeu foco.');
  Require((GetWindowLong(LMask.Handle, GWL_EXSTYLE) and WS_EX_TOPMOST) = 0,
    'Mascara foi promovida a topmost.');
  Require(not LDialog.AlphaBlend, 'Transparencia foi aplicada ao dialogo.');
  Require((GetWindowLong(LMask.Handle, GWL_EXSTYLE) and WS_EX_TOOLWINDOW) <> 0,
    'Mascara deixou de ser uma tool window.');
  Require((GetWindowLong(LMask.Handle, GWL_EXSTYLE) and WS_EX_APPWINDOW) = 0,
    'Mascara ganhou entrada na barra de tarefas.');
  if LDialog.Tag < 3 then
  begin
    LNext := TTestDialog.Create(nil);
    try
      LNext.Tag := LDialog.Tag + 1;
      LNext.OnRun := ModalRun;
      LRequest := Backdrop.CreateRequest(LDialog, LDialog);
      LRequest.Opacity := 60;
      if LNext.Tag = 3 then LRequest.Opacity := 51;
      Require(Backdrop.ShowModalWithBackdrop(LNext, LRequest) = mrOk,
        'Resultado modal aninhado alterado.');
      Require(Backdrop.ActiveSessionCount = LDialog.Tag,
        'Fechar um nivel removeu outras mascaras.');
      Require(IsWindow(LMask.Handle), 'Mascara anterior foi destruida.');
      Require(IsWindowEnabled(LDialog.Handle), 'Modal anterior permaneceu desabilitado.');
    finally
      LNext.Free;
    end;
  end;
  LDialog.ModalResult := mrOk;
end;

procedure TDriver.RaiseOnShow(Sender: TObject);
begin
  raise EDACBackdrop.Create('Excecao original OnShow');
end;

procedure TDriver.CloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  Inc(QueryCount);
  CanClose := QueryCount > 1;
end;

procedure TDriver.QueryRun(Sender: TObject);
begin
  Inc(Runs);
  TForm(Sender).Close;
  if Runs = 1 then PostMessage(TForm(Sender).Handle, WM_TEST_DIALOG, 0, 0);
end;

procedure TDriver.MessageShown(Sender: TObject);
begin
  PostMessage(TForm(Sender).Handle, WM_KEYDOWN, VK_RETURN, 0);
  PostMessage(TForm(Sender).Handle, WM_KEYUP, VK_RETURN, 0);
end;

procedure TDriver.Unhandled(Sender: TObject; E: Exception);
begin
  Writeln('FAIL dispatcher ', E.ClassName, ': ', E.Message);
  Flush(Output);
  Halt(1);
end;

constructor TReleaseWorker.Create(const ASession: IDACBackdropSession);
begin
  inherited Create(True);
  FSession := ASession;
end;

procedure TReleaseWorker.Execute;
begin
  try FSession.Close; except on EDACBackdrop do Rejected := True; end;
  FSession := nil;
end;

procedure TestGeometry(const ABackdrop: TDACBackdrop; const AHost: TTestDialog);
var
  LClip, LTarget: TPanel;
  LRequest: TDACBackdropRequest;
  LSession: IDACBackdropSession;
  LBounds: TRect;
  LPoint: TPoint;
  LAlpha: Byte;
  LColor: COLORREF;
  LFlags: DWORD;
  LHandle: HWND;
  LDPI: Integer;
begin
  LClip := TPanel.Create(AHost);
  try
    LClip.Parent := AHost;
    LClip.SetBounds(20, 60, 220, 140);
    LTarget := TPanel.Create(LClip);
    LTarget.Parent := LClip;
    LTarget.SetBounds(-30, -10, 300, 180);
    LRequest := ABackdrop.CreateRequest(AHost, LTarget);
    LSession := ABackdrop.BeginBackdrop(nil, LRequest);
    LHandle := LSession.MaskHandle;
    Require(LSession.Active and IsWindowVisible(LHandle), 'Mascara manual nao foi exibida.');
    LPoint := LClip.ClientToScreen(Point(0, 0));
    LBounds := Rect(LPoint.X, LPoint.Y, LPoint.X + LClip.ClientWidth,
      LPoint.Y + LClip.ClientHeight);
    Require(LSession.Bounds = LBounds, 'Recorte por ancestrais incorreto.');
    Require(GetLayeredWindowAttributes(LHandle, LColor, LAlpha, LFlags) and
      (LAlpha = 82), 'Opacidade inicial diferente de 32%.');
    ABackdrop.Opacity := 140;
    Require(GetLayeredWindowAttributes(LHandle, LColor, LAlpha, LFlags) and
      (LAlpha = 82), 'Alteracao de padrao modificou sessao ativa.');
    ABackdrop.Opacity := 82;
    LClip.Left := 45;
    Pump;
    Require(LSession.Bounds.Left = LClip.ClientToScreen(Point(0, 0)).X,
      'Movimento nao sincronizou por evento.');
    LClip.Visible := False;
    Pump;
    Require(not IsWindowVisible(LHandle), 'Ancestral oculto deixou mascara visivel.');
    LClip.Visible := True;
    Pump;
    Require(IsWindowVisible(LHandle), 'Reapresentacao nao restaurou mascara.');
    LTarget.Width := 0;
    Pump;
    Require(not IsWindowVisible(LHandle), 'Alvo sem area deixou mascara visivel.');
    LTarget.Width := 300;
    AHost.RecreateNativeWindow;
    Pump;
    Require(LSession.Active and IsWindow(LSession.MaskHandle), 'RecreateWnd invalidou sessao.');
    Require(IsWindowVisible(LSession.MaskHandle), 'RecreateWnd nao restaurou mascara.');
    for LDPI in [96, 120, 144, 192, 96] do
    begin
      AHost.ApplyDPI(LDPI);
      Pump;
      LSession.UpdateGeometry;
      Require(DACBackdropVisibleBounds(LRequest, LBounds) and
        (LSession.Bounds = LBounds), 'Geometria aplicou escala DPI duas vezes.');
    end;
    LSession.Close;
    LSession.Close;
    Require(not LSession.Active and not IsWindow(LSession.MaskHandle), 'Close nao foi idempotente.');
    LSession := nil;
    LRequest := ABackdrop.CreateRequest(AHost, AHost);
    LRequest.Coverage := dbcWindow;
    LSession := ABackdrop.BeginBackdrop(nil, LRequest);
    GetWindowRect(AHost.Handle, LBounds);
    Require(LSession.Bounds = LBounds, 'Cobertura da janela inteira incorreta.');
    LSession.Close;
    LRequest := ABackdrop.CreateRequest(AHost, LTarget);
    LSession := ABackdrop.BeginBackdrop(nil, LRequest);
    LTarget.Free;
    Pump;
    Require(not LSession.Active, 'Destruicao do alvo nao invalidou sessao.');
  finally
    LSession := nil;
    LClip.Free;
  end;
end;

procedure TestModal(const ABackdrop: TDACBackdrop; const AHost: TTestDialog;
  const ADriver: TDriver);
var
  LDialog: TTestDialog;
  LMessage: TForm;
  LRequest: TDACBackdropRequest;
  LMode: TPopupMode;
  LPosition: TPosition;
  LException: Boolean;
  I: Integer;
begin
  LRequest := ABackdrop.CreateRequest(AHost, AHost);
  LDialog := TTestDialog.Create(nil);
  try
    LMode := LDialog.PopupMode;
    LPosition := LDialog.Position;
    LDialog.Tag := 1;
    LDialog.OnRun := ADriver.ModalRun;
    Require(ABackdrop.ShowModalWithBackdrop(LDialog, LRequest) = mrOk, 'ModalResult alterado.');
    Require((LDialog.PopupParent = nil) and (LDialog.PopupMode = LMode) and
      (LDialog.Position = LPosition), 'Propriedades do dialogo nao foram restauradas.');
    Require(ABackdrop.ActiveSessionCount = 0, 'Mascaras restantes apos tres niveis.');
    LDialog.OnRun := ADriver.ExitRun;
    for I := 0 to 3 do
    begin
      LDialog.Tag := I;
      if I = 3 then
        Require(ABackdrop.ShowModalWithBackdrop(LDialog, LRequest) = mrOk,
          'Enter nao preservou o botao padrao.')
      else
        Require(ABackdrop.ShowModalWithBackdrop(LDialog, LRequest) = mrCancel,
          'X/Escape/SC_CLOSE nao preservou cancelamento.');
    end;
    ABackdrop.Enabled := False;
    LDialog.OnRun := ADriver.SimpleRun;
    Require(ABackdrop.ShowModalWithBackdrop(LDialog, LRequest) = mrOk,
      'Enabled=False impediu ShowModal.');
    Require(ABackdrop.ActiveSessionCount = 0, 'Enabled=False criou mascara.');
    ABackdrop.Enabled := True;
    LDialog.OnShow := ADriver.RaiseOnShow;
    LException := False;
    try ABackdrop.ShowModalWithBackdrop(LDialog, LRequest);
    except on E: EDACBackdrop do LException := E.Message = 'Excecao original OnShow'; end;
    Require(LException, 'Excecao original foi substituida.');
    Require((ABackdrop.ActiveSessionCount = 0) and (LDialog.PopupParent = nil),
      'Falha OnShow deixou mascara/propriedades temporarias.');
    LDialog.OnShow := LDialog.Shown;
    ADriver.Runs := 0;
    ADriver.QueryCount := 0;
    LDialog.OnCloseQuery := ADriver.CloseQuery;
    LDialog.OnRun := ADriver.QueryRun;
    Require(ABackdrop.ShowModalWithBackdrop(LDialog, LRequest) = mrCancel,
      'Resultado do fechamento alterado.');
    Require(ADriver.QueryCount = 2, 'Recusa OnCloseQuery nao foi respeitada.');
    LMessage := CreateMessageDialog('Confirma?', mtConfirmation, [mbYes, mbNo]);
    try
      LMessage.OnShow := ADriver.MessageShown;
      Require(ABackdrop.ShowModalWithBackdrop(LMessage, LRequest) = mrYes,
        'CreateMessageDialog/Enter nao preservou resultado.');
    finally LMessage.Free; end;
  finally LDialog.Free; end;
end;

procedure TestDeferredClose(const ABackdrop: TDACBackdrop; const AHost: TTestDialog);
var
  D1, D2, D3: TTestDialog;
  S1, S2, S3: IDACBackdropSession;
  LOther: TDACBackdrop;
begin
  D1 := TTestDialog.Create(nil);
  D2 := TTestDialog.Create(nil);
  D3 := TTestDialog.Create(nil);
  LOther := TDACBackdrop.Create(nil);
  try
    S1 := ABackdrop.BeginBackdrop(D1, ABackdrop.CreateRequest(AHost, AHost)); D1.Show;
    S2 := LOther.BeginBackdrop(D2, LOther.CreateRequest(D1, D1)); D2.Show;
    S3 := ABackdrop.BeginBackdrop(D3, ABackdrop.CreateRequest(D2, D2)); D3.Show;
    S1.Close; S2.Close;
    Require(S1.Active and S1.ClosePending and S2.ClosePending,
      'Fechamento fora de ordem nao foi adiado.');
    Require(S3.Active, 'Sessao descendente foi removida.');
    S3.Close;
    Require(not S1.Active and not S2.Active and not S3.Active,
      'Fechamentos pendentes nao foram concluidos.');
    Require((D1.PopupParent = nil) and (D2.PopupParent = nil) and (D3.PopupParent = nil),
      'PopupParents nao restaurados depois de fechamento fora de ordem.');
    D1.Hide; D2.Hide; D3.Hide;
    S1 := ABackdrop.BeginBackdrop(D1, ABackdrop.CreateRequest(AHost, AHost)); D1.Show;
    S2 := LOther.BeginBackdrop(D2, LOther.CreateRequest(D1, D1)); D2.Show;
    LOther.Free; LOther := nil;
    Require(not S2.Active and S1.Active, 'Destruir componente afetou sessao independente.');
    S1.Close;
  finally
    S3 := nil; S2 := nil; S1 := nil;
    LOther.Free; D3.Free; D2.Free; D1.Free;
  end;
end;

procedure TestThreadAndResources(const ABackdrop: TDACBackdrop; const AHost: TTestDialog);
var
  LSession: IDACBackdropSession;
  LWorker: TReleaseWorker;
  LMask: HWND;
  I: Integer;
  LBefore: DWORD;
  LBeforeUser: DWORD;
begin
  LSession := ABackdrop.BeginBackdrop(nil, ABackdrop.CreateRequest(AHost, AHost));
  LMask := LSession.MaskHandle;
  LWorker := TReleaseWorker.Create(LSession);
  LSession := nil;
  try
    Writeln('thread: release'); Flush(Output);
    LWorker.Start;
    Require(WaitForSingleObject(LWorker.Handle, 5000) = WAIT_OBJECT_0,
      'Worker de liberacao nao terminou.');
    Require(LWorker.Rejected, 'Operacao VCL fora da thread principal foi aceita.');
    Pump;
    Require(not IsWindow(LMask), 'Ultima liberacao em worker nao limpou na UI.');
  finally LWorker.Free; end;
  Writeln('thread: resource loop'); Flush(Output);
  LBefore := GetGuiResources(GetCurrentProcess, GR_GDIOBJECTS);
  LBeforeUser := GetGuiResources(GetCurrentProcess, GR_USEROBJECTS);
  for I := 1 to 60 do
  begin
    LSession := ABackdrop.BeginBackdrop(nil, ABackdrop.CreateRequest(AHost, AHost));
    LMask := LSession.MaskHandle;
    LSession := nil;
    Require(not IsWindow(LMask), 'Ultima referencia deixou HWND orfao.');
  end;
  Pump;
  Require(ABackdrop.ActiveSessionCount = 0, 'Repeticao deixou sessoes ativas.');
  Require(GetGuiResources(GetCurrentProcess, GR_GDIOBJECTS) <= LBefore + 8,
    'Crescimento continuo de recursos GDI.');
  Require(GetGuiResources(GetCurrentProcess, GR_USEROBJECTS) <= LBeforeUser + 4,
    'Crescimento continuo de recursos USER.');
end;

procedure TestStreamingAndPlacement(const ABackdrop: TDACBackdrop; const AHost: TTestDialog);
var
  LStream: TMemoryStream;
  LCopy: TDACBackdrop;
  LDialog: TTestDialog;
  LSession: IDACBackdropSession;
  LRequest: TDACBackdropRequest;
  LBounds: TRect;
  LFocus: HWND;
begin
  System.Classes.RegisterClass(TDACBackdrop);
  LCopy := TDACBackdrop.Create(nil);
  LStream := TMemoryStream.Create;
  try
    LCopy.Name := 'Backdrop'; LCopy.Opacity := 91; LCopy.Color := clNavy;
    LCopy.Coverage := dbcWindow; LCopy.Placement := dbpCenterTarget;
    LStream.WriteComponent(LCopy);
    LCopy.Free; LCopy := nil;
    LStream.Position := 0;
    LCopy := LStream.ReadComponent(nil) as TDACBackdrop;
    Require((LCopy.Opacity = 91) and (LCopy.Color = clNavy) and
      (LCopy.Coverage = dbcWindow) and (LCopy.Placement = dbpCenterTarget),
      'Propriedades nao sobreviveram ao streaming DFM.');
    Require(LCopy.ActiveSessionCount = 0, 'Streaming criou uma sessao visual.');
  finally LCopy.Free; LStream.Free; end;
  LDialog := TTestDialog.Create(nil);
  try
    LRequest := ABackdrop.CreateRequest(AHost, AHost);
    LBounds := LDialog.BoundsRect;
    LFocus := GetFocus;
    LSession := ABackdrop.BeginBackdrop(LDialog, LRequest);
    Require(LDialog.BoundsRect = LBounds, 'Preservar posicao moveu o dialogo.');
    Require(GetFocus = LFocus, 'BeginBackdrop roubou foco.');
    LSession.Close;
    LRequest.Placement := dbpCenterTarget;
    LSession := ABackdrop.BeginBackdrop(LDialog, LRequest);
    LDialog.Left := LDialog.Left + 31;
    LBounds := LDialog.BoundsRect;
    AHost.Left := AHost.Left + 12;
    Pump;
    Require(LDialog.BoundsRect = LBounds, 'Sincronizacao recentralizou dialogo movido.');
    LSession.Close;
  finally LSession := nil; LDialog.Free; end;
end;

procedure TestStyles(const ABackdrop: TDACBackdrop; const AHost: TTestDialog);
const
  StyleFiles: array[0..1] of string = ('Windows10.vsf', 'Windows10Dark.vsf');
var
  LFile, LName: string;
  LRequest: TDACBackdropRequest;
  LSession: IDACBackdropSession;
  LBitmap: TBitmap;
  LWindow: TWinControl;
  LStyleInfo: TStyleInfo;
begin
  LBitmap := TBitmap.Create;
  try
    for LFile in StyleFiles do
    begin
      LName := 'C:\Users\Public\Documents\Embarcadero\Studio\19.0\Styles\' + LFile;
      if not FileExists(LName) then
      begin Writeln('SKIP custom style file: ', LFile); Continue; end;
      Require(TStyleManager.IsValidStyle(LName, LStyleInfo), 'Arquivo de estilo invalido.');
      TStyleManager.LoadFromFile(LName);
      LName := LStyleInfo.Name;
      Require(TStyleManager.TrySetStyle(LName), 'Nao foi possivel aplicar estilo de teste.');
      LRequest := ABackdrop.CreateRequest(AHost, AHost);
      LRequest.Color := clMaroon;
      LSession := ABackdrop.BeginBackdrop(nil, LRequest);
      LWindow := FindControl(LSession.MaskHandle);
      LBitmap.SetSize(LWindow.Width, LWindow.Height);
      LWindow.PaintTo(LBitmap.Canvas.Handle, 0, 0);
      Require(ColorToRGB(LBitmap.Canvas.Pixels[LBitmap.Width div 2,
        LBitmap.Height div 2]) = ColorToRGB(clMaroon), 'Estilo mudou a cor da mascara.');
      Require(TStyleManager.ActiveStyle.Name = LName, 'Backdrop alterou estilo global.');
      LSession.Close;
      Writeln('PASS style ', LName);
    end;
  finally
    LSession := nil;
    LBitmap.Free;
    TStyleManager.TrySetStyle('Windows');
  end;
end;

constructor TMDIRoot.Create(AOwner: TComponent);
begin
  inherited CreateNew(AOwner);
  FormStyle := fsMDIForm;
  SetBounds(-1000, -1000, 700, 500);
end;

constructor TMDIChild.Create(AOwner: TComponent);
begin
  inherited CreateNew(AOwner);
  FormStyle := fsMDIChild;
  SetBounds(-40, -30, 900, 600);
end;

procedure TestMDI(const ABackdrop: TDACBackdrop);
var
  LRoot: TMDIRoot;
  LChild: TMDIChild;
  LRequest: TDACBackdropRequest;
  LSession: IDACBackdropSession;
  LClip: TRect;
  LMDIClient: HWND;
begin
  Application.CreateForm(TMDIRoot, LRoot);
  LChild := nil;
  try
    LRoot.Show;
    LChild := TMDIChild.Create(nil);
    LChild.Show;
    LRequest := ABackdrop.CreateRequest(LChild, LChild);
    Require(LRequest.HostWindow = LRoot, 'Janela MDI hospedeira nao foi resolvida.');
    LSession := ABackdrop.BeginBackdrop(nil, LRequest);
    LMDIClient := GetAncestor(LChild.Handle, GA_PARENT);
    GetClientRect(LMDIClient, LClip);
    MapWindowPoints(LMDIClient, 0, LClip, 2);
    Require((LSession.Bounds.Left >= LClip.Left) and (LSession.Bounds.Top >= LClip.Top) and
      (LSession.Bounds.Right <= LClip.Right) and (LSession.Bounds.Bottom <= LClip.Bottom),
      'Mascara MDI ultrapassou viewport nativo.');
    LSession.Close;
  finally LSession := nil; LChild.Free; LRoot.Free; end;
end;

procedure Run;
var
  LBackdrop: TDACBackdrop;
  LHost, LDisabled: TTestDialog;
  LDriver: TDriver;
begin
  Application.Initialize;
  Application.MainFormOnTaskbar := False;
  LBackdrop := TDACBackdrop.Create(nil);
  LHost := TTestDialog.Create(nil);
  LDisabled := TTestDialog.Create(nil);
  LDriver := TDriver.Create;
  try
    Application.OnException := LDriver.Unhandled;
    LDriver.Backdrop := LBackdrop;
    LHost.Show;
    LDisabled.Enabled := False;
    LDisabled.Show;
    Writeln('START geometry'); Flush(Output);
    TestGeometry(LBackdrop, LHost); Writeln('PASS geometry, clipping, events, HWND recreation, DPI'); Flush(Output);
    TestModal(LBackdrop, LHost, LDriver); Writeln('PASS ShowModal, nesting, result, close query, exceptions, message');
    Require(not LDisabled.Enabled, 'Formulario previamente desabilitado foi reabilitado.');
    TestDeferredClose(LBackdrop, LHost); Writeln('PASS deferred close, independent owners');
    TestThreadAndResources(LBackdrop, LHost); Writeln('PASS thread release and repeated cleanup');
    TestStreamingAndPlacement(LBackdrop, LHost); Writeln('PASS streaming, placement, passive focus');
    TestStyles(LBackdrop, LHost);
    TestMDI(LBackdrop); Writeln('PASS MDI clipping and host resolution');
    Writeln('RESULT assertions=', Assertions, ' failures=0');
  finally
    Application.OnException := nil;
    LDriver.Free; LDisabled.Free; LHost.Free; LBackdrop.Free;
  end;
end;

begin
  try Run;
  except on E: Exception do begin Writeln('FAIL ', E.ClassName, ': ', E.Message); ExitCode := 1; end; end;
end.
