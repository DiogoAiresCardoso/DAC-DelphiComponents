program DACBackdropDemo;

uses
  Vcl.Forms,
  System.SysUtils,
  MidasLib,
  DAC.Components.Controls.Register,
  DAC.Components.Hooks.Register,
  Backdrop.Demo.Main in '..\demo\Backdrop.Demo.Main.pas';

{$R '..\Build\Backdrop\Resources\DACBackdropDemo.res'}

var
  DemoForm: TBackdropDemoForm;
begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.Title := 'DAC Backdrop';
  Application.CreateForm(TBackdropDemoForm, DemoForm);
  if FindCmdLineSwitch('smoke') then
  begin
    DemoForm.Show;
    Application.ProcessMessages;
    DemoForm.Close;
  end
  else Application.Run;
end.
