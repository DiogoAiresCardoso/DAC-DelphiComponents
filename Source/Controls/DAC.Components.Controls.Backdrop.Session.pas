unit DAC.Components.Controls.Backdrop.Session;

interface

uses
  System.Classes,
  Vcl.Forms,
  DAC.Components.Controls.Backdrop.Types;

function CreateDACBackdropSession(const AOwner: TComponent;
  const AForeground: TCustomForm; const ARequest: TDACBackdropRequest;
  const AEnabled: Boolean): IDACBackdropSession;
procedure CloseDACBackdropSessions(const AOwner: TComponent);
function DACBackdropSessionCount(const AOwner: TComponent): Integer;
procedure RaiseDACBackdropOpeningException(const ASession: IDACBackdropSession);

implementation

uses
  System.Generics.Collections,
  System.Math,
  System.SysUtils,
  System.Types,
  Winapi.Windows,
  Vcl.Controls,
  DAC.Components.Controls.Backdrop.Geometry,
  DAC.Components.Controls.Backdrop.Observer,
  DAC.Components.Controls.Backdrop.Window;

type
  TBackdropFormAccess = class(TCustomForm);
  IDACBackdropModalSession = interface
    ['{551A3CCF-973E-40BD-86E4-A6498F9E8AC3}']
    procedure RaiseOpeningException;
  end;

  TDACBackdropSession = class(TObject, IInterface, IDACBackdropSession, IDACBackdropModalSession)
  private
    FRefCount: Integer;
    FOwner: TComponent;
    FRequest: TDACBackdropRequest;
    FForeground: TCustomForm;
    FMask: TDACBackdropWindow;
    FObserver: TDACBackdropObserver;
    FPrevious: TDACBackdropSession;
    FPreviousRef: IDACBackdropSession;
    FChildren: Integer;
    FActive: Boolean;
    FClosing: Boolean;
    FClosePending: Boolean;
    FUpdating: Boolean;
    FPrepared: Boolean;
    FOriginalPopupMode: TPopupMode;
    FOriginalPopupParent: TCustomForm;
    FOriginalPosition: TPosition;
    FOriginalOnShow: TNotifyEvent;
    FOpeningException: TObject;
    FOpeningAddress: Pointer;
    FBounds: TRect;
    procedure Open(const AOwner: TComponent; const AForeground: TCustomForm;
      const ARequest: TDACBackdropRequest);
    procedure FinishClose;
    procedure ForceClose;
    procedure ObservedChange(Sender: TObject);
    procedure ObservedDestruction(AComponent: TComponent);
    procedure WatchContext;
    procedure PrepareForeground;
    function Retain: IInterface;
    procedure ReleaseOnUI;
    procedure DialogShow(Sender: TObject);
  protected
    function QueryInterface(const IID: TGUID; out Obj): HResult; stdcall;
    function _AddRef: Integer; stdcall;
    function _Release: Integer; stdcall;
  public
    destructor Destroy; override;
    procedure Close;
    procedure UpdateGeometry;
    function GetActive: Boolean;
    function GetClosePending: Boolean;
    function GetMaskHandle: HWND;
    function GetBounds: TRect;
    procedure RaiseOpeningException;
  end;

var
  GSessions: TList<TDACBackdropSession>;

function TDACBackdropSession.QueryInterface(const IID: TGUID; out Obj): HResult;
begin
  if GetInterface(IID, Obj) then Result := S_OK else Result := E_NOINTERFACE;
end;

function TDACBackdropSession._AddRef: Integer;
begin
  System.TMonitor.Enter(Self);
  try
    Inc(FRefCount);
    Result := FRefCount;
  finally
    System.TMonitor.Exit(Self);
  end;
end;

function TDACBackdropSession._Release: Integer;
var
  LQueueRelease: Boolean;
begin
  LQueueRelease := False;
  System.TMonitor.Enter(Self);
  try
    { Transfer the final worker reference to a queued UI release. Keeping that
      reference alive also prevents resurrection races with native callbacks. }
    if (FRefCount = 1) and (GetCurrentThreadId <> MainThreadID) then
    begin
      LQueueRelease := True;
      Result := 0;
    end
    else
    begin
      Dec(FRefCount);
      Result := FRefCount;
    end;
  finally
    System.TMonitor.Exit(Self);
  end;
  if LQueueRelease then
    TThread.ForceQueue(nil, ReleaseOnUI)
  else if Result = 0 then Destroy;
end;

