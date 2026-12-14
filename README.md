# DAC Skia Components

Suíte de componentes Delphi VCL com superfícies Skia4Delphi e temas claro e escuro.

## Comece pela galeria

Consulte o [guia de instalação no RAD Studio](docs/components/instalacao.md) para configurar o Skia4Delphi, instalar a paleta **DAC Skia** e criar o primeiro controle. Abra [DemoComponentes.groupproj](demo/DemoComponentes.groupproj) e execute o projeto `Demo` para explorar os exemplos e alternar o tema.

O [Demo oficial](demo/README.md) reúne os 32 componentes da paleta em 11 páginas. Os exemplos usam os próprios controles DAC, com dados locais, temas claro e escuro e verificação integrada. Para recompilar e conferir a galeria, execute `./tools/build-oficial.ps1 -Validar` no PowerShell.

O [histórico da barra de título, do designer e do UI Automation](docs/arquitetura/entrega-barra-designer-uiautomation.md) reúne os commits por assunto, o impacto nas aplicações e os resultados do Demo oficial.

O [guia de UI Automation](docs/arquitetura/implementacao-uiautomation-dac.md) explica como ativar e reverter a integração, localizar os elementos e interpretar a cobertura. Para conferir a regressão e os casos de acessibilidade no próprio Demo, execute `./tools/build-oficial.ps1 -Validar -ValidarUIA`.

Consulte o [relatório de migração do motor Skia](docs/arquitetura/migracao-skia.md) para conferir as mudanças, a validação e as pendências de cada família.

## Como construir componentes

O [manual de desenvolvimento da DAC](docs/desenvolvimento/README.md) acompanha uma caixa de seleção desde o primeiro requisito até a instalação e o teste no Demo oficial. Inclui [renderização e texto](docs/desenvolvimento/02-renderizacao.md), [diagnóstico de cintilação](docs/desenvolvimento/03-cintilacao.md), [implementação de UI Automation](docs/desenvolvimento/04-uia-provedor.md), [validação por COM](docs/desenvolvimento/05-uia-validacao.md) e a [matriz das 32 classes](docs/desenvolvimento/06-referencia.md).

## Catálogo de componentes

Escolha um componente para ver a unit, os passos de configuração no formulário, um exemplo em Delphi e as propriedades ou eventos usados na integração. As imagens mostram os controles em execução.

