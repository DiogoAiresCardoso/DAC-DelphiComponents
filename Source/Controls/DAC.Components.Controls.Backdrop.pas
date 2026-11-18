unit DAC.Components.Controls.Backdrop;

interface

uses
  System.Classes,
  System.UITypes,
  Vcl.Controls,
  Vcl.Dialogs,
  Vcl.Forms,
  Vcl.Graphics,
  DAC.Components.Controls.Backdrop.Types,
  DAC.Components.DesignSystem.BackdropTokens;

type
  TDACBackdrop = class(TComponent)
  private
    FEnabled: Boolean;
    FColor: TColor;
    FOpacity: Byte;
    FCoverage: TDACBackdropCoverage;
    FPlacement: TDACBackdropPlacement;
    function GetActiveSessionCount: Integer;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function CreateRequest(AHostWindow: TCustomForm;
      ATargetControl: TWinControl = nil): TDACBackdropRequest;
    function BeginBackdrop(AForeground: TCustomForm;
      const ARequest: TDACBackdropRequest): IDACBackdropSession;
    function ShowModalWithBackdrop(ADialog: TCustomForm;
      const ARequest: TDACBackdropRequest): TModalResult;
    function MessageDialog(const AMessage: string; const AType: TMsgDlgType;
      const AButtons: TMsgDlgButtons; const ARequest: TDACBackdropRequest): TModalResult;
    procedure CloseAll;
    property ActiveSessionCount: Integer read GetActiveSessionCount;
  published
    property Enabled: Boolean read FEnabled write FEnabled default True;
    property Color: TColor read FColor write FColor default DACBackdropDefaultColor;
    property Opacity: Byte read FOpacity write FOpacity default DACBackdropDefaultOpacity;
    property Coverage: TDACBackdropCoverage read FCoverage write FCoverage default dbcClient;
    property Placement: TDACBackdropPlacement read FPlacement write FPlacement default dbpPreserve;
  end;

implementation

uses
  DAC.Components.Controls.Backdrop.Geometry,
  DAC.Components.Controls.Backdrop.Session;

constructor TDACBackdrop.Create(AOwner: TComponent);
begin
  inherited;
  FEnabled := True;
  FColor := DACBackdropDefaultColor;
  FOpacity := DACBackdropDefaultOpacity;
end;

destructor TDACBackdrop.Destroy;
begin
  try CloseAll; except end;
  inherited;
end;

function TDACBackdrop.CreateRequest(AHostWindow: TCustomForm;
  ATargetControl: TWinControl): TDACBackdropRequest;
begin
  DACBackdropRequireMainThread;
  Result.HostWindow := DACBackdropHost(AHostWindow);
  if ATargetControl = nil then ATargetControl := AHostWindow;
  Result.TargetControl := ATargetControl;
  Result.Color := FColor;
  Result.Opacity := FOpacity;
  Result.Coverage := FCoverage;
  Result.Placement := FPlacement;
end;

function TDACBackdrop.BeginBackdrop(AForeground: TCustomForm;
  const ARequest: TDACBackdropRequest): IDACBackdropSession;
begin
  Result := CreateDACBackdropSession(Self, AForeground, ARequest, FEnabled);
end;

function TDACBackdrop.ShowModalWithBackdrop(ADialog: TCustomForm;
  const ARequest: TDACBackdropRequest): TModalResult;
var
  LSession: IDACBackdropSession;
begin
  DACBackdropRequireMainThread;
  if ADialog = nil then raise EDACBackdrop.Create('Informe o dialogo a apresentar.');
  LSession := BeginBackdrop(ADialog, ARequest);
  try
    Result := ADialog.ShowModal;
    RaiseDACBackdropOpeningException(LSession);
  finally
    { Release invokes non-throwing cleanup, preserving an OnShow exception. }
    LSession := nil;
  end;
end;

function TDACBackdrop.MessageDialog(const AMessage: string; const AType: TMsgDlgType;
  const AButtons: TMsgDlgButtons; const ARequest: TDACBackdropRequest): TModalResult;
var
  LDialog: TForm;
begin
  DACBackdropRequireMainThread;
  LDialog := CreateMessageDialog(AMessage, AType, AButtons);
  try
    Result := ShowModalWithBackdrop(LDialog, ARequest);
  finally
    LDialog.Free;
  end;
end;

procedure TDACBackdrop.CloseAll;
begin
  CloseDACBackdropSessions(Self);
end;

function TDACBackdrop.GetActiveSessionCount: Integer;
begin
  Result := DACBackdropSessionCount(Self);
end;

end.
