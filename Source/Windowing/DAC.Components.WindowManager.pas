unit DAC.Components.WindowManager;

interface

uses
  Vcl.Forms, DAC.Components.TitleBarLayout, DAC.Components.WindowSession;

type
  TDACWindowBranding = DAC.Components.WindowSession.TDACWindowBranding;
  TDACWindowInfo = DAC.Components.WindowSession.TDACWindowInfo;
  TDACWindowFilter = reference to function(AForm: TCustomForm): Boolean;

  // Opt in once in the DPR. No design-time registration or per-form setup.
  TDACWindowManager = class sealed
  public
    class procedure Install(AMode: TDACWindowMode = dwmNative;
      const AFilter: TDACWindowFilter = nil); overload; static;
    class procedure Install(AMode: TDACWindowMode; const ABranding: TDACWindowBranding;
      const AFilter: TDACWindowFilter = nil); overload; static;
    class procedure Uninstall; static;
    class procedure SetMode(AMode: TDACWindowMode); static;
    class procedure Refresh; static;
    class function SessionCount: Integer; static;
    class function TryGetInfo(AForm: TCustomForm; out AInfo: TDACWindowInfo): Boolean; static;
  end;

implementation

uses
  System.Classes, System.SysUtils, System.Generics.Collections, Winapi.Windows,
  DAC.Components.DesignSystem.Theme, DAC.Components.WindowDiscovery;

type
  TDACWindowService = class
  private
    FWindows: TDictionary<HWND, IDACWindowSession>;
    FOwner: TComponent;
    FMode: TDACWindowMode;
    FFilter: TDACWindowFilter;
    FBranding: TDACWindowBranding;
    FGeneration: Cardinal;
    FStopping: Boolean;
    procedure Found(AForm: TCustomForm; W: HWND);
    procedure Released(W: HWND);
    procedure ThemeChanged(Sender: TObject);
  public
    constructor Create(AMode: TDACWindowMode; const AFilter: TDACWindowFilter);
    destructor Destroy; override;
    procedure Start;
  end;

var
  Service: TDACWindowService;

procedure RequireUI;
begin
  if not TDACThemeManager.IsUiThread then
    raise EInvalidOperation.Create('WindowManager requer a thread principal da VCL.');
end;

constructor TDACWindowService.Create(AMode: TDACWindowMode; const AFilter: TDACWindowFilter);
begin
  inherited Create;
  FWindows := TDictionary<HWND, IDACWindowSession>.Create;
  FMode := AMode;
  FFilter := AFilter;
  // A private listener key preserves every application and form subscription.
  FOwner := TComponent.Create(nil);
end;

procedure TDACWindowService.Start;
begin
  TDACThemeManager.RegisterListener(FOwner, ThemeChanged);
  StartDACWindowDiscovery(Found);
  VisitDACWindows(Found);
end;

destructor TDACWindowService.Destroy;
var
  S: IDACWindowSession;
begin
  FStopping := True;
  StopDACWindowDiscovery;
  if FOwner <> nil then TDACThemeManager.UnregisterListener(FOwner);
  if FWindows <> nil then
    for S in FWindows.Values.ToArray do S.Detach;
  FWindows.Free;
  FOwner.Free;
  inherited;
end;

procedure TDACWindowService.Found(AForm: TCustomForm; W: HWND);
var
  S: IDACWindowSession;
begin
  if FStopping or FWindows.ContainsKey(W) then Exit;
  if Assigned(FFilter) and not FFilter(AForm) then Exit;
  Inc(FGeneration);
  S := CreateWindowSession(W, FGeneration, Released, FBranding);
  FWindows.Add(W, S);
  if not S.Attach then
  begin
    FWindows.Remove(W);
    OutputDebugString('DAC window: SetWindowSubclass failed');
    Exit;
  end;
  S.Refresh(FMode);
end;

procedure TDACWindowService.Released(W: HWND);
begin
  FWindows.Remove(W);
end;

procedure TDACWindowService.ThemeChanged(Sender: TObject);
var
  S: IDACWindowSession;
begin
  if FStopping then Exit;
  for S in FWindows.Values.ToArray do S.Refresh(FMode);
end;

class procedure TDACWindowManager.Install(AMode: TDACWindowMode;
  const AFilter: TDACWindowFilter);
begin
  Install(AMode, Default(TDACWindowBranding), AFilter);
end;

class procedure TDACWindowManager.Install(AMode: TDACWindowMode;
  const ABranding: TDACWindowBranding; const AFilter: TDACWindowFilter);
begin
  RequireUI;
  if Service <> nil then Exit;
  Service := TDACWindowService.Create(AMode, AFilter);
  try
    Service.FBranding := ABranding;
    Service.Start;
  except
    on E: Exception do
    begin
      FreeAndNil(Service);
      OutputDebugString(PChar('DAC window service: ' + E.Message));
    end;
  end;
end;

class procedure TDACWindowManager.Uninstall;
begin
  RequireUI;
  FreeAndNil(Service);
end;

class procedure TDACWindowManager.Refresh;
begin
  RequireUI;
  if Service = nil then Exit;
  VisitDACWindows(Service.Found);
  Service.ThemeChanged(nil);
end;

class procedure TDACWindowManager.SetMode(AMode: TDACWindowMode);
begin
  RequireUI;
  if Service = nil then Exit;
  Service.FMode := AMode;
  Refresh;
end;

class function TDACWindowManager.SessionCount: Integer;
begin
  RequireUI;
  if Service = nil then Exit(0);
  Result := Service.FWindows.Count;
end;

class function TDACWindowManager.TryGetInfo(AForm: TCustomForm;
  out AInfo: TDACWindowInfo): Boolean;
var
  S: IDACWindowSession;
begin
  RequireUI;
  AInfo := Default(TDACWindowInfo);
  Result := (Service <> nil) and Assigned(AForm) and AForm.HandleAllocated and
    Service.FWindows.TryGetValue(AForm.Handle, S);
  if Result then AInfo := S.Info;
end;

end.