function TDACBackdropSession.Retain: IInterface;
begin
  Result := Self;
end;

procedure TDACBackdropSession.ReleaseOnUI;
begin
  _Release;
end;

procedure TDACBackdropSession.Open(const AOwner: TComponent;
  const AForeground: TCustomForm; const ARequest: TDACBackdropRequest);
var
  I: Integer;
  LSession: TDACBackdropSession;
begin
  DACBackdropRequireMainThread;
  if (ARequest.HostWindow = nil) or (ARequest.TargetControl = nil) then
    raise EDACBackdrop.Create('Informe a janela hospedeira e o controle de destino.');
  if (csDestroying in ARequest.HostWindow.ComponentState) or
    (csDestroying in ARequest.TargetControl.ComponentState) then
    raise EDACBackdrop.Create('O contexto do backdrop esta sendo destruido.');
  if (AForeground <> nil) and (AForeground.Visible or
    (csDestroying in AForeground.ComponentState) or (AForeground.Parent <> nil) or
    (TBackdropFormAccess(AForeground).FormStyle = fsMDIChild)) then
    raise EDACBackdrop.Create('O dialogo deve estar oculto e ser uma janela independente.');
  if (AForeground = ARequest.HostWindow) or (AForeground = ARequest.TargetControl) then
    raise EDACBackdrop.Create('O dialogo deve ser diferente do contexto de origem.');
  FOwner := AOwner;
  FRequest := ARequest;
  FRequest.HostWindow := DACBackdropHost(ARequest.HostWindow);
  FRequest.TargetControl.HandleNeeded;
  if GetAncestor(FRequest.TargetControl.Handle, GA_ROOT) <> FRequest.HostWindow.Handle then
    raise EDACBackdrop.Create('O controle de destino nao pertence a janela hospedeira.');
  FForeground := AForeground;
  for I := GSessions.Count - 1 downto 0 do
  begin
    LSession := GSessions[I];
    if (AForeground <> nil) and (LSession.FForeground = AForeground) then
      raise EDACBackdrop.Create('O dialogo ja possui uma sessao de backdrop.');
    if (FPrevious = nil) and
      (LSession.FForeground = FRequest.HostWindow) and LSession.FActive then
    begin
      FPrevious := LSession;
      FPreviousRef := LSession;
      Inc(LSession.FChildren);
    end;
  end;
  FObserver := TDACBackdropObserver.CreateObserver(ObservedChange,
    ObservedDestruction, Retain);
  FMask := TDACBackdropWindow.CreateMask(FRequest);
  GSessions.Add(Self);
  FActive := True;
  WatchContext;
  UpdateGeometry;
  PrepareForeground;
end;

procedure TDACBackdropSession.PrepareForeground;
var
  LArea: TRect;
  LWorkArea: TRect;
  LLeft, LTop: Integer;
begin
  if FForeground = nil then Exit;
  FOriginalPopupMode := TBackdropFormAccess(FForeground).PopupMode;
  FOriginalPopupParent := TBackdropFormAccess(FForeground).PopupParent;
  FOriginalPosition := TBackdropFormAccess(FForeground).Position;
  FOriginalOnShow := TBackdropFormAccess(FForeground).OnShow;
  FPrepared := True;
  TBackdropFormAccess(FForeground).OnShow := DialogShow;
  FObserver.Watch(FOriginalPopupParent);
  TBackdropFormAccess(FForeground).PopupMode := pmExplicit;
  TBackdropFormAccess(FForeground).PopupParent := FMask;
  if FRequest.Placement = dbpPreserve then Exit;
  LArea := FBounds;
  if (FRequest.Placement = dbpCenterHost) or IsRectEmpty(LArea) then
    GetWindowRect(FRequest.HostWindow.Handle, LArea);
  LWorkArea := Screen.MonitorFromRect(LArea, mdNearest).WorkareaRect;
  LLeft := LArea.Left + (LArea.Width - FForeground.Width) div 2;
  LTop := LArea.Top + (LArea.Height - FForeground.Height) div 2;
  LLeft := Max(LWorkArea.Left, Min(LLeft, LWorkArea.Right - FForeground.Width));
  LTop := Max(LWorkArea.Top, Min(LTop, LWorkArea.Bottom - FForeground.Height));
  TBackdropFormAccess(FForeground).Position := poDesigned;
  FForeground.SetBounds(LLeft, LTop, FForeground.Width, FForeground.Height);
end;

procedure TDACBackdropSession.WatchContext;
var
  LControl: TWinControl;
