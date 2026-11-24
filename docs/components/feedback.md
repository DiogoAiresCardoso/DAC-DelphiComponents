# Feedback, status e progresso

[Catálogo da DAC](../../README.md#catálogo-de-componentes) · [Instalação](instalacao.md)

## TDACBadge

![Exemplos de badge e pill da galeria](../gallery/badge.png)

**Unit** `DAC.Components.Controls.Badges`

1. Defina `Caption` com um texto curto ou uma contagem. Use `Kind` para escolher `mbkBadge`, `mbkChip`, `mbkTag` ou `mbkPill`.
2. Use `Appearance` para preenchimento, estilo suave ou contorno. `Status` aplica a cor semântica. Com `ShowIcon = True`, escolha o símbolo em `IconKind`.
3. Para exibir uma ação de remoção, habilite `ShowClose` e trate `OnCloseClick`. O handler remove o filtro ou item e atualiza a lista.

```pascal
badgeFiltro.Caption := 'Somente ativos';
badgeFiltro.Kind := mbkChip;
badgeFiltro.Appearance := mbaSoft;
badgeFiltro.Status := mbsInfo;
badgeFiltro.ShowClose := True;
badgeFiltro.OnCloseClick := RemoverFiltro;
```

Use um controle com ação de teclado quando a remoção do filtro precisar estar sempre disponível na navegação por teclas.

## TDACStatusBar

![Rodapé com informação nos lados esquerdo e direito](../gallery/status.png)

**Unit** `DAC.Components.Controls.StatusBar`

1. Coloque a barra fora da área rolável e use `Align = alBottom`. O painel com os dados pode ocupar a área restante com `alClient`.
2. Use `LeftText` para o estado principal e `RightText` para contexto, ambiente ou resumo.
3. Atualize os textos quando o estado da aplicação mudar. Para telas estreitas, teste uma versão curta dos dois textos.

```pascal
barraStatus.Align := alBottom;
barraStatus.LeftText := 'Conectado';
barraStatus.RightText := 'Ambiente: homologação';
```

A aplicação fornece o estado de conexão e demais informações. A barra apresenta os textos atribuídos.

## TDACProgress

![Indicadores linear e circular com porcentagem](../gallery/progresso.png)

**Unit** `DAC.Components.Controls.Progress`

1. Configure `Maximum` com o total conhecido e `Value` com a quantidade concluída. O valor fica entre zero e o máximo, e o máximo tem limite mínimo de 1.
2. Use `mpkLinear` em uma faixa horizontal ou `mpkCircular` em uma área aproximadamente quadrada. `ShowValue` exibe a porcentagem calculada.
3. Atualize `Value` na thread da VCL conforme cada etapa termina. Use `Status` para indicar a condição, por exemplo `mpsWarning` ou `mpsDanger`.

```pascal
progresso.Kind := mpkLinear;
progresso.Maximum := 200;
progresso.Value := 75;
progresso.ShowValue := True;
```

Para uma operação sem total conhecido, use [TDACLoading](#tdacloading).

## TDACLoading

![Indicador circular para uma operação sem total conhecido](../gallery/loading.png)

**Unit** `DAC.Components.Controls.Loading`

1. Escolha `mlkSpinner`, `mlkDots` ou `mlkSkeleton` de acordo com a área que está carregando.
2. Ao iniciar, deixe `Visible` e `Active` em `True`. Ao finalizar, pare a animação e oculte o controle. Faça isso também quando ocorrer um erro.
3. Mantenha a thread da VCL disponível para desenhar os quadros. Entregue o resultado do trabalho em segundo plano à thread da interface.

```pascal
procedure TFrmConsulta.MostrarCarregamento(AOcupado: Boolean);
begin
  Carregando.Kind := mlkSpinner;
  Carregando.Active := AOcupado;
  Carregando.Visible := AOcupado;
end;
```

Quando a quantidade total estiver disponível, o [TDACProgress](#tdacprogress) permite informar quanto já foi concluído.

## TDACToast

![Toast de sucesso exibido na galeria](../gallery/toast.png)

**Unit** `DAC.Components.Controls.Feedback`

1. Coloque o controle dentro da tela, com espaço para título e mensagem. Em formulários que começam sem aviso, configure `Visible = False`.
2. Ao terminar a operação, preencha `TitleText`, `MessageText` e `Status`. Em caso de falha, use uma mensagem que informe o resultado e a ação disponível.
3. Alterne `Visible` para apresentar ou ocultar o aviso. Se houver tempo de exibição, use um timer do formulário.

```pascal
// Inclua DAC.Components.DesignSystem.SemanticColors para mssSuccess.
aviso.Status := mssSuccess;
aviso.TitleText := 'Dados gravados';
aviso.MessageText := 'A consulta já pode ser atualizada.';
aviso.Visible := True;
```

Para avisos que exigem confirmação, use um formulário modal VCL ou um painel com botões.

## TDACModalDialog

![Painel de confirmação da suíte](../gallery/modal.png)

**Unit** `DAC.Components.Controls.Feedback`

1. Use o controle como painel visual de confirmação dentro de uma tela. Preencha `TitleText` e `MessageText` e posicione a confirmação e o cancelamento nos controles do formulário.
2. Exiba o painel com `Visible = True`. Controle o foco no formulário. O painel oculta a si próprio ao receber Escape.
3. Para modalidade VCL e retorno como `mrOk`, hospede o painel em um `TForm` e chame `ShowModal` no formulário. Configure `ModalResult` nos botões apropriados e trate Escape na janela conforme a configuração desses botões.

```pascal
painelConfirmacao.TitleText := 'Cancelar o pedido?';
painelConfirmacao.MessageText := 'Confirme para continuar.';
painelConfirmacao.Visible := True;
btnConfirmar.SetFocus;
```

Use [TDACBackdrop](#tdacbackdrop) para escurecer a janela atrás de um formulário modal.

## TDACTooltip

![Dica exibida sob um botão da galeria](../gallery/tooltip.png)

**Unit** `DAC.Components.Controls.Feedback`

1. Atribua `TargetControl` ao controle que recebe a dica e escreva uma frase curta em `Text`. A dica acompanha o alvo em runtime e aparece ao passar o mouse.
2. Reserve espaço abaixo do alvo, onde a dica se posiciona. Para orientar diretamente, chame `ShowForTarget` após a janela do pai estar criada e use `HideTooltip` ao concluir.
3. Deixe instruções indispensáveis visíveis no formulário para que o preenchimento seja possível também pelo teclado.

```pascal
dicaExportar.TargetControl := btnExportar;
dicaExportar.Text := 'Gera um arquivo com os filtros atuais.';
dicaExportar.Width := 280;
```

Alterar `TargetControl` permite reutilizar a dica com outro alvo. Atribuir `nil` desativa o acompanhamento.

## TDACBackdrop

![Janela escurecida atrás de um diálogo VCL](../gallery/backdrop.png)

**Units** `DAC.Components.Controls.Backdrop` e `DAC.Components.Controls.Backdrop.Types`

1. Adicione o componente não visual ao formulário de origem. Configure `Opacity` de 0 a 255 e `Coverage` para a área cliente ou a janela completa.
2. Monte a requisição com `CreateRequest`, passando o formulário de origem. Se quiser centralizar no controle informado como alvo, utilize `Placement = dbpCenterTarget`.
3. Execute `ShowModalWithBackdrop` com o diálogo. Use o retorno como resultado modal e libere o formulário seguindo seu ciclo de vida.

```pascal
var
  Pedido: TDACBackdropRequest;
  Dialogo: TFrmConfirmacao;
begin
  Backdrop.Opacity := 82;
  Pedido := Backdrop.CreateRequest(Self, Self);
  Pedido.Placement := dbpCenterTarget;
  Dialogo := TFrmConfirmacao.Create(Self);
  try
    if Backdrop.ShowModalWithBackdrop(Dialogo, Pedido) = mrOk then
      ConfirmarOperacao;
  finally
    Dialogo.Free;
  end;
end;
```

`TFrmConfirmacao` é uma classe de formulário da aplicação. Ao liberar no `finally`, mantenha `caHide` no `OnClose` do diálogo. [Modalidade, sessões manuais e diálogos encadeados](../backdrop/README.md) · [Demo independente](../../demo-backdrop/DACBackdropDemo.dproj)
