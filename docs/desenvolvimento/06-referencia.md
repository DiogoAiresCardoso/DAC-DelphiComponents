[Manual](README.md) · [Anterior](05-uia-validacao.md) · 6 de 7 · [Próximo](07-entrega.md)

# Referência das 32 classes da paleta

A matriz cruza o [registro do designer](../../Source/DesignTime/DAC.Components.Design.Register.pas), as instâncias do [DFM](../../demo/Demo.Principal.dfm), os casos de [CheckCase](../../demo/Demo.ValidacaoUIA.pas) e a execução completa em Win32 Release, tema claro e 96 PPI de 14 de dezembro de 2026. Os identificadores de caso remetem ao [plano](../arquitetura/plano-uiautomation-dac.md). Os links das classes abrem suas units.

**Como ler.** A terceira coluna mostra o tipo da raiz e os padrões encontrados entre os que o Demo consultou. Os padrões são sensíveis ao estado e à configuração. Uma raiz com apenas o tipo listado pode ter filhos operáveis. A quarta coluna distingue o que o caso exercita de verificações adicionais recomendadas. O cadastro de um padrão não comprova todos os seus métodos.

## Comandos, edição, seleção e valores

| Caso e classe | Instância | Raiz e padrões observados | Prova atual e limites |
|---|---|---|---|
| 1.1 [TDACButton](../../Source/Controls/DAC.Components.Controls.Button.pas) | `btnKindPrimary` | Button 50000 · Invoke | Confere Salvar, alvo pelo ponto, foco e efeito na barra de estado. Verifica os dois botões divididos, carregamento e destruição durante o clique. |
| 1.2 [TDACCheckBox](../../Source/Controls/DAC.Components.Controls.CheckBox.pas) | `demoCheck` | CheckBox 50002 · Toggle | Alterna, restaura, rejeita Invoke e verifica uma notificação da propriedade de estado. |
| 1.3 [TDACToggleSwitch](../../Source/Controls/DAC.Components.Controls.ToggleSwitch.pas) | `demoToggle` | Button 50000 · Toggle | Alterna e restaura. A raiz é Button com Toggle e sem Invoke. |
| 1.4 [TDACEdit](../../Source/Controls/DAC.Components.Controls.Edit.pas) | `Password` | Group 50026 | Confere nome do editor, sinalização de senha e bloqueio de leitura por propriedade e padrão. |
| 1.5 [TDACTabs](../../Source/Controls/DAC.Components.Controls.Tabs.pas) | `GalleryTabs` | Tab 50018 · Selection | Seleciona um TabItem pela seleção nativa. Verifica ausência de Invoke no item e conta as 11 abas. |
| 2.1 [TDACRadioButton](../../Source/Controls/DAC.Components.Controls.RadioButton.pas) | `demoRadio` | RadioButton 50013 · SelectionItem | Seleciona duas vezes e exige que o segundo rádio de teste conserve o próprio estado. Rejeita Toggle. |
| 2.2 [TDACSlider](../../Source/Controls/DAC.Components.Controls.Slider.pas) | `demoSlider` | Slider 50015 · RangeValue | Recusa 42,5 sem modificar o valor. Escreve 42 e restaura o valor anterior. |
| 2.3 [TDACProgress](../../Source/Controls/DAC.Components.Controls.Progress.pas) | `demoProgress` | ProgressBar 50012 · RangeValue | Confere a flag de somente leitura e recusa a escrita fracionária sem alterar o resultado. |
| 2.4 [TDACNumericEdit](../../Source/Controls/DAC.Components.Controls.NumericEdit.pas) | `Price` | Group 50026 | Compara nomes de grupo e editor nativo e exige acesso ao texto no filho. A precisão BCD exige teste específico. |
| 2.5 [TDACButtonEdit](../../Source/Controls/DAC.Components.Controls.ButtonEdit.pas) | `CustomerCode` | Group 50026 | Invoca o filho de pesquisa e confere o valor resultante do exemplo. |
| 2.6 [TDACMemo](../../Source/Controls/DAC.Components.Controls.Memo.pas) | `Notes` | Group 50026 | Compara os nomes e aceita o filho nativo do tipo Edit ou Document conforme o provedor. |

