unit DAC.Components.Controls.Backdrop.Types;

interface

uses
  System.SysUtils,
  System.Types,
  Winapi.Windows,
  Vcl.Controls,
  Vcl.Forms,
  Vcl.Graphics;

type
  EDACBackdrop = class(Exception);
  TDACBackdropCoverage = (dbcClient, dbcWindow);
  TDACBackdropPlacement = (dbpPreserve, dbpCenterTarget, dbpCenterHost);

  TDACBackdropRequest = record
    HostWindow: TCustomForm;
    TargetControl: TWinControl;
    Color: TColor;
    Opacity: Byte;
    Coverage: TDACBackdropCoverage;
    Placement: TDACBackdropPlacement;
  end;

  IDACBackdropSession = interface
    ['{CFEB4971-A764-48DC-A829-80C0737CBE5F}']
    procedure Close;
    procedure UpdateGeometry;
    function GetActive: Boolean;
    function GetClosePending: Boolean;
    function GetMaskHandle: HWND;
    function GetBounds: TRect;
    property Active: Boolean read GetActive;
    property ClosePending: Boolean read GetClosePending;
    { Read-only native diagnostics; callers must not destroy/modify this HWND. }
    property MaskHandle: HWND read GetMaskHandle;
    property Bounds: TRect read GetBounds;
  end;

procedure DACBackdropRequireMainThread;

implementation

uses
  System.Classes;

procedure DACBackdropRequireMainThread;
begin
  if GetCurrentThreadId <> MainThreadID then
    raise EDACBackdrop.Create('Backdrop deve ser utilizado na thread principal.');
end;

end.
