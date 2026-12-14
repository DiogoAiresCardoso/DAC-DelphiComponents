[Manual](README.md) · [Anterior](01-componente.md) · 2 de 7 · [Próximo](03-cintilacao.md)

# Como transformar o estado em um quadro

A página pode trocar de tema enquanto um campo está focado e inválido. Se o componente escolher apenas uma cor por estado, o foco apagará o erro ou o erro apagará o foco. Resolva separadamente a aparência de cada parte e a permissão de interação. Use os mesmos limites para desenhar, receber entrada e expor a região à automação.

## 1. Resolva a aparência por atributo

O [Design System](../../Source/DesignSystem/DAC.Components.DesignSystem.ComponentStyle.pas) fornece estilo e tokens para a superfície. O [suporte aos campos](../../Source/Controls/DAC.Components.Controls.FieldSupport.pas) separa `TDACResolvedFieldState` em disponibilidade, validação, interação e conteúdo. Este recorte do seletor mostra como o estado de ligação participa do cálculo.

```pascal
Result := TDACFieldStateResolver.Resolve(Enabled, False,
  FReadOnly or not FBindingCanModify, Focused, FMouseInside, FChecked,
  TDACFieldValidation(Ord(FStatus)));
```

`False` ocupa a posição de carregamento, pois o seletor não tem esse estado. O último argumento converte enums cujo alinhamento deve permanecer compatível. Para enums independentes, prefira uma conversão explícita por valor.

```pascal
LTokens := TDACComponentStyle.ResolveForSurface(Self, FThemeMode).Tokens.Controls;
LChrome := TDACFieldChromeResolver.Resolve(ResolvedFieldState, LTokens);
```

Confira o resultado real em `TDACFieldChromeResolver.Resolve` e, nos campos com variantes, em `ResolveEdit`. Uma família com semântica diferente usa seu próprio resolvedor, como `ButtonPalette` no [botão](../../Source/Controls/DAC.Components.Controls.Button.pas).

| Combinação | Decisão que precisa sobreviver |
|---|---|
| Hover e foco | A interação dos campos prioriza foco. A saída do mouse não apaga o foco de teclado. |
| Foco e erro | A validação muda a cor da borda. A largura de foco continua perceptível. A mensagem informa o problema também por texto. |
| Leitura e conteúdo preenchido | O valor permanece visível. Em editores, preserve seleção e cópia quando permitidas. As ações de escrita respeitam a restrição. |
| Desabilitado ou carregando | Reavalie autorização de comandos, cursor, foco, texto, fundo e ícones. O resolvedor dos campos limita modificação e foco. |
| Marcado e bloqueado | O indicador continua identificando o valor. A automação lê esse valor e respeita o bloqueio. |
| Troca de tema dentro de um painel | Resolva a superfície real, as cores internas e o contraste após a propagação de tema no contêiner. |

Escolha a métrica mais específica disponível nos [tokens dos controles](../../Source/DesignSystem/DAC.Components.DesignSystem.ControlTokens.pas). No seletor, consulte `SelectorCheckSize`, `SelectorCheckRadius`, `SelectorTextSize` e `SelectorTextBaselineOffset`. Para uma métrica nova, defina unidade, valor de base, comportamento em cada tema e origem da escala. Evite gravar cores e dimensões visuais em cada formulário.

## 2. Prepare uma geometria compartilhada

Antes de pintar, conheça a origem do destino e a escala que o host já aplicou. Faça o cálculo com números finitos. Recuse área vazia, normalize espessuras e limite raios. Confira os contratos de [BoxGeometry](../../Source/Core/DAC.Components.BoxGeometry.pas) e das [premissas, seções 6 a 8 e 12](../../.agents/PREMISSAS_MOTOR_RENDERIZACAO_SKIA.md).

| Dado | Espaço | Uso |
|---|---|---|
| Métricas de projeto | Unidades lógicas de referência, 96 DPI | Definir tamanho e espaçamento. |
| `ADest` do `TSkPaintBox` | Espaço local entregue pela biblioteca | Preparar as formas. Verificar a transformação já ativa antes de converter medidas. |
| Bounds do filho VCL | Coordenadas relativas ao pai visual | Posicionar editor, legenda e botões. |
| Coordenadas do mouse | Locais ao controle que recebeu a mensagem | Converter para o host quando o evento veio de outro filho. |
| Buffer raster | Pixels físicos, origem no canto superior esquerdo | Rasterizar e apresentar com o mesmo tamanho do destino. |
| Fragmentos UIA | Retângulo cliente em pixels na entrada de `M.Add` | O modelo soma a origem do host e expõe coordenadas de tela. |

Exemplo de escala para um **destino em pixels físicos**. Um indicador de 16 unidades a 96 DPI ocupa 16, 20, 24 e 32 pixels em 96, 120, 144 e 192 DPI. Use `MulDiv(16, Dpi, 96)` nessa fronteira. Se a matriz do destino já transforma unidades lógicas em pixels, entregar 24 unidades a 144 DPI resultaria em 36 pixels. Verifique o tamanho final e o ponto de clique em vez de presumir que uma função chamada `Pixels` resolve os dois caminhos.

