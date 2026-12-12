unit Demo.Confirmacao;

interface

uses
  System.Classes,
  System.UITypes,
  Vcl.Controls,
  Vcl.Forms,
  DAC.Components.Controls.Button,
  DAC.Components.Controls.Container,
  DAC.Components.Controls.Feedback;

type
  TConfirmacaoPedido = class(TForm)
    Conteudo: TDACContainer;
    Mensagem: TDACModalDialog;
    Cancelar: TDACButton;
    Enviar: TDACButton;
    procedure CancelarClick(Sender: TObject);
    procedure EnviarClick(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
  end;

implementation

uses
  DAC.Components.DesignSystem.Theme;

{$R *.dfm}

constructor TConfirmacaoPedido.Create(AOwner: TComponent);
begin
  inherited;
  // A modal form is a separate visual tree from the gallery.
  Conteudo.ThemeMode := TDACThemeManager.ApplicationMode;
  Conteudo.CornerRadius := 0;
  Conteudo.BorderWidth := 0;
end;

procedure TConfirmacaoPedido.CancelarClick(Sender: TObject);
begin
  ModalResult := mrCancel;
end;

procedure TConfirmacaoPedido.EnviarClick(Sender: TObject);
begin
  ModalResult := mrOk;
end;

end.
