# Auditoria de textos e estilos VCL da DAC

> **Diagnóstico anterior à mudança.** O [resultado da implementação](migracao-skia.md#independência-de-estilos-vcl) substitui as conclusões sobre o estilo ativo, os registros automáticos, a cor do ComboBox, a confirmação e a altura do exemplo de e-mail. As observações, medições e linhas de código abaixo descrevem a versão examinada antes da correção. Os demais achados de contraste, escala e tipografia permanecem para revisão.

**12/12/2026 · Delphi 10.2 Tokyo · Win32 Release · revisão local sobre `341a389`**

O desenho dos textos visíveis segue a decisão de usar Windows/VCL. **Não encontrei nenhum dos 32 componentes da paleta desenhando letras com o Skia.** A medição tem uma ressalva na API pública. A legibilidade tem falhas reproduzíveis no Demo, sobretudo na seleção fechada do ComboBox e nas mensagens de validação.

O escopo cobre os 150 arquivos Pascal de `Source`, os registros e pacotes, os formulários do [Demo oficial](../../demo/README.md) e as chamadas indiretas. O critério foi seguir a legenda até quem a desenha, conferir como se obtém a medida e verificar o resultado na tela. A [premissa de texto](../../.agents/PREMISSAS_MOTOR_RENDERIZACAO_SKIA.md#9-texto-imagens-e-efeitos) se aplica também a popups, valores de dados, legendas e mensagens.

## De onde vem o visual estilizado

**O Demo ainda pede um estilo VCL global.** O [projeto](../../demo/Demo.dproj#L64) incorpora `Windows10.vsf` e o [programa](../../demo/Demo.dpr#L20) chama `TStyleManager.TrySetStyle('Windows10')` antes de criar a janela. O botão [Tema claro / Tema escuro](../../demo/Demo.Principal.pas#L335) troca o tema da DAC e atualiza os componentes. O estilo global continua configurado separadamente. A chamada de inicialização já existia em `341a389`.

Comparei os bytes do arquivo `Styles/Windows10.vsf` instalado com o Tokyo com o recurso do Demo. A sequência completa de 35.481 bytes está em `Demo.res` e em ambos os `Demo.exe` Win32, Debug e Release. O programa ignora o retorno de `TrySetStyle`. A validação atual não registra `ActiveStyle.Name` ou uma contagem geral de instâncias de hooks.

### Caminhos do Demo oficial

| Onde | Como o estilo pode participar |
|---|---|
| [Galeria](../../demo/Demo.Principal.pas#L47) e [janela de confirmação](../../demo/Demo.Confirmacao.pas#L15) | Ambas derivam de `TForm` e mantêm os elementos de estilo padrão. Com o estilo personalizado ativo, a VCL usa `TFormStyleHook` para a moldura, título, botões da janela e tratamento do fundo. A mensagem dentro da confirmação é um componente DAC distinto da janela. |
| [Calendário e horário](../../Source/Controls/DAC.Components.Controls.DateTimePickerPopup.pas#L96) | O popup é um `TForm` sem borda e continua elegível para o hook de formulário. O calendário e os horários têm desenho próprio. |
| [Lista do ComboBox](../../Source/Controls/DAC.Components.Controls.ComboBox.pas#L941), [período rápido](../../Source/Controls/DAC.Components.Controls.QuickPeriodPickerPopup.pas#L102) e [máscara do Backdrop](../../Source/Controls/DAC.Components.Controls.Backdrop.Window.pas#L49) | As três janelas definem `StyleElements := []`. A API opcional [Backdrop.MessageDialog](../../Source/Controls/DAC.Components.Controls.Backdrop.pas#L101) cria um diálogo VCL padrão, distinto do formulário de confirmação usado na galeria. |
| [Valor fechado do ComboBox](../../Source/Controls/DAC.Components.Controls.ComboBox.pas#L480) e tamanho de página | O `TLabel` interno conserva `seFont`. É um controle gráfico sem janela. O próprio rótulo usa `StyleServices.DrawText` e a cor do estilo pode prevalecer sobre `Font.Color`, mesmo sem um hook para o rótulo. As prévias de [Edit](../../Source/Controls/DAC.Components.Controls.Edit.pas#L349) e [Memo](../../Source/Controls/DAC.Components.Controls.Memo.pas#L447) também criam rótulos desse tipo no caminho do designer. |
| Editores [Edit](../../Source/Controls/DAC.Components.Controls.Edit.pas#L339), [Memo](../../Source/Controls/DAC.Components.Controls.Memo.pas#L436) e [ComboBox](../../Source/Controls/DAC.Components.Controls.ComboBox.pas#L466) | Os controles nativos internos desativam os elementos de estilo. Os [rótulos de apoio](../../Source/Controls/DAC.Components.Controls.FieldSupport.pas#L517) retiram `seFont` e o [título do Container](../../Source/Controls/DAC.Components.Controls.Container.pas#L300) desativa todos os elementos. |
| [Abas](../../Source/Controls/DAC.Components.Controls.Tabs.pas#L757), [páginas](../../Source/Controls/DAC.Components.Controls.Tabs.pas#L956), [grade](../../Source/Controls/DAC.Components.Controls.DBGrid.pas#L573) e [área rolável](../../Source/Controls/DAC.Components.Controls.ScrollContainer.pas#L142) | Desativam os elementos de estilo. A DAC ainda pode personalizar a rolagem pelo DC da janela na [grade](../../Source/Controls/DAC.Components.Controls.DBGrid.pas#L1913) e no [ScrollContainer](../../Source/Controls/DAC.Components.Controls.ScrollContainer.pas#L465). A aparência da barra, sozinha, não identifica o hook. |

Dos [32 componentes da paleta](../../Source/DesignTime/DAC.Components.Design.Register.pas#L46), 29 esvaziam `StyleElements` diretamente ou por herança na configuração examinada. `TDACBackdrop` é um `TComponent`. [TDACSummaryCard](../../Source/Controls/DAC.Components.Controls.SummaryCard.pas#L42) e [TDACChart](../../Source/Controls/DAC.Components.Controls.Charts.pas#L32) derivam de `TCustomControl` e mantêm os valores padrão. Para esses dois, não localizei registro próprio da VCL na cadeia de herança do Tokyo. São candidatos ao hook comum quando a unit de registro da DAC é carregada.

### O que continua nos pacotes da DAC

Os pacotes [Runtime](../../Package/DACSkiaComponentsRuntime.dpk#L183) e [completo](../../Package/DACSkiaComponents.dpk#L184) incluem a unit [Hooks.Register](../../Source/Hooks/DAC.Components.Hooks.Register.pas#L47). Ela registra **27 associações com três classes** na inicialização e desfaz o registro na finalização. São 26 classes da paleta e uma classe de apoio.

| Hook próprio | Registros diretos e responsabilidade |
|---|---|
| [TDACDBGridScrollStyleHook](../../Source/Hooks/DAC.Components.Hooks.DBGridScroll.pas#L51) | `TDACDBGrid`. Desenha as barras de rolagem e o canto na área não cliente quando assume o controle. |
| [TDACScrollContainerStyleHook](../../Source/Hooks/DAC.Components.Hooks.ScrollContainer.pas#L72) | `TDACScrollContainer`. Trata a rolagem do contêiner na área não cliente. |
| [TDACSkiaControlStyleHook](../../Source/Hooks/DAC.Components.Hooks.SkiaControls.pas#L25) | 25 classes. Solicita repintura em mudanças de mouse, estado, fonte, texto e foco. Desliga explicitamente a substituição de pintura cliente, não cliente e limpeza do fundo. |

Os 25 registros do hook comum, omitindo o prefixo `TDAC`, são os seguintes.

- **Entrada e seleção** · Button, Edit, ComboBox, Memo, CheckBox, RadioButton, ToggleSwitch, Slider.
- **Estrutura e dados** · Container, GridContainer, TreeView, DBTreeView, Pagination.
- **Informação** · SummaryCard, Chart, Badge, Progress, Loading, Toast, ModalDialog, StatusBar, StatusTimelineChart, ReportViewer, Tooltip.
- **Apoio** · SkiaControl, fora da paleta.

ButtonEdit, NumericEdit e DateTimePicker derivam de Edit. QuickPeriodPicker deriva de Button. Podem herdar o registro caso a rota de estilo esteja habilitada. Tabs e Backdrop também ficam fora da lista de registros diretos.

**Vínculo verificado.** Os pacotes de execução estão [desabilitados no Demo](../../demo/Demo.dproj#L56). A pasta `Source/Hooks` pertence ao caminho de busca, mas a árvore de dependências do Demo não importa a unit de registro. As DCUs de hooks estão nas saídas dos dois pacotes. Os nomes das três classes e da unit de registro aparecem em ambas as BPLs Release e estão ausentes dos executáveis Debug e Release. Os hooks da própria VCL estão presentes nos executáveis.

O [observador da grade](../../demo/Demo.ValidacaoSkia.pas#L519) registrou `hooks=0 horizontal=1 vertical=1` nos dois temas. O [critério de validação](../../demo/Demo.ValidacaoSkia.pas#L104) exige, nesse caminho, que o controle desenhe as barras com Skia e as apresente por `BitBlt` no DC da janela. Isso explica por que as barras mantêm o visual da DAC mesmo com zero hooks. A contagem se limita à rolagem da grade.

**Base da análise de VCL.** Consultei os fontes locais de `Studio/19.0/source/vcl` na instalação usada no projeto. `Vcl.Controls.pas` (5397, 10032–10046) define os elementos padrão e condiciona a rota normal a `StyleElements <> []` e outros requisitos. `Vcl.Styles.pas` (3484–3519) procura o primeiro registro na cadeia de herança. `Vcl.Forms.pas` (3620, 7856, 14713–14724 e 15549) registra o hook dos formulários e trata sua moldura. `Vcl.StdCtrls.pas` (2190–2209 e 2606–2616) e `Vcl.Styles.pas` (4084–4133) mostram a precedência da cor do estilo para rótulos. A chamada a `SetWindowTheme` atua no tema nativo de uma janela e é distinta do mecanismo de estilos globais da VCL.

**Como isolar o efeito em uma próxima alteração.** No próprio Demo, registrar o estilo ativo e comparar as mesmas telas com o estilo nativo `Windows`. Para manter o Demo independente do estilo externo, remover nele a ativação e o recurso `Windows10.vsf`. Manter o tema claro/escuro da DAC e proteger a cor dos rótulos também para os consumidores que ativam estilos. Evitar alterar o estilo global das aplicações a partir da biblioteca. Retirar os hooks dos pacotes exigiria avaliar separadamente os consumidores que habilitam estilos e rolagem.

## Ordem recomendada de correção

### 1. Tornar legível a opção selecionada no tema escuro

**Confirmado em duas páginas.** Em Datas e seleção, o valor “Normal” do campo Modalidade aparece preto sobre verde quase preto. A lista aberta apresenta as opções com as cores do tema. Ao selecionar “Expressa”, o campo fechado volta a exibir texto preto. Em Pedidos, “10 / pagina” tem o mesmo problema. A lista aberta mostra até “100 / pagina” por inteiro.

A [paginação](../../Source/Controls/DAC.Components.Controls.Pagination.pas#L169) usa o mesmo `TDACComboBox`. Em [UpdateChildBounds](../../Source/Controls/DAC.Components.Controls.ComboBox.pas#L1652), `csDropDownList` oculta o editor e mostra um `TLabel` chamado `FDesignValueLabel`, inclusive em execução. [UpdateDesignValuePreview](../../Source/Controls/DAC.Components.Controls.ComboBox.pas#L1772) atribui a cor resolvida. O [popup](../../Source/Controls/DAC.Components.Controls.ComboBox.pas#L818) usa outra camada nativa.

O tema prevê `#E6F1EA` para o texto normal. Nas capturas, a cor de maior contraste dos caracteres foi `#000000` sobre `#0F1813`. A divergência está localizada no caminho do rótulo fechado. A VCL dá preferência à cor do estilo nesse caminho. Isolar o efeito removendo `seFont` apenas desse rótulo e conferir também a ordem de atualização e a [aplicação recursiva do tema aos TLabel](../../Source/DesignSystem/DAC.Components.DesignSystem.ComponentStyle.pas#L99) pelas [abas](../../Source/Controls/DAC.Components.Controls.Tabs.pas#L965). Preservar as versões editáveis e a semântica do controle.

**Aceite no Demo.** Conferir os pixels internos do valor após abrir, escolher, fechar, tirar o foco e trocar o tema. Repetir na paginação. Verificar a cor final junto com o fundo, pois a propriedade `Font.Color` sozinha não demonstra o resultado.

### 2. Reservar a altura completa da mensagem do campo

**Confirmado nos dois temas.** A parte inferior de “Informe um e-mail válido” é cortada. O [DFM do exemplo](../../demo/Demo.Principal.dfm#L734) informa 66 px antes de atribuir o rótulo e o erro. O [cálculo de altura](../../Source/Controls/DAC.Components.Controls.FieldSupport.pas#L336) requer 70 px nessa configuração. São 20 px até a moldura, 30 px de campo, 4 px de intervalo e 16 px de mensagem. Sobram somente 12 px para a mensagem.

[SetErrorText](../../Source/Controls/DAC.Components.Controls.Edit.pas#L964) só amplia a altura se o controle tiver até 50 px nesse caso. [SetBounds](../../Source/Controls/DAC.Components.Controls.Edit.pas#L1035) já protege o mínimo ao receber uma nova geometria, mas o erro chega depois da altura no DFM. O último pixel da mensagem aparece em y = 394, exatamente na última linha do controle na captura do cliente.

Reavaliar o mínimo depois de carregar o DFM e ao ativar a linha de apoio. Preservar alturas maiores. Revisar também `HelperText`, `CounterText`, os descendentes de Edit e os [setters do ComboBox](../../Source/Controls/DAC.Components.Controls.ComboBox.pas#L1296). A reprodução visual foi no Edit. Há outro risco no [layout de apoio](../../Source/Controls/DAC.Components.Controls.FieldSupport.pas#L577), que entrega a mesma largura inteira à mensagem e ao contador.

**Aceite no Demo.** Conferir as duas ordens de atribuição, ajuda longa, erro e contador simultâneos, acentos e letras com descendentes. Verificar que o texto termina dentro da área do campo e não alcança o contador.

### 3. Resolver a cor do texto junto com a superfície final

Os valores abaixo servem para priorizar ajustes. A referência de 4,5:1 para texto comum e o cálculo de luminância relativa vêm do [W3C, entendimento do critério 1.4.3](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html). Trata-se de uma referência de leitura para esta auditoria de desktop. Os valores são arredondados. Nos casos de texto nativo controlado pelo sistema, registrei o pixel de maior contraste em uma região interna do texto sobre fundo uniforme. Nos demais, comparei as cores declaradas com as observadas. A suavização varia nas bordas dos caracteres.

| Região e tema | Texto / fundo | Contraste aproximado |
|---|---|---:|
| Modalidade e tamanho da página, escuro | `#000000` / `#0F1813` | 1,16:1 |
| Botão Revisar, escuro | `#E6F1EA` / `#F5C842` | 1,37:1 |
| Concluído e Entregue, escuro | `#FFFFFF` / `#4CD964` | 1,84:1 |
| Aguardando, escuro | `#FFFFFF` / `#F2A93B` | 2,00:1 |
| Dica “Nome ou documento”, escuro | `#575757` / `#0F1813` | 2,50:1 |
| Aguardando, claro | `#FFFFFF` / `#D88917` | 2,80:1 |
| Cancelado, escuro | `#FFFFFF` / `#FF5E5E` | 2,99:1 |
| Salvar, fundo verde em repouso | `#FFFFFF` / `#43982D` | 3,64:1 |
| Título de cartão, escuro | `#6F7C74` / `#0D1E14` | 3,97:1 |
| Título de cartão, claro | `#758076` / `#FDFEFD` | 4,07:1 |

O [botão de aviso](../../Source/DesignSystem/DAC.Components.DesignSystem.ControlTokens.pas#L1696) usa o texto do campo sobre amarelo, mesmo no escuro. [Badge preenchido](../../Source/Controls/DAC.Components.Controls.Badges.pas#L621) e [etiquetas da grade](../../Source/Controls/DAC.Components.Controls.DBGrid.BadgePainter.pas#L253) usam branco em vários fundos. O [cartão](../../Source/DesignSystem/DAC.Components.DesignSystem.ControlTokens.pas#L1767) reutiliza a cor de desabilitado no título. A dica do Edit usa [TextHint](../../Source/Controls/DAC.Components.Controls.Edit.pas#L1426) em execução e [InputPlaceholder](../../Source/Controls/DAC.Components.Controls.Edit.pas#L1328) no designer.

Priorizar pares de texto e fundo por estado. Conferir também dia selecionado e OK no calendário, botões sob o mouse, mensagens e etiquetas de dados. Preservar o editor nativo, a seleção, o cursor e o IME.


### 4. Revisar tamanhos, medição e limites

Há três pontos de entrada para textos próprios, além dos controles VCL e editores nativos.

- [Text e TextCentered](../../Source/Skia/DAC.Components.Skia.Renderer.pas#L386) enfileiram itens em `IDACNativeTextSink`. Há 21 chamadas nas oito units de controles e uma no [painter de gráficos](../../Source/Skia/DAC.Components.Skia.ChartPainter.pas#L135). ComboBox e calendário também enfileiram texto diretamente. A [camada nativa](../../Source/Controls/DAC.Components.Controls.SystemText.pas#L280) usa altura em pixels, pede ClearType e chama `DrawText`. No modo centralizado, o limite é o retângulo recebido e `MaxWidth` não restringe esse retângulo. Sem uma camada conectada, o renderer descarta o texto. Quem usa o painter de gráficos separadamente precisa fornecer essa camada para os rótulos.
- [TDACSystemText](../../Source/Controls/DAC.Components.Controls.SystemText.pas#L444) é um controle gráfico de apoio que usa `Canvas.Font.Size` em pontos e `DrawText`. [Antes da criação da janela do pai](../../Source/Controls/DAC.Components.Controls.SystemText.pas#L501), usa estimativas. Convém conferir o novo cálculo quando o controle ganha um pai e ao mudar DPI. A qualidade de fonte pode ser a herdada da VCL. O uso de Windows por si só não garante uma configuração única de suavização.
- Grade, árvores, abas, cartões, paginação e gráficos têm rotinas próprias de medição ou pintura nativa. O quadro abaixo identifica os caminhos de cada família.

**Ressalva à decisão de medir pelo Windows.** Os dois métodos [públicos](../../Source/Skia/DAC.Components.Skia.Renderer.pas#L48) [TDACSkiaRenderer.MeasureText](../../Source/Skia/DAC.Components.Skia.Renderer.pas#L299) e [FitTextWithEllipsis](../../Source/Skia/DAC.Components.Skia.Renderer.pas#L142) ainda usam métricas de `ISkFont`. Não encontrei consumo dessas rotinas nos fluxos de texto dos componentes ou do Demo. Preservar as assinaturas públicas. Antes de alterar a semântica de medição, avaliar o impacto em clientes externos e testar no Demo a equivalência com os limites do desenho nativo.

**Critério de leitura.** Os seletores corrigidos usam 14 px. Isso não estabelece uma medida mínima universal. Priorizar os valores de 9 e 10 px e evitar comparar números em pontos diretamente com alturas em pixels. Conferir textos longos, caracteres combinados, acentos e o caractere literal `&`. Rótulos com `ShowAccelChar` ativo podem interpretar `P&D` como uma tecla de atalho. Preservar mnemônicos intencionais.

## Inventário dos 32 componentes

Os nomes da tabela omitem o prefixo `TDAC`. Os tamanhos se referem à configuração examinada.

| Componente | Onde o texto chega à tela | Resultado ou ajuste |
|---|---|---|
| Button, QuickPeriodPicker | [Button](../../Source/Controls/DAC.Components.Controls.Button.pas#L1274) usa TDACSystemText. O [popup de períodos](../../Source/Controls/DAC.Components.Controls.QuickPeriodPickerPopup.pas#L140) usa botões DAC. | Conferir arredondamento de 7,5 e 8 pt, que pode produzir o mesmo tamanho nas duas variantes. |
| Edit, ButtonEdit, NumericEdit, DateTimePicker | [Editor mascarado](../../Source/Controls/DAC.Components.Controls.Edit.pas#L339), [rótulos de campo](../../Source/Controls/DAC.Components.Controls.FieldSupport.pas#L512), botão de ação e [sufixo](../../Source/Controls/DAC.Components.Controls.NumericEdit.pas#L958). O [calendário](../../Source/Controls/DAC.Components.Controls.DateTimePickerPopup.pas#L191) e os horários usam a camada nativa. | Conferir altura do erro, contador, cor da dica e contraste de dia selecionado. |
| Memo | [TMemo](../../Source/Controls/DAC.Components.Controls.Memo.pas#L436) e rótulos nativos. | Conferir 8 pt do conteúdo em relação aos 9 pt de outros campos. |
| ComboBox | [Editor nativo ou rótulo](../../Source/Controls/DAC.Components.Controls.ComboBox.pas#L1652) e [camada da lista](../../Source/Controls/DAC.Components.Controls.ComboBox.pas#L860). | Falha de cor reproduzida no valor fechado em tema escuro. |
| CheckBox, RadioButton, ToggleSwitch | [TDACSelector](../../Source/Controls/DAC.Components.Controls.CheckBox.pas#L458), com [14 px](../../Source/DesignSystem/DAC.Components.DesignSystem.ControlTokens.pas#L1291). | O Demo mediu 13 px de altura de tinta nas três legendas em ambos os temas. |
| Slider | [Camada nativa](../../Source/Controls/DAC.Components.Controls.Slider.pas#L368). | Valor em 10 px. |
| Container | [Título](../../Source/Controls/DAC.Components.Controls.Container.pas#L300) em rótulo VCL e subtítulo em TDACSystemText. | Medição do título com [TextHeight](../../Source/Controls/DAC.Components.Controls.Container.pas#L923). |
| Tabs | [Medição](../../Source/Controls/DAC.Components.Controls.Tabs.pas#L359) e [desenho](../../Source/Controls/DAC.Components.Controls.Tabs.pas#L463) em canvas VCL. | Reserva de largura para a legenda ativa em negrito. |
| GridContainer, ScrollContainer, Loading, Backdrop | Estrutura, rolagem, indicação de carga e máscara. | Sem texto próprio nas superfícies. Os filhos e eventuais diálogos têm desenho independente. |
| SummaryCard | [Fonte](../../Source/Controls/DAC.Components.Controls.SummaryCard.pas#L488), [medição](../../Source/Controls/DAC.Components.Controls.SummaryCard.pas#L594) e [desenho nativo](../../Source/Controls/DAC.Components.Controls.SummaryCard.pas#L666). | Rever a cor do título. |
| Badge, Progress, StatusBar | [Etiqueta](../../Source/Controls/DAC.Components.Controls.Badges.pas#L467), [progresso](../../Source/Controls/DAC.Components.Controls.Progress.pas#L271) e [rodapé](../../Source/Controls/DAC.Components.Controls.StatusBar.pas#L151) na camada nativa. | 12, 9 e 11 px. Conferir o valor do progresso sobre as partes preenchida e vazia. |
| Toast, ModalDialog, Tooltip | [Título e mensagem](../../Source/Controls/DAC.Components.Controls.Feedback.pas#L238) compartilhados e [dica](../../Source/Controls/DAC.Components.Controls.Feedback.pas#L465) na camada nativa. | 12 e 11 px para título e mensagem. Dica de 10 px. A janela de confirmação apareceu clara com a galeria escura. Verificar a propagação do tema ao formulário separado. |
| Pagination | [Botões e ComboBox](../../Source/Controls/DAC.Components.Controls.Pagination.pas#L169), mais [canvas VCL](../../Source/Controls/DAC.Components.Controls.Pagination.pas#L381). | Mesmo problema do ComboBox. Corrigir a grafia de “página” no [texto formatado](../../Source/Controls/DAC.Components.Controls.Pagination.pas#L414). |
| DBGrid | [Fonte, medidas e desenho por HDC](../../Source/Controls/DAC.Components.Controls.DBGrid.NativeText.pas#L27) para títulos, células, ações, etiquetas e rodapé. | Fonte padrão de 8 pt. Conferir etiquetas por estado. |
| TreeView, DBTreeView | [Pintor comum](../../Source/Controls/DAC.Components.Controls.TreeView.Painter.pas#L329) com texto Windows. | Conferir recorte em colunas estreitas e nós profundos. |
| Chart | [Fonte do motor](../../Source/Skia/DAC.Components.Charts.Engine.pas#L323) e [medição e desenho por HDC](../../Source/Skia/DAC.Components.Charts.Engine.pas#L441). | [Arial configurável](../../Source/Controls/DAC.Components.Charts.Options.pas#L540), 12 px no caso examinado. Rever o encurtamento manual por unidade UTF-16 antes da elipse nativa. |
| StatusTimelineChart | [Horários](../../Source/Controls/DAC.Components.Controls.StatusTimelineChart.pas#L382), estado vazio e [legendas](../../Source/Controls/DAC.Components.Controls.StatusTimelineChart.pas#L430) na camada nativa. | Horários e legendas de 10 px, estado vazio de 12 px. Revisar a grafia de “Instável”. |
| ReportViewer | [Barra, título e corpo](../../Source/Controls/DAC.Components.Controls.ReportViewer.pas#L154) na camada nativa. | 11, 16 e 9 px. Ao ampliar de 100% para 110%, só mudou o indicador. [ZoomPercent](../../Source/Controls/DAC.Components.Controls.ReportViewer.pas#L244) não redimensiona texto ou página nesse desenho. Revisar “Relatório” e “Período”. |

## Verificação e limites

Executei exclusivamente o [Demo oficial](../../demo/Demo.dproj), Win32 Release, com `-validar-skia -capturar -evidencias-locais`. Revisei as 22 capturas de cliente de 1194 × 764 px, correspondentes às 11 páginas nos dois temas. Os arquivos com sufixo `-1` correspondem ao tema escuro e os com `-2` ao claro. O log terminou em `PASS Demo`, com saldo zero de objetos GDI e USER em três ciclos. A [verificação da fila de texto](../../demo/Demo.ValidacaoSkia.pas#L207) conta comandos e não avalia todas as cores, limites ou letras.

Na interação com o mesmo Demo, conferi troca de opção, lista da paginação, calendário, período rápido, horário, dica, confirmação, rolagem da linha do tempo e zoom. As capturas automáticas documentam as páginas em repouso. As interações transitórias são observações da sessão. Não foram simuladas aplicações consumidoras. Permanecem em aberto o designer do Delphi, os DFMs históricos, outros DPIs, todas as combinações de foco e estado e a comparação controlada com o estilo VCL global desativado.

A auditoria preserva os fontes, os contratos e os projetos. As recomendações acima estão pendentes de implementação.