begin
  FObserver.Watch(FRequest.HostWindow);
  FObserver.Watch(FForeground);
  LControl := FRequest.TargetControl;
  while LControl <> nil do
  begin
    FObserver.Watch(LControl);
    LControl := LControl.Parent;
  end;
end;

procedure TDACBackdropSession.ObservedChange(Sender: TObject);
begin
  if (FOpeningException <> nil) and (FForeground <> nil) then
    FForeground.ModalResult := mrCancel;
  UpdateGeometry;
end;

procedure TDACBackdropSession.DialogShow(Sender: TObject);
begin
  try
    if Assigned(FOriginalOnShow) then FOriginalOnShow(Sender);
  except
    { OnShow runs inside a VCL window-message dispatcher, which normally
      consumes exceptions. Retain this failure, close through ShowModal's
      regular CloseQuery path, then rethrow after ShowModal has unwound. }
    if FOpeningException = nil then
    begin
      FOpeningException := AcquireExceptionObject;
      FOpeningAddress := ExceptAddr;
    end;
    if FObserver <> nil then FObserver.QueueUpdate;
  end;
end;

procedure TDACBackdropSession.RaiseOpeningException;
var
  LException: TObject;
begin
  if FOpeningException = nil then Exit;
  LException := FOpeningException;
  FOpeningException := nil;
  raise LException at FOpeningAddress;
end;

procedure TDACBackdropSession.ObservedDestruction(AComponent: TComponent);
var
  LInvalid: Boolean;
begin
  LInvalid := False;
  if AComponent = FOriginalPopupParent then FOriginalPopupParent := nil;
  if AComponent = FForeground then
  begin
    FForeground := nil;
    LInvalid := True;
  end;
  if AComponent = FRequest.TargetControl then
  begin
    FRequest.TargetControl := nil;
    LInvalid := True;
  end;
  if AComponent = FRequest.HostWindow then
  begin
    FRequest.HostWindow := nil;
    LInvalid := True;
  end;
  if LInvalid then ForceClose
  else if FObserver <> nil then FObserver.QueueUpdate;
end;

procedure TDACBackdropSession.UpdateGeometry;
var
  LBounds: TRect;
begin
  DACBackdropRequireMainThread;
  if not FActive or FClosing or FUpdating then Exit;
  FUpdating := True;
  try
    WatchContext;
    if DACBackdropVisibleBounds(FRequest, LBounds) then
    begin
      FBounds := LBounds;
      FMask.ShowMask(LBounds);
    end
    else
    begin
      FBounds := TRect.Empty;
      FMask.HideMask;
    end;
  finally
    FUpdating := False;
  end;
end;

procedure TDACBackdropSession.Close;
begin
  DACBackdropRequireMainThread;
  if not FActive or FClosing then Exit;
  if FChildren > 0 then FClosePending := True
  else FinishClose;
end;

procedure TDACBackdropSession.FinishClose;
var
  LPrevious: TDACBackdropSession;
  LPreviousRef: IDACBackdropSession;
  LCurrentShow, LOurShow: TNotifyEvent;
  LNativeOwner: HWND;
begin
  if FClosing then Exit;
  FClosing := True;
  try
    FActive := False;
    FClosePending := False;
    if GSessions <> nil then GSessions.Remove(Self);
    { Restore the VCL owner chain before destroying the native owner window.
      A live dialog must never remain owned by a mask being destroyed. }
    if FPrepared and (FForeground <> nil) then
    begin
      try
        LCurrentShow := TBackdropFormAccess(FForeground).OnShow;
        LOurShow := DialogShow;
        if (TMethod(LCurrentShow).Code = TMethod(LOurShow).Code) and
          (TMethod(LCurrentShow).Data = TMethod(LOurShow).Data) then
          TBackdropFormAccess(FForeground).OnShow := FOriginalOnShow;
        TBackdropFormAccess(FForeground).PopupParent := FOriginalPopupParent;
        TBackdropFormAccess(FForeground).PopupMode := FOriginalPopupMode;
        TBackdropFormAccess(FForeground).Position := FOriginalPosition;
      except
        { An overridden CreateWnd may itself fail during restoration. Detach
          any surviving native dialog before destroying its mask owner, and
          preserve the exception from the original opening operation. }
        if FForeground.HandleAllocated then
        begin
          LNativeOwner := 0;
          if (FOriginalPopupParent <> nil) and FOriginalPopupParent.HandleAllocated then
            LNativeOwner := FOriginalPopupParent.Handle
          else if (FRequest.HostWindow <> nil) and FRequest.HostWindow.HandleAllocated then
            LNativeOwner := FRequest.HostWindow.Handle;
          SetWindowLongPtr(FForeground.Handle, GWLP_HWNDPARENT, NativeInt(LNativeOwner));
        end;
      end;
    end;
  finally
    FPrepared := False;
    FreeAndNil(FObserver);
    FreeAndNil(FMask);
    FBounds := TRect.Empty;
    FOwner := nil;
    FForeground := nil;
    FRequest.HostWindow := nil;
    FRequest.TargetControl := nil;
    LPrevious := FPrevious;
    LPreviousRef := FPreviousRef;
    FPrevious := nil;
    FPreviousRef := nil;
    if LPrevious <> nil then
    begin
      Dec(LPrevious.FChildren);
      if LPrevious.FClosePending and (LPrevious.FChildren = 0) then
        LPrevious.FinishClose;
    end;
    FClosing := False;
  end;