## Estrutura, indicadores e mensagens

| Caso e classe | Instância | Raiz e padrões observados | Prova atual e limites |
|---|---|---|---|
| 2.7 [TDACContainer](../../Source/Controls/DAC.Components.Controls.Container.pas) | `SelectionsPanel` | Pane 50033 | Localiza a caixa de combinação filha e exige um nome. |
| 2.8 [TDACGridContainer](../../Source/Controls/DAC.Components.Controls.GridContainer.pas) | `OverviewCards` | Pane 50033 | Verifica descendentes na visão Control e ausência de Grid de dados. |
| 2.9 [TDACScrollContainer](../../Source/Controls/DAC.Components.Controls.ScrollContainer.pas) | `viewOrders` | Pane 50033 | Verifica descendentes e ausência de Grid. Testar os eixos de Scroll quando houver transbordamento. |
| 2.10 [TDACSummaryCard](../../Source/Controls/DAC.Components.Controls.SummaryCard.pas) | `Revenue` | Group 50026 | Exige um filho Text com nome para o conteúdo do cartão. |
| 2.11 [TDACBadge](../../Source/Controls/DAC.Components.Controls.Badges.pas) | `Badge3` | Group 50026 | Na variante removível, exige botão com Invoke. Sem comando ligado, a raiz simples pode ser Text. |
| 2.12 [TDACLoading](../../Source/Controls/DAC.Components.Controls.Loading.pas) | `LoadingSpinner` | Pane 50033 | Exclui o spinner da visão Content e rejeita RangeValue. Alterna o controle associado e confere os três indicadores. |
| 2.13 [TDACStatusBar](../../Source/Controls/DAC.Components.Controls.StatusBar.pas) | `StatusBar` | StatusBar 50017 | Verifica o filho Text de ID StatusBar.left. |
| 2.14 [TDACToast](../../Source/Controls/DAC.Components.Controls.Feedback.pas) | `demoToast` | Group 50026 | Confere nome e mensagem e rejeita o padrão Window na notificação. |
| 2.15 [TDACModalDialog](../../Source/Controls/DAC.Components.Controls.Feedback.pas) | `demoModal` | Group 50026 | Confere o grupo e a mensagem do exemplo embutido. Não anuncia uma janela modal no painel. |
| 2.16 [TDACTooltip](../../Source/Controls/DAC.Components.Controls.Feedback.pas) | `demoTooltip` | ToolTip 50022 | Exibe a dica e compara o nome com a ajuda do alvo. |
| 2.17 [TDACBackdrop](../../Source/Controls/DAC.Components.Controls.Backdrop.pas) | `Backdrop` | Serviço | Invoca OpenModal, localiza a janela de confirmação Window 50032 e aciona Cancelar. O serviço não é uma janela. |

## Listas, seletores e paginação

| Caso e classe | Instância | Raiz e padrões observados | Prova atual e limites |
|---|---|---|---|
| 3.1 [TDACComboBox](../../Source/Controls/DAC.Components.Controls.ComboBox.pas) | `Delivery` | ComboBox 50003 · Selection, ExpandCollapse | Expande, seleciona um item, compara a coleção de seleção e recolhe a lista. |
| 3.2 [TDACDateTimePicker](../../Source/Controls/DAC.Components.Controls.DateTimePicker.pas) | `demoPeriodStart` | Group 50026 | Confere o editor e o botão. Abre o calendário com sete colunas, seleciona dia, verifica o passo do horário e cancela os popups. |
| 3.3 [TDACQuickPeriodPicker](../../Source/Controls/DAC.Components.Controls.QuickPeriodPicker.pas) | `demoQuickPeriod` | Button 50000 · ExpandCollapse | Expande e recolhe a seleção de período. |
| 3.4 [TDACPagination](../../Source/Controls/DAC.Components.Controls.Pagination.pas) | `demoPagination` | Group 50026 | Exige um botão com Invoke. O caso da grade também aciona a última página. |