[Botões, layout e navegação](#botões-layout-e-navegação) · [Campos e seletores de data](#campos-e-seletores-de-data) · [Controles de seleção](#controles-de-seleção) · [Dados, grades e árvores](#dados-grades-e-árvores) · [Gráficos e relatórios](#gráficos-e-relatórios) · [Feedback, status e progresso](#feedback-status-e-progresso)

### Botões, layout e navegação

| Componente e guia | Uso | Imagem |
| --- | --- | --- |
| [`TDACButton`](docs/components/layout.md#tdacbutton) | Ação com texto, ícone, variantes e estado de carregamento. | <img src="docs/gallery/botoes.png" alt="Botões DAC em diferentes variantes" width="280"> |
| [`TDACContainer`](docs/components/layout.md#tdaccontainer) | Seção que organiza controles sob um cabeçalho configurável. | <img src="docs/gallery/container.png" alt="Seção de agenda com cabeçalho" width="280"> |
| [`TDACGridContainer`](docs/components/layout.md#tdacgridcontainer) | Distribuição responsiva dos controles filhos em colunas. | <img src="docs/gallery/grid-container.png" alt="Grade de ações com duas colunas" width="280"> |
| [`TDACScrollContainer`](docs/components/layout.md#tdacscrollcontainer) | Área rolável para formulários e painéis. | <img src="docs/gallery/rolagem.png" alt="Painel da galeria com rolagem" width="280"> |
| [`TDACTabs`](docs/components/layout.md#tdactabs) | Navegação entre páginas com abas horizontais ou verticais. | <img src="docs/gallery/abas.png" alt="Abas horizontais e verticais" width="280"> |
| [`TDACPagination`](docs/components/layout.md#tdacpagination) | Navegação por páginas e escolha do tamanho para listas e consultas. | <img src="docs/gallery/paginacao.png" alt="Páginas, setas e seletor de tamanho" width="280"> |
| [`TDACSystemText`](docs/components/layout.md#tdacsystemtext) | Texto com hierarquia tipográfica e cores do tema. | <img src="docs/gallery/texto.png" alt="Texto de destaque da galeria" width="280"> |

### Campos e seletores de data

| Componente e guia | Uso | Imagem |
| --- | --- | --- |
| [`TDACEdit`](docs/components/campos.md#tdacedit) | Texto, senha, busca ou entrada mascarada com validação. | <img src="docs/gallery/edit.png" alt="Variações de campo de texto" width="280"> |
| [`TDACNumericEdit`](docs/components/campos.md#tdacnumericedit) | Número, moeda e peso, com modo decimal exato em TBcd. | <img src="docs/gallery/numerico.png" alt="Campos de número, moeda e peso" width="280"> |
| [`TDACMemo`](docs/components/campos.md#tdacmemo) | Entrada de várias linhas, com quebra, rolagem e validação. | <img src="docs/gallery/memo.png" alt="Memo com texto multilinha" width="280"> |
| [`TDACButtonEdit`](docs/components/campos.md#tdacbuttonedit) | Campo com botão de ação e atalho F3 para pesquisa. | <img src="docs/gallery/buttonedit.png" alt="Campo com botão de lupa" width="280"> |
| [`TDACComboBox`](docs/components/campos.md#tdaccombobox) | Seleção ou edição com textos visíveis e códigos associados. | <img src="docs/gallery/combobox.png" alt="Combos de seleção e edição" width="280"> |
| [`TDACDateTimePicker`](docs/components/campos.md#tdacdatetimepicker) | Entrada mascarada com seletor de data ou hora. | <img src="docs/gallery/data-hora.png" alt="Campos de data e hora" width="280"> |
| [`TDACQuickPeriodPicker`](docs/components/campos.md#tdacquickperiodpicker) | Preenche duas datas com o intervalo de um mês ou ano. | <img src="docs/gallery/periodo-rapido.png" alt="Período rápido com datas vinculadas" width="280"> |

### Controles de seleção

| Componente e guia | Uso | Imagem |
| --- | --- | --- |
| [`TDACCheckBox`](docs/components/selecao.md#tdaccheckbox) | Marcação de uma opção independente. | <img src="docs/gallery/checkbox.png" alt="Checkbox com rótulo" width="196"> |
| [`TDACRadioButton`](docs/components/selecao.md#tdacradiobutton) | Opção que pode integrar um grupo exclusivo gerenciado pela tela. | <img src="docs/gallery/radio-button.png" alt="Botão de opção com rótulo" width="196"> |
| [`TDACToggleSwitch`](docs/components/selecao.md#tdactoggleswitch) | Alternador para um estado ligado ou desligado. | <img src="docs/gallery/toggle-switch.png" alt="Alternador no estado ligado" width="166"> |
| [`TDACSlider`](docs/components/selecao.md#tdacslider) | Seleção de um valor inteiro dentro de um intervalo. | <img src="docs/gallery/slider.png" alt="Slider com indicação de 60 por cento" width="245"> |
| [`TDACSelector`](docs/components/selecao.md#tdacselector) | Base dos controles booleanos, configurável em runtime. | <img src="docs/gallery/selector.png" alt="Seletor criado em runtime e marcado" width="245"> |

### Dados, grades e árvores

| Componente e guia | Uso | Imagem |
| --- | --- | --- |
| [`TDACSummaryCard`](docs/components/dados.md#tdacsummarycard) | Apresenta um indicador com título, valor e contexto. | <img src="docs/gallery/card-resumo.png" alt="Cards com indicadores e valores" width="280"> |
| [`TDACDBGrid`](docs/components/dados.md#tdacdbgrid) | Tabela ligada a dataset, com colunas configuráveis e ações por registro. | <img src="docs/gallery/dbgrid.png" alt="Grade ligada a um dataset" width="280"> |
| [`TDACTreeView`](docs/components/dados.md#tdactreeview) | Árvore de itens manuais ou de objetos da aplicação. | <img src="docs/gallery/treeview.png" alt="Árvore de itens e objetos com colunas" width="280"> |
| [`TDACDBTreeView`](docs/components/dados.md#tdacdbtreeview) | Árvore ligada a dataset por chave e pai. | <img src="docs/gallery/dbtreeview.png" alt="Árvore data-aware com caixas de marcação" width="280"> |

### Gráficos e relatórios

| Componente e guia | Uso | Imagem |
| --- | --- | --- |
| [`TDACChart`](docs/components/graficos-e-relatorios.md#tdacchart) | Gráficos de barras, linha, área, pizza ou rosca, com opções e dados. | <img src="docs/gallery/graficos.png" alt="Gráficos de barras, linha, área e rosca" width="280"> |
| [`TDACStatusTimelineChart`](docs/components/graficos-e-relatorios.md#tdacstatustimelinechart) | Linha do tempo com intervalos de disponibilidade. | <img src="docs/gallery/linha-do-tempo.png" alt="Linha do tempo por estado" width="280"> |
| [`TDACReportViewer`](docs/components/graficos-e-relatorios.md#tdacreportviewer) | Superfície demonstrativa com indicadores de página e zoom. | <img src="docs/gallery/report-viewer.png" alt="Página demonstrativa com indicação de página e zoom" width="280"> |

### Feedback, status e progresso

| Componente e guia | Uso | Imagem |
| --- | --- | --- |
| [`TDACBadge`](docs/components/feedback.md#tdacbadge) | Etiquetas e indicadores compactos em formatos badge, chip, tag ou pill. | <img src="docs/gallery/badge.png" alt="Exemplos de badge e pill" width="280"> |
| [`TDACStatusBar`](docs/components/feedback.md#tdacstatusbar) | Informações de estado no rodapé da tela. | <img src="docs/gallery/status.png" alt="Barra de status com textos à esquerda e à direita" width="280"> |
| [`TDACProgress`](docs/components/feedback.md#tdacprogress) | Progresso linear ou circular quando o total é conhecido. | <img src="docs/gallery/progresso.png" alt="Indicadores linear e circular" width="280"> |
| [`TDACLoading`](docs/components/feedback.md#tdacloading) | Animação de espera em spinner, pontos ou skeleton. | <img src="docs/gallery/loading.png" alt="Indicador circular de carregamento" width="280"> |
| [`TDACToast`](docs/components/feedback.md#tdactoast) | Mensagem de feedback exibida dentro da tela. | <img src="docs/gallery/toast.png" alt="Toast de sucesso" width="280"> |
| [`TDACModalDialog`](docs/components/feedback.md#tdacmodaldialog) | Painel visual para confirmação dentro da tela. | <img src="docs/gallery/modal.png" alt="Painel de confirmação" width="280"> |
| [`TDACTooltip`](docs/components/feedback.md#tdactooltip) | Dica de contexto associada a um controle. | <img src="docs/gallery/tooltip.png" alt="Dica exibida junto a um botão" width="280"> |
| [`TDACBackdrop`](docs/components/feedback.md#tdacbackdrop) | Escurecimento da janela de origem durante um diálogo VCL. | <img src="docs/gallery/backdrop.png" alt="Janela de origem escurecida atrás de um diálogo" width="280"> |

## Estrutura do repositório

| Caminho | Conteúdo |
| --- | --- |
| [`Package/`](Package/) | Pacotes runtime, design-time e combinado da suíte. |
| [`Source/Core/`](Source/Core/) | Tipos compartilhados, DPI e geometria. |
| [`Source/DesignSystem/`](Source/DesignSystem/) | Tema, métricas, tokens e assets. |
| [`Source/Skia/`](Source/Skia/) | Renderizador compartilhado, painters e elementos visuais. |
| [`Source/Controls/`](Source/Controls/) | Controles VCL, contratos e classes auxiliares. |
| [`Source/Hooks/`](Source/Hooks/) | Registro e implementação dos style hooks localizados. |
| [`Source/DesignTime/`](Source/DesignTime/) | Registro na paleta do Delphi. |
| [`Tests/`](Tests/) | Testes dos componentes e da galeria. |

Skia4Delphi é a dependência visual da suíte. O pacote de design-time usa o runtime para registrar os componentes na IDE.

## Referências de manutenção

- [Manual técnico de gráficos](docs/charts/README.md) · [Demo oficial](demo/README.md) · [Evidências visuais](docs/charts/evidence/2026-09-22/README.md) · [Consolidação da API tipada](docs/charts/consolidation-2026-09-23.md)
- [Validação declarativa dos campos](docs/inputs/README.md) · [Ícones da suíte](docs/icons/README.md)
