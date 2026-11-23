# DAC Skia Components

Suíte de componentes Delphi VCL com superfícies Skia4Delphi e temas claro e escuro.

## Galeria e demos

Abra [DemoComponentes.groupproj](demo/DemoComponentes.groupproj) no RAD Studio e execute o projeto `Demo`. A galeria reúne os exemplos por família e permite trocar de tema na própria janela. Os exemplos independentes também podem ser executados pelos projetos de [gráficos](demo-charts/DACChartsDemo.dproj), [TreeView](demo-treeview/DACTreeViewDemo.dproj), [DBTreeView](demo-db-treeview/DACDBTreeViewDemo.dproj) e [Backdrop](demo-backdrop/DACBackdropDemo.dproj).

## Catálogo por componente

### Botões, layout e navegação

| Componente | Como usar | Imagem |
| --- | --- | --- |
| `TDACButton` | Configure `Caption`, `Kind` e `Size`. Para exibir um ícone, ajuste `ShowIcon`, `IconKind` e `IconPosition`. Use `OnClick` para executar a ação. [Manual](docs/buttons/README.md) | <img src="docs/gallery/botoes.png" alt="Botões DAC em diferentes variantes" width="340"> |
| `TDACContainer` | Hospede controles em uma seção ou painel. Defina `Appearance`, `Title` e o alinhamento dos filhos. | <img src="docs/gallery/container.png" alt="Seção de agenda em um TDACContainer" width="340"> |
| `TDACGridContainer` | Distribua controles em colunas. Configure `Columns`, `Gutter` e `MinimumColumnWidth` para definir a grade e sua adaptação à largura. | <img src="docs/gallery/numerico.png" alt="Grade responsiva de campos numéricos" width="340"> |
| `TDACScrollContainer` | Hospede conteúdo rolável. Combine `AutoScroll` e `ScrollBarMode` conforme os eixos necessários. | <img src="docs/gallery/rolagem.png" alt="Área rolável do dashboard" width="340"> |
| `TDACTabs` | Adicione páginas `TTabSheet`, defina `Orientation` e controle a página atual com `ActiveIndex`. | <img src="docs/gallery/abas.png" alt="Abas horizontais e verticais" width="340"> |
| `TDACPagination` | Configure `PageCount`, `PageIndex`, `PageSize` e as opções de `PageSizeItems`. Trate `OnChange` para carregar a página correspondente. | <img src="docs/gallery/paginacao.png" alt="Seletor de página e tamanho de página" width="340"> |
| `TDACSystemText` | Use `Text`, `Role` e `MaxLines` para texto nativo com a tipografia da suíte. A galeria usa este controle diretamente no layout. | <img src="docs/gallery/texto.png" alt="Título da galeria com TDACSystemText" width="340"> |

### Campos e seletores de data

| Componente | Como usar | Imagem |
| --- | --- | --- |
| `TDACEdit` | Defina `EditKind` e, quando necessário, `EditMask`. Use `Text`, `OnValidate` e `Validate` para editar e validar o conteúdo. [Manual](docs/inputs/README.md) | <img src="docs/gallery/edit.png" alt="Campos de texto com máscaras e ícones" width="340"> |
| `TDACNumericEdit` | Configure `NumericMask`, `DecimalPlaces` e `AllowNegative`. Para valores decimais exatos, use `ValueMode = nvmExactBcd` e `TryGetEditedValueBcd`. [Manual](docs/inputs/README.md) | <img src="docs/gallery/numerico.png" alt="Campos inteiros, decimais, monetários e BCD" width="340"> |
| `TDACMemo` | Use `Text` para conteúdo em várias linhas e `OnValidate` para a regra do campo. [Manual](docs/inputs/README.md) | <img src="docs/gallery/memo.png" alt="Campo de texto multilinha" width="224"> |
| `TDACButtonEdit` | Configure o ícone e o estilo do botão e trate `OnButtonClick`. Clique e F3 acionam o mesmo evento. [Manual](docs/inputs/README.md) | <img src="docs/gallery/buttonedit.png" alt="Campo com botão de pesquisa lateral" width="224"> |
| `TDACComboBox` | Preencha `Items` e, opcionalmente, `Values` para códigos por índice. Use `csDropDownList` para seleção e `csDropDown` para edição livre. Leia a seleção com `ItemIndex` ou `TryGetValue`. [Manual](docs/inputs/README.md) | <img src="docs/gallery/combobox.png" alt="ComboBox com estados e exemplo editável" width="340"> |
| `TDACDateTimePicker` | Escolha `PickerKind = dtkDate` ou `dtkTime`. Use `DateTime` para atribuir o valor e `TryGetEditedDateTime` para ler a entrada atual validada. [Manual](docs/inputs/README.md) | <img src="docs/gallery/data-hora.png" alt="Campos de data e hora na galeria" width="340"> |
| `TDACQuickPeriodPicker` | Associe `StartDatePicker` e `EndDatePicker` a dois campos de data. Escolher um ano abre seus meses. Confirmar um mês ou **Usar ano inteiro** preenche os limites inclusivos e dispara `OnPeriodSelected`. [Manual](docs/inputs/README.md) | <img src="docs/gallery/periodo-rapido.png" alt="Período rápido associado a dois campos de data" width="340"> |

