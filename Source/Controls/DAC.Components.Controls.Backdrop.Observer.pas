unit DAC.Components.Controls.Backdrop.Observer;

interface

uses
  System.Classes,
  System.Generics.Collections,
  Winapi.Messages,
  Winapi.Windows;

type
  TDACBackdropInvalidated = procedure(AComponent: TComponent) of object;
  TDACBackdropRetain = function: IInterface of object;

  TDACBackdropObserver = class(TComponent)
  private
    FWatched: TList<TComponent>;
    FWindow: HWND;
    FObjectHook: THandle;
    FSystemHook: THandle;
    FPending: Boolean;
    FOnChange: TNotifyEvent;
    FOnInvalidated: TDACBackdropInvalidated;
    FOnRetain: TDACBackdropRetain;
    procedure WindowProc(var AMessage: TMessage);
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor CreateObserver(const AOnChange: TNotifyEvent;
      const AOnInvalidated: TDACBackdropInvalidated; const AOnRetain: TDACBackdropRetain);
    destructor Destroy; override;
    procedure Watch(const AComponent: TComponent);
    procedure QueueUpdate;
    function MatchesWindow(const AWindow: HWND): Boolean;
  end;

implementation

uses
  Vcl.Controls,
  DAC.Components.Controls.Backdrop.Types;

const
  WM_DAC_BACKDROP_UPDATE = WM_APP + 219;

var
  GObservers: TList<TDACBackdropObserver>;

procedure BackdropWinEvent(AHook: THandle; AEvent: DWORD; AWindow: HWND;
  AObject, AChild: Longint; AThread, ATime: DWORD); stdcall;
var
  LObserver: TDACBackdropObserver;
begin
  { OUTOFCONTEXT is delivered on the registering UI thread. Never propagate
    Delphi exceptions across a Windows callback boundary. }
  try
    if (AWindow = 0) or (AObject <> OBJID_WINDOW) or (AChild <> 0) then Exit;
    for LObserver in GObservers do
      if (LObserver.FObjectHook = AHook) or (LObserver.FSystemHook = AHook) then
      begin
        if (AEvent = EVENT_OBJECT_CREATE) or LObserver.MatchesWindow(AWindow) then
          LObserver.QueueUpdate;
        Break;
      end;
  except
    { A notification is advisory; explicit UpdateGeometry remains available. }
  end;
end;

constructor TDACBackdropObserver.CreateObserver(const AOnChange: TNotifyEvent;
  const AOnInvalidated: TDACBackdropInvalidated; const AOnRetain: TDACBackdropRetain);
begin
  inherited Create(nil);
  FWatched := TList<TComponent>.Create;
  FOnChange := AOnChange;
  FOnInvalidated := AOnInvalidated;
  FOnRetain := AOnRetain;
  FWindow := AllocateHWnd(WindowProc);
  GObservers.Add(Self);
  FObjectHook := SetWinEventHook(EVENT_OBJECT_CREATE, EVENT_OBJECT_PARENTCHANGE,
    0, BackdropWinEvent, GetCurrentProcessId, MainThreadID, WINEVENT_OUTOFCONTEXT);
  FSystemHook := SetWinEventHook(EVENT_SYSTEM_MINIMIZESTART, EVENT_SYSTEM_MINIMIZEEND,
    0, BackdropWinEvent, GetCurrentProcessId, MainThreadID, WINEVENT_OUTOFCONTEXT);
  if (FObjectHook = 0) or (FSystemHook = 0) then
    raise EDACBackdrop.Create('Nao foi possivel observar as janelas do backdrop.');
end;

destructor TDACBackdropObserver.Destroy;
var
  LComponent: TComponent;
begin
  GObservers.Remove(Self);
  if FObjectHook <> 0 then UnhookWinEvent(FObjectHook);
  if FSystemHook <> 0 then UnhookWinEvent(FSystemHook);
  if FWindow <> 0 then DeallocateHWnd(FWindow);
  if FWatched <> nil then
    for LComponent in FWatched do LComponent.RemoveFreeNotification(Self);
  FWatched.Free;
  inherited;
end;

function TDACBackdropObserver.MatchesWindow(const AWindow: HWND): Boolean;
var
  LComponent: TComponent;
  LWindow: HWND;
begin
  Result := False;
  for LComponent in FWatched do
    if (LComponent is TWinControl) and TWinControl(LComponent).HandleAllocated then
    begin
      LWindow := TWinControl(LComponent).Handle;
      while (LWindow <> 0) and (LWindow <> GetDesktopWindow) do
      begin
        if LWindow = AWindow then Exit(True);
        LWindow := GetAncestor(LWindow, GA_PARENT);
      end;
    end;
end;

procedure TDACBackdropObserver.Notification(AComponent: TComponent; Operation: TOperation);
var
  LKeepAlive: IInterface;
begin
  inherited;
  if (Operation <> opRemove) or (FWatched = nil) then Exit;
  FWatched.Remove(AComponent);
  if Assigned(FOnRetain) then LKeepAlive := FOnRetain();
  if Assigned(FOnInvalidated) then FOnInvalidated(AComponent);
end;

procedure TDACBackdropObserver.QueueUpdate;
begin
  if FPending then Exit;
  FPending := PostMessage(FWindow, WM_DAC_BACKDROP_UPDATE, 0, 0);
end;

procedure TDACBackdropObserver.Watch(const AComponent: TComponent);
begin
  if (AComponent = nil) or FWatched.Contains(AComponent) then Exit;
  FWatched.Add(AComponent);
  AComponent.FreeNotification(Self);
end;

procedure TDACBackdropObserver.WindowProc(var AMessage: TMessage);
var
  LKeepAlive: IInterface;
begin
  if AMessage.Msg = WM_DAC_BACKDROP_UPDATE then
  begin
    FPending := False;
    if Assigned(FOnRetain) then LKeepAlive := FOnRetain();
    try
      if Assigned(FOnChange) then FOnChange(Self);
    except
      { Keep errors out of the message dispatcher. Public updates still raise. }
    end;
    AMessage.Result := 0;
  end
  else AMessage.Result := DefWindowProc(FWindow, AMessage.Msg, AMessage.WParam, AMessage.LParam);
end;

initialization
  GObservers := TList<TDACBackdropObserver>.Create;
finalization
  GObservers.Free;
end.
