unit DAC.Components.Hooks.Register;

interface

procedure RegisterDACComponentStyleHooks;
procedure UnregisterDACComponentStyleHooks;

implementation

uses
  Vcl.Themes,
  DAC.Components.Controls.DBGrid,
  DAC.Components.Controls.ScrollContainer,
  DAC.Components.Hooks.DBGridScroll,
  DAC.Components.Hooks.ScrollContainer;

var
  GHooksRegistered: Boolean;

procedure UnregisterScrollContainerHook;
begin
  TCustomStyleEngine.UnRegisterStyleHook(TDACScrollContainer,
    TDACScrollContainerStyleHook);
end;

procedure RegisterDACComponentStyleHooks;
begin
  if GHooksRegistered then
    Exit;

  // Normal painting and invalidation belong to each control. Keep only
  // the non-client adapters for hosts that opt in to styled scrollbars.
  TCustomStyleEngine.RegisterStyleHook(TDACScrollContainer,
    TDACScrollContainerStyleHook);
  try
    TCustomStyleEngine.RegisterStyleHook(TDACDBGrid,
      TDACDBGridScrollStyleHook);
  except
    UnregisterScrollContainerHook;
    raise;
  end;
  GHooksRegistered := True;
end;

procedure UnregisterDACComponentStyleHooks;
begin
  if not GHooksRegistered then
    Exit;

  TCustomStyleEngine.UnRegisterStyleHook(TDACDBGrid,
    TDACDBGridScrollStyleHook);
  UnregisterScrollContainerHook;
  GHooksRegistered := False;
end;

initialization
  RegisterDACComponentStyleHooks;

finalization
  UnregisterDACComponentStyleHooks;

end.

