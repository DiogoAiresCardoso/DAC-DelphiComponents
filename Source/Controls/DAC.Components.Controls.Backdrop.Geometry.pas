unit DAC.Components.Controls.Backdrop.Geometry;

interface

uses
  System.Types,
  Vcl.Controls,
  Vcl.Forms,
  DAC.Components.Controls.Backdrop.Types;

function DACBackdropHost(const AForm: TCustomForm): TCustomForm;
function DACBackdropVisibleBounds(const ARequest: TDACBackdropRequest;
  out ABounds: TRect): Boolean;

implementation

uses
  System.Classes,
  Winapi.Windows;

function DACBackdropHost(const AForm: TCustomForm): TCustomForm;
var
  LRoot: HWND;
  LControl: TWinControl;
begin
  Result := AForm;
  if AForm = nil then Exit;
  DACBackdropRequireMainThread;
  AForm.HandleNeeded;
  LRoot := GetAncestor(AForm.Handle, GA_ROOT);
  LControl := FindControl(LRoot);
  if LControl is TCustomForm then
    Result := TCustomForm(LControl);
end;

function ClientScreenRect(const AControl: TWinControl): TRect;
begin
  GetClientRect(AControl.Handle, Result);
  MapWindowPoints(AControl.Handle, 0, Result, 2);
end;

function DACBackdropVisibleBounds(const ARequest: TDACBackdropRequest;
  out ABounds: TRect): Boolean;
var
  LAncestor: HWND;
  LClip: TRect;
begin
  Result := False;
  ABounds := TRect.Empty;
  if (ARequest.HostWindow = nil) or (ARequest.TargetControl = nil) then Exit;
  if (csDestroying in ARequest.HostWindow.ComponentState) or
    (csDestroying in ARequest.TargetControl.ComponentState) then Exit;
  if not ARequest.HostWindow.HandleAllocated or
    not ARequest.TargetControl.HandleAllocated then Exit;
  if not IsWindowVisible(ARequest.HostWindow.Handle) or
    IsIconic(ARequest.HostWindow.Handle) or
    not IsWindowVisible(ARequest.TargetControl.Handle) or
    IsIconic(ARequest.TargetControl.Handle) then Exit;
  if GetAncestor(ARequest.TargetControl.Handle, GA_ROOT) <>
    ARequest.HostWindow.Handle then Exit;
  if ARequest.Coverage = dbcWindow then
    GetWindowRect(ARequest.TargetControl.Handle, ABounds)
  else
    ABounds := ClientScreenRect(ARequest.TargetControl);
  { Native ancestors also include the MDI client, which has no corresponding
    VCL Parent in the usual fsMDIChild configuration. }
  LAncestor := GetAncestor(ARequest.TargetControl.Handle, GA_PARENT);
  while (LAncestor <> 0) and (LAncestor <> GetDesktopWindow) do
  begin
    if not IsWindowVisible(LAncestor) or IsIconic(LAncestor) then Exit;
    GetClientRect(LAncestor, LClip);
    MapWindowPoints(LAncestor, 0, LClip, 2);
    if not IntersectRect(ABounds, ABounds, LClip) then Exit;
    LAncestor := GetAncestor(LAncestor, GA_PARENT);
  end;
  Result := not IsRectEmpty(ABounds);
  if not Result then ABounds := TRect.Empty;
end;

end.
