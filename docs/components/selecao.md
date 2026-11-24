# Controles de seleção

[Catálogo da DAC](../../README.md#catálogo-de-componentes) · [Instalação](instalacao.md)

`TDACCheckBox`, `TDACRadioButton` e `TDACToggleSwitch` compartilham `Checked`, `ReadOnly` e `OnChange`. Uma mudança efetiva em `Checked` dispara `OnChange` também por código. Se o formulário carrega vários valores de uma vez, use uma guarda no handler para adiar consultas ou outras ações até terminar a carga. Mantenha `TabOrder` coerente com a ordem de leitura.

## TDACCheckBox

![Checkbox da galeria com rótulo](../gallery/checkbox.png)

**Unit** `DAC.Components.Controls.CheckBox`

1. Use `Caption` para descrever uma opção independente. Inicialize `Checked` conforme o valor salvo.
2. Use `OnChange` para refletir a escolha na tela. Leia `Checked` ao persistir.
3. Para mostrar a opção em modo de consulta, use `ReadOnly = True`. O usuário pode alternar uma opção editável por clique ou Espaço.

```pascal
chkIncluirInativos.Caption := 'Incluir inativos';
chkIncluirInativos.Checked := False;
chkIncluirInativos.OnChange := AtualizarFiltros;
```

Quando a marcação for obrigatória, confira `Checked` no fluxo que confirma a ação. `Required` é um indicador visual.

## TDACRadioButton

![Botão de opção da galeria](../gallery/radio-button.png)

**Unit** `DAC.Components.Controls.RadioButton`

1. Use um controle para cada opção e selecione uma delas na inicialização quando houver padrão.
2. Para exclusividade, trate `OnChange` de todas as opções com o mesmo método. Quando uma ficar marcada, limpe `Checked` nas demais.
3. Ao gravar, leia a opção marcada. Clicar no botão já ativo mantém a seleção.

```pascal
procedure TFrmConsulta.OrdemChange(Sender: TObject);
begin
  if not TDACRadioButton(Sender).Checked then
    Exit;

  if Sender = radNome then
    radCodigo.Checked := False
  else
    radNome.Checked := False;
end;
```

Ligue o exemplo apenas a `radNome` e `radCodigo`. A saída imediata para opções desmarcadas evita recursão de trabalho no handler.

## TDACToggleSwitch

![Alternador ligado com o rótulo Ativo](../gallery/toggle-switch.png)

**Unit** `DAC.Components.Controls.ToggleSwitch`

1. Configure `Caption` com o nome da opção e `Checked` com seu estado atual.
2. Trate `OnChange` se a alteração tiver efeito imediato. Para uma configuração gravada em lote, leia `Checked` depois que o usuário confirmar o formulário.
3. Use `ReadOnly` para apresentar o estado em modo de consulta.

```pascal
swNotificar.Caption := 'Enviar notificações';
swNotificar.Checked := True;
swNotificar.OnChange := NotificacoesChange;
```

Se a gravação do novo valor falhar e o handler restaurar `Checked` por código, use uma guarda para evitar uma segunda tentativa de gravação.

## TDACSlider

![Slider com controle de arraste e indicação do valor](../gallery/slider.png)

**Unit** `DAC.Components.Controls.Slider`

1. Defina `Minimum` e `Maximum` antes de atribuir `Value`. `Position` é um alias do mesmo valor.
2. Use `ShowValue` para mostrar a posição como porcentagem do intervalo. O usuário pode arrastar ou usar as setas para mudar o valor em uma unidade. `ReadOnly` bloqueia a edição.
3. Trate `OnChange` para atualizar a prévia. Informe a unidade em um rótulo ou texto próximo caso ela tenha significado específico.

```pascal
sldOpacidade.Minimum := 0;
sldOpacidade.Maximum := 100;
sldOpacidade.Value := 60;
sldOpacidade.ShowValue := True;
sldOpacidade.OnChange := AtualizarPrevia;
```

O valor atribuído fica limitado ao intervalo. Durante arraste, o evento pode disparar várias vezes. Use o handler para atualizações leves e confirme operações caras em uma ação separada.

## TDACSelector

![Instância de TDACSelector criada em runtime e marcada](../gallery/selector.png)

**Unit** `DAC.Components.Controls.CheckBox`

Classe base concreta disponível por código e em DFM quando registrada pelo runtime. Use-a para uma fábrica de controles que escolhe o formato em execução. Configure `Kind` como `mskCheckBox`, `mskRadioButton` ou `mskToggleSwitch` e use o mesmo contrato de `Caption`, `Checked` e `OnChange`.

```pascal
seletor := TDACSelector.Create(Self);
seletor.Parent := pnlOpcoes;
seletor.SetBounds(12, 12, 220, 32);
seletor.Kind := mskCheckBox;
seletor.Caption := 'Opção dinâmica';
seletor.Checked := True;
```

Se o tipo é definido no designer, a classe específica da opção já traz o `Kind` correspondente. [Unit de compatibilidade para seletores](../../Source/Controls/DAC.Components.Controls.Selectors.pas)