O cabeçalho com a seta abre a grade de anos. Os dois painéis abaixo mostram os meses de 2026 e o grupo 2020–2031.

| Meses | Anos |
| --- | --- |
| ![Grade de meses e ação para usar o ano inteiro](docs/gallery/periodo-rapido-meses.png) | ![Grade de anos de 2020 a 2031](docs/gallery/periodo-rapido-anos.png) |

### Controles de seleção

![Checkbox, botão de opção, alternador e slider na galeria](docs/gallery/selecao.png)

| Componente | Como usar |
| --- | --- |
| `TDACCheckBox` | Defina `Caption` e `Checked` para uma opção independente. Trate `OnChange` para reagir à mudança. |
| `TDACRadioButton` | Leia `Checked` para identificar a opção ativa. Para montar um grupo exclusivo, limpe `Checked` nas outras opções no `OnChange` da opção marcada. |
| `TDACToggleSwitch` | Represente um estado ligado ou desligado com `Checked` e trate `OnChange`. |
| `TDACSlider` | Defina `Minimum`, `Maximum` e `Value`. Use `OnChange` para reagir à alteração do valor. |
| `TDACSelector` | Base dos três controles booleanos da família. Compartilha `Kind`, `Checked`, `Caption` e `OnChange`. |

### Dados e visualização

| Componente | Como usar | Imagem |
| --- | --- | --- |
| `TDACSummaryCard` | Preencha `Title` e `Value` e defina `Appearance` e `Status` conforme o indicador. [Manual](docs/cards/README.md) | <img src="docs/gallery/card-resumo.png" alt="Cards de resumo com fontes e valores" width="340"> |
| `TDACDBGrid` | Associe um `DataSource`, configure `Columns` e defina `FieldName` para cada coluna de dados. [Colunas](docs/dbgrid/columns.md) · [Ações](docs/dbgrid/actions.md) | <img src="docs/gallery/dbgrid.png" alt="Grade DAC com dados de exemplo" width="340"> |
| `TDACTreeView` | Preencha `Items` com `AddChild` ou vincule uma lista de objetos. Configure `Columns` para exibir os dados de cada nó. [Manual](docs/treeview/README.md) | <img src="docs/gallery/treeview.png" alt="Árvore de itens e objetos com colunas" width="340"> |
| `TDACDBTreeView` | Associe o dataset e configure os campos de chave, pai e o texto das colunas. [Manual](docs/dbtreeview/README.md) | <img src="docs/gallery/dbtreeview.png" alt="Árvore ligada a um dataset com hierarquia de receitas e despesas" width="340"> |
| `TDACChart` | Configure as séries em `Options` ou carregue um documento com `LoadJSON`. O componente oferece séries de barras, linha, área e rosca, entre outras. [Manual](docs/charts/README.md) | <img src="docs/gallery/graficos.png" alt="Séries de barras, linha, área e rosca" width="340"> |
| `TDACStatusTimelineChart` | Defina a janela com `WindowStart` e `WindowFinish`. Use `AddSegment` para registrar os intervalos de cada estado. | <img src="docs/gallery/linha-do-tempo.png" alt="Linha do tempo de disponibilidade por estado" width="340"> |
| `TDACReportViewer` | Configure `PageCount`, `PageIndex` e `ZoomPercent` para a apresentação. A galeria mostra a superfície de visualização e esses indicadores. | <img src="docs/gallery/report-viewer.png" alt="Superfície do visualizador com página e zoom" width="340"> |

### Feedback, status e progresso

