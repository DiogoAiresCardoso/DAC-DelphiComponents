object ConfirmacaoPedido: TConfirmacaoPedido
  Left = 0
  Top = 0
  BorderStyle = bsDialog
  Caption = 'Revisar pedido'
  ClientHeight = 192
  ClientWidth = 456
  Position = poOwnerFormCenter
  Scaled = False
  PixelsPerInch = 96
  TextHeight = 15
  object Conteudo: TDACContainer
    Left = 0
    Top = 0
    Width = 456
    Height = 192
    Align = alClient
    ShowHeader = False
    ContentPadding = 0
    CornerRadius = 0
    BorderWidth = 0
    object Mensagem: TDACModalDialog
      Left = 20
      Top = 18
      Width = 416
      Height = 92
      Status = mssInfo
      TitleText = 'Confirmar envio'
      MessageText = 'Deseja enviar o pedido para separa'#231#227'o?'
    end
    object Cancelar: TDACButton
      Left = 164
      Top = 132
      Width = 128
      Height = 38
      Caption = 'Cancelar'
      Kind = mbkSecondary
      OnClick = CancelarClick
    end
    object Enviar: TDACButton
      Left = 308
      Top = 132
      Width = 128
      Height = 38
      Caption = 'Enviar'
      Kind = mbkPrimary
      ShowIcon = True
      IconKind = mikCheck
      OnClick = EnviarClick
    end
  end
end