## Árvores, grade, gráficos e relatório

| Caso e classe | Instância | Raiz e padrões observados | Prova atual e limites |
|---|---|---|---|
| 4.1 [TDACTreeView](../../Source/Controls/DAC.Components.Controls.TreeView.pas) | `ManualTree` | Tree 50023 · Selection | Confere seleção da árvore e do nó. Quando o nó tem filhos, expande, confere o filho e recolhe. |
| 4.2 [TDACDBTreeView](../../Source/Controls/DAC.Components.Controls.DBTreeView.pas) | `BoundTree` | Tree 50023 · Selection | Exercita o mesmo contrato na árvore vinculada. A edição da origem depende de permissões adicionais. |
| 5.1 [TDACDBGrid](../../Source/Controls/DAC.Components.Controls.DBGrid.pas) | `demoDBGrid` | DataGrid 50028 · Selection, Scroll, Grid, Table | Consulta cabeçalhos e as 60 células da primeira página sem mover o cursor. Executa a ação do pedido, traz a décima linha para a tela, muda de página e exige rejeição da ação antiga. |
| 6.1 [TDACChart](../../Source/Controls/DAC.Components.Controls.Charts.pas) | `demoBarChart` | Group 50026 | Conta descendentes nos seis gráficos da galeria. A ação de cada marca depende da configuração e dos eventos ligados. |
| 6.2 [TDACStatusTimelineChart](../../Source/Controls/DAC.Components.Controls.StatusTimelineChart.pas) | `demoStatusTimeline` | Group 50026 | Confere um intervalo textual e ausência de seleção no grupo. |
| 6.3 [TDACReportViewer](../../Source/Controls/DAC.Components.Controls.ReportViewer.pas) | `demoReportViewer` | Pane 50033 | Confere sete descendentes no exemplo e ausência de TextPattern na raiz. Invoca a próxima página e o zoom e verifica a mudança de estado. |

## Escolhas que mudam conforme o componente

- **Campo composto.** A raiz `Group` reúne informação de formulário. O editor nativo pode ter `Value` ou `Text`. Use a busca no filho para confirmar o conteúdo permitido. Uma ação ao lado do campo é um botão próprio.
- **Lista e coleção.** Quem contém a seleção e quem é selecionado expõem interfaces distintas. Verifique o item e a coleção devolvida pelo pai. Ao recarregar itens, proteja referências antigas.
- **Árvore.** O [descritor comum](../../Source/Controls/DAC.Components.Controls.TreeView.Accessibility.pas) usa `TreeItem` por nó projetado. A caixa de marcação, quando disponível, é outro alvo. A expansão de um ramo, a seleção de uma linha e a marcação da caixa têm efeitos diferentes.
- **Grade.** O [leitor local opcional](../../Source/Controls/DAC.Components.Controls.DBGrid.ClientDataSetUIA.pas) trabalha com cursor independente em conjuntos locais elegíveis de até 512 registros. Fontes remotas, filtradas, parciais, vinculadas a mestre ou com campos incompatíveis têm limites descritos no [guia de integração](../arquitetura/implementacao-uiautomation-dac.md). Evite prometer a página completa fora dessas condições.
- **Gráfico.** Texto estático, legenda com alternância, série selecionável e ponto com evento configurado precisam de provas diferentes. Exercite cada combinação que a nova implementação anunciar. A presença das marcas só prova a projeção da estrutura.
- **Serviço e janela.** O painel `demoModal` e a janela `TConfirmacaoPedido` são exemplos diferentes. A presença de uma cortina visual também não transforma o serviço de backdrop em uma janela.

Ao desenhar uma família nova, use esta matriz como comparação inicial. Confirme o contrato do tipo escolhido, acrescente as provas que faltam e registre uma nova execução. O [capítulo 5](05-uia-validacao.md) mostra onde atualizar os vetores, os totais e a validação do processo.