| Componente | Como usar | Imagem |
| --- | --- | --- |
| `TDACBadge` | Use `Caption`, `Kind`, `Appearance` e `Status` para exibir etiquetas e indicadores compactos. | <img src="docs/gallery/badge.png" alt="Exemplos de badge e pill" width="292"> |
| `TDACStatusBar` | Posicione no rodapé e preencha `LeftText` e `RightText` com as informações de estado. | <img src="docs/gallery/status.png" alt="Barra de status da galeria" width="340"> |
| `TDACProgress` | Atribua `Value` em relação a `Maximum`. Use `Kind` para alternar entre apresentação linear e circular. | <img src="docs/gallery/progresso.png" alt="Indicadores de progresso linear e circular" width="340"> |
| `TDACLoading` | Controle o indicador com `Active` e escolha sua apresentação com `Kind`. | <img src="docs/gallery/loading.png" alt="Indicador de carregamento DAC" width="276"> |
| `TDACToast` | Preencha `TitleText`, `MessageText` e `Status` para uma mensagem de feedback. | <img src="docs/gallery/toast.png" alt="Mensagem de sucesso exibida como toast" width="316"> |
| `TDACModalDialog` | Configure `TitleText` e `MessageText` para apresentar uma confirmação. A galeria demonstra o painel e o fechamento com Escape. | <img src="docs/gallery/modal.png" alt="Painel DAC de confirmação" width="336"> |
| `TDACTooltip` | Associe `TargetControl` e atribua `Text` para exibir uma dica ligada ao controle. | <img src="docs/gallery/tooltip.png" alt="Dica de contexto vinculada a um botão" width="236"> |
| `TDACBackdrop` | Configure `Opacity` e `Coverage`. Use `CreateRequest` com `ShowModalWithBackdrop` para escurecer a área atrás de um diálogo VCL. [Manual](docs/backdrop/README.md) | <img src="docs/gallery/backdrop.png" alt="Janela de demonstração escurecida atrás de um diálogo" width="340"> |

## Documentação dos campos de entrada

- [Configuração dos campos e validação em runtime](docs/inputs/README.md).

## Backdrop

- [TDACBackdrop: API, modais encadeados, demonstração e ciclo de vida](docs/backdrop/README.md).

## Documentacao da DBGrid

- [TDACDBGrid: multiplas acoes por celula, eventos e teclado](docs/dbgrid/actions.md).

## Documentacao dos cards

- [TDACSummaryCard: fontes, cores e layout em runtime](docs/cards/README.md).

## Documentacao dos graficos

- [TDACChart: manual tecnico consolidado](docs/charts/README.md) — arquitetura,
  API/DFM/JSON, desenho Skia, texto Windows, fontes, demo e testes.
- [Demo exclusivo de graficos](demo-charts/README.md).
- [Evidencias e comparacoes preservadas](docs/charts/evidence/2026-09-22/README.md).
- [Consolidacao atual — 23/09/2026](docs/charts/consolidation-2026-09-23.md): API tipada,
  validacao transacional, espaco do titulo e evidencias por etapa.

## Estrutura

```text
Package/
  DACSkiaComponentsRuntime.dpk
  DACSkiaComponentsDesign.dpk
  DACSkiaComponents.dpk/.dproj

Source/Core/
  Tipos compartilhados, DPI e geometria.

Source/DesignSystem/
  Tokens separados por assunto, tema, metricas, paleta de graficos e assets.

Source/Skia/
  Renderer compartilhado, painters especializados, elemento visual base e container de interacao.
  BackgroundPainter desenha application, panel, card, control e overlay.
  BorderPainter desenha panel, card, control, focus, danger e warning.
  IconPainter desenha icones SVG lineares e semanticos.

Source/Controls/
  Controles VCL que hospedam a superficie Skia.
  Container e o section/card host reutilizavel da galeria, com cantos arredondados,
  header, padding de conteudo, fundo e borda desenhados com Skia.
  No TDACContainer, os textos do cabecalho sao centralizados verticalmente na
  area reservada por HeaderHeight. HeaderFont define a fonte do titulo. Com
  HeaderFont.Color = clDefault, a cor segue TitleColor ou a paleta do tema.
  A area do cabecalho cresce quando o texto precisa de mais espaco.
  ShowHeaderBackground = True aplica a faixa do tema e um separador ao
  cabecalho visivel. O valor padrao e False.

Source/Hooks/
  Registro centralizado e idempotente de style hooks.

Source/DesignTime/
  Registro de componentes na IDE.
```

## Regras

- Skia4Delphi e obrigatorio para desenho visual.
- Runtime nao depende de `DesignIntf`.
- Design-time depende do runtime e registra componentes na IDE.
- TDACDBTreeView oferece arvore data-aware de dados com colunas. Menu lateral e toolbar/topbar continuam fora do escopo.
- Cada classe concreta fica em sua propria unit.


## Arvore data-aware

- [TDACDBTreeView: API, exemplo e validacao](docs/dbtreeview/README.md).

## Arvore de itens e objetos

- [TDACTreeView: Items/AddChild e TObjectList](docs/treeview/README.md).
- A galeria oficial inclui a pagina TreeView, alem da pagina DBTreeView.