Para a caixa de seleção, reserve primeiro o espaço do foco e da borda. Limite o quadrado à altura disponível. Centralize-o verticalmente e calcule o início da legenda após o limite direito do quadrado mais a folga. Se faltar largura, reduza a legenda com a política de corte da família. Preserve o nome completo na árvore. Se nem o indicador couber, descarte a região inválida. O foco e a área de clique precisam continuar coerentes.

**Exemplo de verificação independente.** Para uma borda interna de 2 em uma caixa física de 40 × 24, os limites internos uniformes deixam 36 × 20. Uma caixa de 4 × 4 com borda de 8 fica sem interior. Uma borda de largura zero não adiciona pixels naquele lado. Para raios diferentes por canto, limite pares adjacentes proporcionalmente e derive cada raio interno com as espessuras dos lados vizinhos. Confira também a união dos limites visuais antigos e novos.

### Aplicação ao quadrado de seleção

No ramo `mskCheckBox` de `TDACSelector.PaintBoxDraw`, a reserva lateral inclui foco e metade do maior traço. `LBoxPadding` e `LBoxSize` são `Single`. O recorte abaixo mantém o cálculo da unit original.

```pascal
LBoxPadding := FocusOutset +
  Ceil(Max(LTokens.InputBorderWidth, LTokens.InputFocusBorderWidth) / 2);
LBoxSize := Min(Pixels(Round(LTokens.SelectorCheckSize)),
  Max(0.0, Min(ADest.Width, ADest.Height) - 2 * LBoxPadding));
LBoxRect := TRectF.Create(LBoxPadding, (ADest.Height - LBoxSize) / 2,
  LBoxPadding + LBoxSize, (ADest.Height + LBoxSize) / 2);
```

O controle usa `SelectorControlBackground` em repouso e `Success` quando marcado. O renderer aplica preenchimento e contorno. Se houver espaço interno após descontar `SelectorCheckInset` dos dois lados, `FIconPainter.Draw` desenha `mikCheck`. O foco parte de uma cópia de `LBoxRect` inflada por `FocusOutset`. A legenda ocupa a faixa iniciada por `SelectorTextOffset`. Assim, mudar o estado não desloca o texto.

Na revisão estudada, `TDACSelector.Pixels` preserva o número recebido nesse caminho. Não acrescente uma segunda escala. Ao criar uma variante, confira se o deslocamento da legenda ainda comporta a maior largura de indicador com foco. Use um token para uma nova folga visual e cubra a largura mínima no Demo. Na árvore de automação, a caixa inteira é um único alvo. O quadrado e a legenda não criam duas escolhas.

## 3. Escolha a superfície antes de escrever o desenho

### Caminho A. Controle composto com TSkPaintBox

O [Edit](../../Source/Controls/DAC.Components.Controls.Edit.pas) usa o [compositor de caixa](../../Source/Skia/DAC.Components.Skia.BoxComposer.pas). O recorte cobre a variante de caixa cheia. Os objetos de desenho já foram criados pelo controle. `FBackgroundPainter` e `FBorderPainter` usam o renderer compartilhado.

```pascal
LFrame := TDACBoxFrame.Prepare(ADest.Width, Min(ADest.Height, ControlHeight),
  LTokens.InputBorderInset);
ACanvas.Clear(ParentSurfaceColor);
LBackground.Color := LChrome.BackgroundColor;
LBackground.Radius := FCornerRadius;
LBackground.Alpha := LChrome.BackgroundAlpha;
LBorder.Color := LChrome.BorderColor;
LBorder.Radius := FCornerRadius;
LBorder.Width := LChrome.BorderWidth;
LBorder.Alpha := LChrome.BorderAlpha;
LFrame.Draw(ACanvas, FBackgroundPainter, FBorderPainter, LBackground, LBorder);
```

Antes desse trecho, valide o canvas, os limites e o estilo. `Prepare` fornece `Bounds` e `FillBounds`. `Draw` ordena o [fundo](../../Source/Skia/DAC.Components.Skia.BackgroundPainter.pas) e a [borda](../../Source/Skia/DAC.Components.Skia.BorderPainter.pas). A limpeza pertence a quem conhece o destino. A variante sublinhada do campo segue outro desenho. Um painter de fundo com preenchimento ausente, área vazia ou alpha zero preserva o destino.

Em uma classe nova, monte um registro local contendo geometria, cores, espessuras, alpha e recursos resolvidos. Passe esse registro ao desenho. A preparação pode ocorrer sob demanda se for estável e sem efeitos colaterais. Mantenha VCL, consulta ao tema, relógio e conjunto de dados fora das primitivas reutilizáveis. O `ISkCanvas` pertence ao chamador e só vale durante a chamada.

### Caminho B. Uma superfície opaca por quadro

Para linhas, células ou nós com muitos elementos, veja o [painter da árvore](../../Source/Controls/DAC.Components.Controls.TreeView.Painter.pas) e a [grade](../../Source/Controls/DAC.Components.Controls.DBGrid.pas). Ambos usam a [superfície raster](../../Source/Skia/DAC.Components.Skia.RasterSurface.pas).

