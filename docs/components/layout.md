# Botões, layout e navegação

[Catálogo da DAC](../../README.md#catálogo-de-componentes) · [Instalação](instalacao.md)

## TDACButton

![Botões com diferentes variantes e ícones na galeria](../gallery/botoes.png)

**Unit** `DAC.Components.Controls.Button`

1. Configure `Caption` com o verbo da ação, `Kind` para a hierarquia visual e `Size` para o porte. `mbkPrimary` destaca a ação principal e `mbkSecondary` serve para ações de apoio.
2. Para exibir um ícone, configure `ShowIcon`, `IconKind` e `IconPosition`. Os identificadores dos ícones ficam em `DAC.Components.DesignSystem.IconAssets`. Para um botão só com ícone, deixe `Caption` vazio e informe a ação em `Hint` com `ShowHint = True`.
3. Ligue `OnClick` ao método do formulário. Durante uma operação pendente, use `Loading = True` e volte para `False` quando a operação terminar, inclusive em caso de erro.

```pascal
btnAtualizar.Caption := 'Atualizar';
btnAtualizar.Kind := mbkPrimary;
btnAtualizar.Size := mbsMedium;
btnAtualizar.OnClick := AtualizarClick;
```

`MinimumContentWidth` fornece a largura mínima do conteúdo, incluindo o ícone. Consulte também as [notas de texto e ícone](../buttons/README.md) e o [catálogo de ícones](../icons/README.md).

## TDACContainer

![Seção de agenda com título e controles filhos](../gallery/container.png)

**Unit** `DAC.Components.Controls.Container`

1. Coloque o contêiner no formulário e mova os controles para dentro dele no designer. Por código, atribua o contêiner a `Parent` dos filhos.
2. Use `Appearance` para selecionar a superfície, `Title` e `Subtitle` para identificar a seção e `ContentPadding` para afastar os filhos das bordas. Controles com `Align = alClient` ocupam a região reservada ao conteúdo.
3. Para destacar o cabeçalho, habilite `ShowHeaderBackground`. Ajuste `HeaderFont` para o título e use `HeaderHeight` como altura inicial. A faixa pode crescer conforme o texto. `ShowHeader = False` devolve esse espaço ao conteúdo.

```pascal
pnlFiltros.Title := 'Filtros';
pnlFiltros.Subtitle := 'Selecione os critérios da consulta';
pnlFiltros.ContentPadding := 12;
pnlFiltros.HeaderHeight := 52;
pnlFiltros.ShowHeaderBackground := True;
pnlFiltros.HeaderFont.Size := 12;
gridFiltros.Parent := pnlFiltros;
gridFiltros.Align := alClient;
```

Com `HeaderFont.Color = clDefault`, o título usa `TitleColor` se definido ou a cor do tema. Para posicionamento manual, consulte `ContentRect` com o contêiner já dimensionado.

## TDACGridContainer

![Grade de ações rápidas do painel da galeria](../gallery/grid-container.png)

**Unit** `DAC.Components.Controls.GridContainer`

1. Adicione os controles como filhos diretos e deixe `AutoLayout = True`. A grade distribui os filhos visíveis na ordem dos controles.
2. Configure `Columns`, `Gutter` e `MinimumColumnWidth`. A grade reduz o número de colunas quando a largura disponível é insuficiente. Use `Tag` de um filho para indicar quantas colunas ele ocupa. Zero ou um usa uma coluna.
3. Use `RowHeight` para linhas uniformes ou `SizeRowsToContent` para considerar a altura dos filhos. Dentro de uma área rolável, `AutoContentHeight = True` permite que a grade aumente em runtime ao criar novas linhas.

```pascal
grade.Layout := mgclCustom;
grade.Columns := 3;
grade.Gutter := 12;
grade.MinimumColumnWidth := 140;
grade.RowHeight := 52;
edtDescricao.Tag := 2;
edtDescricao.Parent := grade;
btnBuscar.Parent := grade;
grade.Redraw;
```

A largura mínima dos filhos também influencia a quebra. Ao usar `Tag` para o espaço na grade, guarde identificadores de negócio em outra variável.

## TDACScrollContainer

![Painel rolável da galeria com seções empilhadas](../gallery/rolagem.png)

**Unit** `DAC.Components.Controls.ScrollContainer`

1. Alinhe o contêiner à área que deve permanecer visível, por exemplo com `Align = alClient` e `AutoScroll = True`.
2. Defina `ScrollBarMode`. Use `msbmVertical` para formulários empilhados ou `msbmAuto` para deixar o controle decidir quais barras são necessárias.
3. Alinhe o conteúdo rolável ao topo e dê a ele uma altura que cubra o conteúdo. Uma grade com `AutoContentHeight` é útil quando a altura muda com a largura.

```pascal
rolagem.Align := alClient;
rolagem.AutoScroll := True;
rolagem.ScrollBarMode := msbmVertical;
grade.Parent := rolagem;
grade.Align := alTop;
grade.AutoContentHeight := True;
```

Se todo o conteúdo estiver alinhado a `alClient`, ele tende a ocupar só a área visível. Confira a rolagem com a janela reduzida, incluindo o último controle da página.

## TDACTabs

![Abas horizontais e verticais da galeria](../gallery/abas.png)

**Unit** `DAC.Components.Controls.Tabs`

1. Adicione páginas `TTabSheet` pela opção **New Page** do componente ou atribua `PageControl` em runtime. Coloque os controles no interior da página.
2. Configure `Orientation`, `Appearance` e `Size`. Use `HeaderTrailingReserve` para reservar espaço ao fim do cabeçalho quando outro elemento ocupar essa faixa.
3. Atribua `ActivePage` para selecionar por referência ou `ActiveIndex` para selecionar por posição, começando em zero. Trate `OnChange` para reagir à troca de página pelo usuário.

```pascal
abas.Orientation := mtoVertical;
abas.Appearance := mtaUnderline;
paginaDetalhes := TTabSheet.Create(abas);
paginaDetalhes.PageControl := abas;
paginaDetalhes.Caption := 'Detalhes';
abas.ActivePage := paginaDetalhes;
```

Declare `paginaDetalhes: TTabSheet` e inclua `Vcl.ComCtrls`. Para uma navegação que valida dados antes de mudar de seção, chame a validação no fluxo que solicita a troca.

## TDACPagination

![Páginas numeradas, setas e tamanho de página](../gallery/paginacao.png)

**Unit** `DAC.Components.Controls.Pagination`

1. Configure `PageSizeItems` com os tamanhos que a consulta suporta. `PageIndex` começa em 1 e `PageSize` começa em 10. O mínimo para ambos é 1.
2. Calcule `PageCount` a partir do total da consulta. Para total zero, exiba o resultado vazio na grade. O controle reserva pelo menos uma página.
3. Ligue `OnChange` à rotina da aplicação que busca os dados. Leia `PageSize` e `PageIndex` para calcular o deslocamento. Mudanças efetivas nessas duas propriedades, inclusive por código, podem disparar o evento. `PageCount` pode ajustar o índice sem disparar `OnChange`.

```pascal
procedure TFrmConsulta.PaginacaoChange(Sender: TObject);
var
  Deslocamento: Int64;
begin
  Deslocamento := Int64(Paginacao.PageIndex - 1) * Paginacao.PageSize;
  CarregarPagina(Deslocamento, Paginacao.PageSize);
end;
```

`CarregarPagina` é um método da aplicação. Ao mudar filtros ou ao querer voltar para a página 1 após alterar o tamanho, defina a nova página no fluxo da consulta e proteja o handler contra reentrada. `ShowPageSize = False` serve para consultas de tamanho fixo.

## TDACSystemText

![Texto de boas-vindas da galeria com papéis e tons do tema](../gallery/texto.png)

**Unit** `DAC.Components.Controls.SystemText`. Crie por código ou use em DFM com a classe registrada pelo runtime.

1. Atribua `Text` e escolha `Role` conforme a hierarquia, por exemplo `mtrDisplay` para destaque, `mtrBody` para corpo e `mtrCaption` para anotação.
2. Use `Tone` para indicar a intenção ou `TextColor` para uma cor específica. `HorzAlign`, `VertAlign` e `MaxLines` ajustam o texto à área reservada.
3. Para aplicar várias alterações juntas, use `BeginUpdate` e `EndUpdate` com `try/finally`.

```pascal
titulo := TDACSystemText.Create(Self);
titulo.Parent := pnlDados;
titulo.SetBounds(12, 12, 280, 52);
titulo.Role := mtrDisplay;
titulo.Tone := mttPrimary;
titulo.MaxLines := 1;
titulo.Text := 'Resumo da operação';
```

Defina bounds ou alinhamento suficientes para o texto. Para medir antes de ajustar o layout, use `MeasureTextWidth` e `MeasureTextHeight`.
