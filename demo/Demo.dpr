program Demo;

uses
  System.SysUtils,
  Vcl.Forms,
  MidasLib,
  DAC.Components.DesignSystem.Theme,
  DAC.Components.TitleBarLayout,
  DAC.Components.WindowManager,
  Demo.Icone in 'Demo.Icone.pas',
  Demo.ValidacaoJanela in 'Demo.ValidacaoJanela.pas',
  Demo.Confirmacao in 'Demo.Confirmacao.pas' {ConfirmacaoPedido},
  Demo.Dados in 'Demo.Dados.pas',
  Demo.ValidacaoSkia in 'Demo.ValidacaoSkia.pas',
  Demo.Principal in 'Demo.Principal.pas' {Form1};

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  TDACThemeManager.SetApplicationMode(dtmLight);
  AplicarIconeDaGaleria;
  if FindCmdLineSwitch('janela-nativa') then
    TDACWindowManager.Install(dwmNative)
  else if not FindCmdLineSwitch('janela-sistema') then
    TDACWindowManager.Install(dwmSkia, GalleryBranding);
  try
    Application.CreateForm(TForm1, Form1);
    TDACWindowManager.Refresh;
    Form1.ConfigureGalleryTitle;
    if FindCmdLineSwitch('validar-skia') then
      try
        ValidarGaleria(Form1);
      finally
        FreeAndNil(Form1);
      end
    else
      Application.Run;
  finally
    TDACWindowManager.Uninstall;
  end;
end.