1. O adaptador valida a área e chama `EnsureSize` com dimensões físicas positivas. A superfície reutiliza o DIB de 32 bits, de cima para baixo, quando o tamanho é igual.
2. Prepare um quadro com os valores e retângulos necessários. Limpe com a superfície correta e desenhe formas pelo canvas de `Surface`. Evite consultar o banco na passagem que desenha cada célula.
3. `BeginNativeText` faz o flush do Skia e fornece o HDC do mesmo buffer. Proteja as alterações de fonte, modo de fundo e recorte com `SaveDC` e `RestoreDC` em `finally`. O DC é emprestado.
4. `Present` sincroniza e copia o quadro pronto com `BitBlt` e `SRCCOPY`. Uma cópia opaca exige que o fundo já esteja composto. Para transparência, componha antes sobre o fundo correto ou use um destino que implemente o contrato de alpha.
5. Libere a superfície com seu proprietário. Ao redimensionar, descarte referências ao canvas, pixels e HDC antigos. Um HDC não pode ser convertido em `ISkCanvas` por cast.

Uma árvore precisa de uma única descrição por nó visível. Reutilize os retângulos do expansor e da caixa de seleção. Em uma grade, o texto da célula, o botão da linha e a marcação podem ocupar a mesma linha e representar comandos diferentes. Defina recortes e identidades independentes.

## 4. Meça e apresente texto pelo Windows

Escolha uma estratégia por região. O editor nativo administra caret, seleção, IME, máscara, clipboard e atalhos. Uma legenda simples pode usar [TDACSystemText](../../Source/Controls/DAC.Components.Controls.SystemText.pas). O seletor usa `TDACSystemTextOverlay` para consumir a fila do [renderer](../../Source/Skia/DAC.Components.Skia.Renderer.pas).

```pascal
FRenderer.BeginNativeText(FTextOverlay);
try
  FRenderer.Text(ACanvas, LDrawCaption, TDACComponentStyle.FontFamily,
    LTextLeft, (ADest.Height / 2) +
    Pixels(Round(LTokens.SelectorTextBaselineOffset)),
    LTokens.SelectorTextSize, LDrawColor, LDrawBold, ADest.Width - LTextLeft);
finally
  FRenderer.EndNativeText;
end;
```

Este recorte assume largura útil positiva. Abra e encerre o quadro mesmo ao esvaziar uma legenda para que os itens antigos sejam retirados. `Text` e `TextCentered` dependem de um destino de texto ativo. Sem ele, retornam sem desenhar. Uma chamada ao renderer sozinha não prova que o texto está na tela.

- Meça na mesma família, peso, tamanho, DPI, largura e opções de quebra e reticências usadas na apresentação. Veja `TDACSystemText.MeasureTextWidth` e `MeasureTextHeight`. `TDACSkiaRenderer.MeasureText` utiliza fonte Skia e não garante a métrica de `DrawText`. Para cortes e alinhamento do texto Windows, use a medição nativa.
- Resolva a cor no Design System. Proteja o elemento interno de reaplicação de cor ou fonte pelo tema VCL ou por seu contêiner. Inspecione `StyleElements`, `ParentFont` e `ParentColor` no filho afetado. Evite alterar o estilo global do aplicativo.
- Garanta recorte, linha de base e contraste em texto preto, claro, longo e acentuado. Para checkbox e rádio, confira a altura real dos glifos, inclusive ao lado do indicador. Um valor de fonte em pontos não equivale à mesma quantidade em pixels.
- Compare o vazio, a digitação e a validação nos campos. Rótulo, ajuda, erro, prefixo, sufixo e botão lateral devem reservar espaço sem cobrir seleção ou caret. Consulte a [auditoria de textos](../arquitetura/auditoria-textos.md) como referência histórica.

## 5. Preserve recursos e operações gráficas

| Recurso | Política recomendada |
|---|---|
| Canvas | Salvar recorte e matriz antes de transformações locais. Restaurar em `finally`, inclusive se o conteúdo lançar uma exceção. |
| Paint, shader e SVG | Isolar estado mutável. Reinicializar alpha, estilo, traço, transformação e shader entre operações. Testar uma cor sólida logo após um gradiente. |
| Texto medido | Incluir texto, família, peso, altura, largura, flags e DPI na chave. Invalidar ao alterar qualquer entrada. |
| Imagem, ícone ou bitmap | Preparar fora do caminho frequente de pintura. Definir dono, limite de retenção e invalidação por tema, cor, tamanho e escala. |
| Quadro de dados | Associar uma revisão ao filtro, conteúdo, ordenação e página. Impedir ações que usem a revisão antiga. |

Diferencie a opacidade da cor, a da operação e a do grupo. Se duas regiões semitransparentes se sobrepuserem em um canto, o resultado escurece. Use os contornos da borda para cobrir cada pixel uma vez. Amplie caches apenas após medir o mesmo cenário a frio e aquecido. No [capítulo seguinte](03-cintilacao.md), siga a mudança desde o setter até a tela.