end;

procedure TDACBackdropSession.ForceClose;
var
  I: Integer;
  LChild: TDACBackdropSession;
  LKeepAlive: IDACBackdropSession;
begin
  if FClosing or ((not FActive) and (FMask = nil) and
    (FObserver = nil) and (FPrevious = nil)) then Exit;
  I := GSessions.Count - 1;
  while I >= 0 do
  begin
    if I >= GSessions.Count then I := GSessions.Count - 1;
    if I < 0 then Break;
    LChild := GSessions[I];
    if LChild.FPrevious = Self then
    begin
      LKeepAlive := LChild;
      LChild.ForceClose;
    end;
    Dec(I);
  end;
  FinishClose;
end;

destructor TDACBackdropSession.Destroy;
begin
  { Creation failures and finalization must not replace the caller's exception. }
  try ForceClose; except end;
  FOpeningException.Free;
  inherited;
end;

function TDACBackdropSession.GetActive: Boolean;
begin
  DACBackdropRequireMainThread;
  Result := FActive;
end;

function TDACBackdropSession.GetClosePending: Boolean;
begin
  DACBackdropRequireMainThread;
  Result := FClosePending;
end;

function TDACBackdropSession.GetMaskHandle: HWND;
begin
  DACBackdropRequireMainThread;
  Result := 0;
  if (FMask <> nil) and FMask.HandleAllocated then Result := FMask.Handle;
end;

function TDACBackdropSession.GetBounds: TRect;
begin
  DACBackdropRequireMainThread;
  Result := FBounds;
end;

function CreateDACBackdropSession(const AOwner: TComponent;
  const AForeground: TCustomForm; const ARequest: TDACBackdropRequest;
  const AEnabled: Boolean): IDACBackdropSession;
var
  LSession: TDACBackdropSession;
begin
  DACBackdropRequireMainThread;
  LSession := TDACBackdropSession.Create;
  Result := LSession;
  if AEnabled then LSession.Open(AOwner, AForeground, ARequest);
end;

procedure CloseDACBackdropSessions(const AOwner: TComponent);
var
  I: Integer;
  LKeepAlive: IDACBackdropSession;
begin
  DACBackdropRequireMainThread;
  I := GSessions.Count - 1;
  while I >= 0 do
  begin
    if I >= GSessions.Count then I := GSessions.Count - 1;
    if I < 0 then Break;
    if GSessions[I].FOwner = AOwner then
    begin
      LKeepAlive := GSessions[I];
      GSessions[I].ForceClose;
    end;
    Dec(I);
  end;
end;

function DACBackdropSessionCount(const AOwner: TComponent): Integer;
var
  LSession: TDACBackdropSession;
begin
  DACBackdropRequireMainThread;
  Result := 0;
  for LSession in GSessions do
    if LSession.FOwner = AOwner then Inc(Result);
end;

procedure RaiseDACBackdropOpeningException(const ASession: IDACBackdropSession);
var
  LModalSession: IDACBackdropModalSession;
begin
  if Supports(ASession, IDACBackdropModalSession, LModalSession) then
    LModalSession.RaiseOpeningException;
end;

initialization
  GSessions := TList<TDACBackdropSession>.Create;
finalization
  { Components normally close sessions before this point. Close any surviving
    handles without freeing dialogs or depending on final interface releases. }
  while GSessions.Count > 0 do GSessions.Last.ForceClose;
  GSessions.Free;
  GSessions := nil;
end.
