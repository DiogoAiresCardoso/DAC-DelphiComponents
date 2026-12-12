unit DAC.Components.WindowDiscovery;

interface

uses
  Winapi.Windows, Vcl.Forms;

type
  TDACWindowFound = procedure(AForm: TCustomForm; W: HWND) of object;

procedure StartDACWindowDiscovery(const AFound: TDACWindowFound);
procedure StopDACWindowDiscovery;
procedure VisitDACWindows(const AFound: TDACWindowFound);

implementation

uses
  System.Classes, System.SysUtils, Winapi.Messages, Vcl.Controls;

var
  ThreadObserver: HHOOK;
  OnFound: TDACWindowFound;

procedure InspectWindow(W: HWND; const AFound: TDACWindowFound);
var
  Style: NativeInt;
  C: TWinControl;
begin
  if (W = 0) or not Assigned(AFound) then Exit;
  Style := GetWindowLongPtr(W, GWL_STYLE);
  if ((Style and WS_CHILD) <> 0) or ((Style and WS_CAPTION) <> WS_CAPTION) then Exit;
  if GetWindowThreadProcessId(W, nil) <> MainThreadID then Exit;
  C := FindControl(W);
  if not (C is TCustomForm) or (C.Parent <> nil) or
    (C.ComponentState * [csDesigning, csDestroying, csLoading] <> []) or
    not C.HandleAllocated or (C.Handle <> W) or
    (TCustomForm(C).BorderStyle = bsNone) then Exit;
  AFound(TCustomForm(C), W);
end;

// Synchronous on the VCL thread only. Use the result of WM_CREATE, not a
// pointer to a form still being constructed. Skip every unrelated message
// before touching any window. Showing retries forms loaded from a DFM.
function WindowCreated(Code: Integer; W: WPARAM; L: LPARAM): LRESULT; stdcall;
var
  M: PCWPRetStruct;
begin
  if (Code = HC_ACTION) and (L <> 0) then
  begin
    M := Pointer(L);
    if (M.message = WM_CREATE) or (M.message = WM_SHOWWINDOW) or
      (M.message = WM_WINDOWPOSCHANGING) then
      try
        if ((M.message = WM_CREATE) and (M.lResult = 0)) or
          ((M.message = WM_SHOWWINDOW) and (M.wParam <> 0)) or
          ((M.message = WM_WINDOWPOSCHANGING) and (M.lParam <> 0) and
            ((PWindowPos(M.lParam).flags and SWP_SHOWWINDOW) <> 0)) then
          InspectWindow(M.hwnd, OnFound);
      except
        on E: Exception do OutputDebugString(PChar('DAC window discovery: ' + E.Message));
      end;
  end;
  Result := CallNextHookEx(ThreadObserver, Code, W, L);
end;

procedure StartDACWindowDiscovery(const AFound: TDACWindowFound);
begin
  if ThreadObserver <> 0 then Exit;
  OnFound := AFound;
  ThreadObserver := SetWindowsHookEx(WH_CALLWNDPROCRET, @WindowCreated, 0, MainThreadID);
  if ThreadObserver = 0 then RaiseLastOSError;
end;

procedure StopDACWindowDiscovery;
begin
  OnFound := nil;
  if ThreadObserver <> 0 then UnhookWindowsHookEx(ThreadObserver);
  ThreadObserver := 0;
end;

procedure VisitDACWindows(const AFound: TDACWindowFound);
var
  I: Integer;
  F: TCustomForm;
begin
  for I := Screen.CustomFormCount-1 downto 0 do
  begin
    if I >= Screen.CustomFormCount then Continue;
    F := Screen.CustomForms[I];
    if F.HandleAllocated then InspectWindow(F.Handle, AFound);
  end;
end;

end.
