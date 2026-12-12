program Demo;

uses
  System.SysUtils,
  Vcl.Forms,
  MidasLib,
  DAC.Components.DesignSystem.Theme,
  Demo.Confirmacao in 'Demo.Confirmacao.pas' {ConfirmacaoPedido},
  Demo.Dados in 'Demo.Dados.pas',
  Demo.ValidacaoSkia in 'Demo.ValidacaoSkia.pas',
  Demo.Principal in 'Demo.Principal.pas' {Form1};

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  TDACThemeManager.SetApplicationMode(dtmLight);
  Application.CreateForm(TForm1, Form1);
  if FindCmdLineSwitch('validar-skia') then
    try
      ValidarGaleria(Form1);
    finally
      FreeAndNil(Form1);
    end
  else
    Application.Run;
end.
