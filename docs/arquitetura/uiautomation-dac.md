# UI Automation nos componentes da paleta DAC

Estudo revisado • 13/12/2026 • Delphi VCL Win32 • 32 componentes

## 1. Decisão recomendada

**Usar o tipo oficial do Windows que descreve a função de cada alvo e implementar o contrato completo desse tipo.** Para o comando Salvar, a proposta é `Button` com `Invoke`. Para o [interruptor da galeria](../../demo/Demo.Principal.dfm#L919), `Button` com `Toggle`. Para o `TDACCheckBox`, `CheckBox` com `Toggle`. A mesma classe base `TDACSelector` admite papéis diferentes conforme o comportamento.

A [especificação da Microsoft](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-controltypesoverview) exige coerência entre tipo, propriedades, padrões de interação, eventos e estrutura da árvore. A [matriz oficial](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-controlpatternmapping) serve para localizar candidatos. A ficha individual de cada tipo define as condições que precisam ser verificadas. A coluna de destino deste estudo é uma proposta técnica, sem certificação de que esses padrões já respondem no Demo.

### O que mudou na revisão

| Decisão anterior ou incompleta | Decisão revisada | Consequência verificável |
|---|---|---|
| Usar o mesmo tipo para caixa e interruptor | O interruptor segue a referência de [ToggleSwitch da Microsoft](https://learn.microsoft.com/en-us/uwp/api/windows.ui.xaml.automation.peers.toggleswitchautomationpeer?view=winrt-26100) e usa `Button` com `Toggle`. A caixa mantém `CheckBox`. | O leitor distingue os papéis. Ambos informam estado, sem executar um segundo comando por `Invoke`. |
| Tratar o seletor de data e hora como um único caso | A entrada manual é editável. O calendário e o painel de hora têm estruturas diferentes e operações próprias. | No modo de hora, um comando de incremento precisa comunicar a quantidade real de minutos. |
| Inferir progresso pela animação | Reservar `ProgressBar` indeterminado para uma operação identificável. Animação ilustrativa pode ficar fora da árvore de conteúdo. | O temporizador não gera avisos de início, fim ou porcentagem de uma operação inexistente. |
| Incluir edição genérica na homologação da grade | A grade configura leitura de células. A marca de seleção é uma operação independente que pode gravar um campo. | O acesso a uma célula não permite escrita. A marcação exige uma ação autorizada e verificável. |
| Descrever o gráfico só como resumo, imagem ou ponto clicável | Modelar separadamente visibilidade da legenda, seleção de dados, paginação e comandos. | Uma imagem estática não substitui uma série que o usuário consegue mostrar ou ocultar. |
| Tratar os valores de página e zoom como prova de navegação documental | A prévia atual desenha os indicadores. Exigir conteúdo e intervalos navegáveis antes de oferecer `Document`. | Não anunciar uma página diferente ou transformação que o modelo ainda não entrega. |

A revisão dos 32 componentes resultou em **6 correções de escopo ou mapeamento, 7 decisões condicionadas ao contexto, 16 especificações detalhadas e 3 mantidas**. A classificação compara versões do estudo. Ela não mede quantos controles estão implementados ou apresentam falhas.

### Limites da arquitetura

- Integrar pelo controle que conhece o estado, preservando os editores, HWNDs, eventos, foco, DFMs e classes atuais. Nenhum novo componente obrigatório na paleta ou nos formulários dos consumidores.
- Skia mantém formas e ícones. O Windows mede e apresenta os textos. O Design System resolve cores e estados. Os provedores consomem estado e geometria fora da pintura e dispensam StyleHook adicional.
- Preservar o provedor nativo quando satisfizer o contrato. Expor alvos virtuais somente para partes significativas que ainda não tenham representação adequada. A aparência de um controle e sua classe ancestral são evidências insuficientes para definir o tipo.
- Começar com botão, caixa e interruptor no mesmo piloto. Verificar senha e abas desde o início. Falha de proteção, duplicação de comando ou perda de foco impedem a expansão para as outras famílias.

**Escopo da revisão.** Revisão documental e estática sobre os fontes do checkout e os cabeçalhos do Windows SDK, com reaproveitamento da coleta anterior no Demo. Não houve nova execução ou recompilação nesta revisão. Os contratos propostos ainda precisam ser implementados e medidos.

## 2. O que o Windows mostrou no Demo

### Amostra e método da coleta anterior

- Checkout `codex/barra-titulo-dac`, base `3fd3a28`, com alterações locais anteriores, inclusive em `Memo`, `Tabs` e `Demo.ValidacaoSkia`. A amostra corresponde ao executável local, sem garantia de reprodutibilidade a partir do commit isolado.
- [Demo oficial](../../demo/Demo.dproj), `Build/Exe/Win32/Release/Demo.exe`, 5.766.656 bytes. SHA-256 `E6E922E1C468CB86D5140C0BCB230E2E24D5FCBF9768E06247C80C50027A3AE4`. Windows NT 10.0.26300. Executável existente, sem recompilação. A referência do projeto é [Delphi 10.2 Tokyo e Win32](../components/instalacao.md), com Skia4Delphi 7.1.0 no ambiente analisado.
- Inspeção da árvore textual de acessibilidade da janela, acompanhada da tela, de navegação por teclado e de cliques em casos selecionados. Uma amostra por página ativa, incluindo o painel da página e os seus descendentes. Excluídos a moldura, a barra de título, o seletor principal de páginas, o cabeçalho geral e a barra de estado comum.
- O inspetor apresenta papéis normalizados. Não houve consulta direta a `GetCurrentPattern`, captura de eventos COM, comparação individual das três visões UIA ou sessão com leitor de tela. “Ausente” abaixo significa ausente na projeção consultada. A [documentação das visões da árvore](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-treeoverview) explica por que clientes podem mostrar subconjuntos distintos.

### Contagem por página ativa

| Página | Elementos | Painéis | Painéis sem nome | Demais papéis observados |
|---|---:|---:|---:|---|
| Visão geral | 14 | 14 | 9 | Nenhum |
| Botões | 27 | 27 | 14 | Nenhum |
| Campos | 24 | 14 | 13 | 10 editores |
| Datas e seleção | 19 | 16 | 11 | 3 editores |
| Contêineres e abas | 15 | 8 | 6 | 3 editores, 1 conjunto de abas e 3 abas |
| Indicadores | 17 | 17 | 10 | Nenhum |
| Mensagens | 7 | 7 | 4 | Nenhum |
| Grade de dados | 19 | 14 | 8 | 1 barra de rolagem, 3 botões e 1 cursor da barra |
| Árvores | 6 | 6 | 3 | Nenhum |
| Gráficos | 16 | 11 | 10 | 1 barra de rolagem, 3 botões e 1 cursor da barra |
| Relatórios | 7 | 7 | 2 | Nenhum |
| **Total** | **171** | **141** | **90** | **30 ocorrências de outros papéis** |

**141 de 171 ocorrências (82,5%) apareceram como painel.** Há contêineres legítimos, repetições estruturais entre páginas e controles que nem chegam a aparecer. Essa proporção descreve a árvore inspecionada. Não é uma nota de acessibilidade dos 32 componentes. Os seis botões contabilizados nas linhas de grade e gráficos pertenciam às barras de rolagem.

### Evidências que orientam a implementação

| Interação ou tela | Evidência atual | O que ainda precisa ser demonstrado |
|---|---|---|
| Botões | “Ver pedidos”, “Salvar”, “Excluir”, “Cancelar”, “Indisponível” e “Salvando” apareceram como painéis. O estado desabilitado apareceu em “Indisponível”. | Encontrar um botão, invocá-lo, observar um efeito e recusar a ação durante carregamento. |
| Campos | Dez editores na página. Nove indicavam possibilidade de alteração e um não trazia essa indicação. O texto “Nome ou documento” aparecia como descrição. | Nome persistente após digitação, `Text`, `Value`, máscara, somente leitura e sigilo. Nenhum valor de senha foi registrado. |
| [Enviar por e-mail](../../demo/Demo.Principal.dfm#L905) | Após clicar, o visto apareceu e o foco passou ao painel com esse nome. O papel continuou igual e a inspeção não indicou a marcação. Rádio e interruptor também apareciam como painéis. | Observar `ToggleState` e um evento por transição. No rádio, observar `IsSelected`. |
| [Modalidade](../../demo/Demo.Principal.dfm#L893) | Ao abrir, a tela mostrou “Normal”, “Expressa” e “Retirada”. Na árvore da janela principal surgiu um painel sem nome com foco. Não apareceram as três opções. Esc fechou a lista. | Examinar também o HWND da janela auxiliar e localizar cada opção exatamente uma vez, inclusive quando o popup for uma raiz separada. |
| Abas | A galeria expôs 11 itens nomeados e selecionáveis. O exemplo interno expôs “Perfil”, “Permissões” e “Histórico”. Ctrl+Tab mudou a página durante o percurso. | Conferir a seleção real, os retângulos, o foco e as abas ocultas com a API. O resultado em execução não homologa o designer. |
| Grade e árvores | A grade exibiu comandos de rolagem e páginas numeradas como painéis. Não foram identificadas células ou linhas. Nas árvores apareceram “Recolher tudo” e “Expandir tudo” como painéis, sem nós identificáveis. | Localizar linha, célula, ação e nó por identidade e demonstrar que uma simples consulta não desloca o registro. |
| Indicadores, mensagens, gráficos e relatórios | Não se distinguiram progresso, séries ou conteúdo da prévia na árvore. Na tela de relatório havia página, zoom e texto desenhado. “Abrir confirmação” apareceu como painel. | Avaliar atualização de valores, anúncio de mensagens, modal real, pontos e leitura da prévia. A janela modal não foi exercitada nessa coleta. |

Os nomes permitem localizar alguns itens por texto hoje. O nome sozinho não informa com segurança qual operação está disponível, qual opção está selecionada ou onde começa cada área clicável.

### Como a automação passaria a operar

Estes seletores são uma proposta para o Demo. A coluna final traz o resultado que uma validação futura deve exigir.

| Alvo no DFM | Operação sem depender de coordenadas | Confirmação esperada |
|---|---|---|
| [btnKindPrimary](../../demo/Demo.Principal.dfm#L357) | Encontrar `Button` pelo ID, conferir o nome “Salvar” e executar `Invoke`. | A barra de estado informa a ação demonstrada uma vez. |
| [demoCheck](../../demo/Demo.Principal.dfm#L905) | Ler `ToggleState`, chamar `Toggle` apenas se o estado for diferente do desejado e reler. | O estado se torna `On` e corresponde ao visto na tela. Repetir o pedido para marcar mantém a caixa marcada. |
| [Delivery](../../demo/Demo.Principal.dfm#L893) | Usar `Expand`, encontrar o `ListItem` “Expressa” dentro desta lista e solicitar `Select`. | A opção escolhida fica acessível após o fechamento. Reabrir e fechar com Esc sem mover a seleção conserva o valor. A seção 7 distingue o caso das setas. |
| [demoDBGrid](../../demo/Demo.Principal.dfm#L1387) | Localizar a célula pela linha e pelo cabeçalho, conferir o contexto e solicitar a ação “ver”. | O pedido exibido pelo [tratador da galeria](../../demo/Demo.Principal.pas#L511) coincide com a linha pedida. |

## 3. Diagnóstico dos fontes

| Situação | Evidência no checkout | Implicação |
|---|---|---|
| Inventário confirmado | [RegisterComponents](../../Source/DesignTime/DAC.Components.Design.Register.pas#L46) instala 32 classes. [RegisterClass](../../Source/Controls/DAC.Components.Controls.Register.pas) inclui auxiliares para streaming. | O número de classes registradas para DFM e o de componentes da paleta têm significados distintos. |
| Metadados parciais | [TDACAccessibleRole](../../Source/Core/DAC.Components.Types.pas#L38) e [TDACSkiaVisualElement](../../Source/Skia/DAC.Components.Skia.VisualElement.pas#L66) contêm papel e nome. O padrão é `marNone`. | A busca em `Source/` localizou as declarações e a inicialização, sem caminho que publique os dados ao Windows. Faltam identidade, operações, hierarquia, estado e notificações. |
| Integração própria ausente nos fontes consultados | Busca por `WM_GETOBJECT`, `UiaReturnRawElementProvider`, `IRawElementProvider`, `UIAutomation`, `IAccessible` e `NotifyWinEvent` em `Source/`. O [teste da barra de título](../../demo/Demo.ValidacaoJanela.pas#L121) usa `IAccessible` e `OBJID_TITLEBAR`. | O teste atual cobre MSAA na área não cliente. O Windows ainda pode fornecer proxies para classes padrão. Ver [interoperabilidade entre UIA e MSAA](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-msaa). |
| Hospedagem heterogênea | Há controles `TCustomControl`, `TPageControl`, `TCustomDBGrid`, `TScrollBox`, `TComponent` e filhos nativos. [Textos e sobreposições](../../Source/Controls/DAC.Components.Controls.SystemText.pas#L52) derivam de `TGraphicControl`. | Uma alteração em uma única classe base Skia não alcançaria toda a paleta. Um filho gráfico sem HWND depende de um ancestral para publicar informação própria. |
| Separação visual existente | [Premissas de entrada e acessibilidade](../../.agents/PREMISSAS_MOTOR_RENDERIZACAO_SKIA.md#L512) e [registros atuais de hooks](../../Source/Hooks/DAC.Components.Hooks.Register.pas#L33). | Preservar os dois registros de compatibilidade das barras. Nenhum StyleHook adicional, estilo global, captura de pixels ou mudança de fonte é necessário para o provedor. |

**Três estratégias de integração.** Aproveitar o suporte [nativo do Windows](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-controlsupport) quando comprovado. Implementar um provedor simples quando uma janela representa uma ação ou estado. Usar fragmentos nos controles que desenham vários alvos, como nós, células e ações internas. As três estratégias compartilham a mesma política de nomes, estado, geometria e eventos.

### Quando usar um tipo padrão, uma composição ou Custom

| Situação observada | Decisão | Critério que impede aprovação |
|---|---|---|
| A função cabe integralmente em um tipo padrão | Escolher o tipo mais específico. Usar o provedor nativo quando passar pela mesma verificação. | O tipo aparece no inspetor, mas o padrão exigido ou o evento não funciona. |
| Há mais de um alvo real | Modelar o conjunto e os filhos com papéis distintos, respeitando as três visões da árvore. | Uma operação aparece duas vezes ou um filho nativo deixa de ser localizável. |
| Há somente agrupamento ou hospedagem | `Group` para um conjunto relacionado e identificável. `Pane` para uma região navegável que hospeda conteúdo. | Um painel genérico substitui o papel de uma ação, célula ou editor. |
| A parte é decorativa ou um serviço | Preservar a estrutura técnica necessária em Raw e omitir alvos redundantes de Control e Content. Não criar provedor para serviço sem interface. | O leitor anuncia a mesma legenda no controle, no painter e na sobreposição. |
| A função é singular e nenhum tipo padrão cumpre o contrato | Justificar `UIA_CustomControlTypeId` (50025), com nome, `LocalizedControlType`, padrões, relações e testes explícitos. | Usar `Custom` só porque o componente é proprietário ou para esconder um padrão obrigatório que ainda falta. |

Nenhum dos 32 componentes exige, de saída, um tipo proprietário exclusivo. Para a composição de data e hora e para gráficos, reavaliar a raiz se a implementação demonstrar que as partes padrão não descrevem toda a tarefa. A [regra da Microsoft para tipos personalizados](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-controltypesoverview) continua aplicável. Ausência de dados para decidir deve ser registrada como pendência.

**Exceções e fontes.** O catálogo resumido e as fichas individuais da Microsoft nem sempre têm a mesma granularidade. Para `Edit`, a ficha detalhada pede `Text`. Para `DataItem` e `ListItem`, as condições de seleção dependem da tarefa na ficha individual. Na DAC, exigir `SelectionItem` em todo item realmente selecionável e testar também o perfil da grade que o contém. Se um item não tem função de seleção, verificar se `Text` ou outro papel específico descreve melhor aquela parte. Registrar diferenças encontradas no proxy nativo sem inventar uma ação.

## 4. Matriz dos 32 componentes

Cada linha liga a classe à declaração Pascal e o tipo à ficha da Microsoft. O número junto ao tipo é o `ControlTypeId` oficial. A seção 5 relaciona cada padrão ao seu ID e à interface COM correspondente. A etapa indica a sequência de validação proposta na seção 8.

**Como decidir.** Primeiro identificar o alvo que a pessoa usa. Depois confirmar a função, quais ações existem, o estado que persiste, quem recebe foco e quais filhos já respondem pelo Windows. Um componente composto pode ter vários tipos. Um componente de serviço pode não produzir elemento algum.

**Como ler a revisão.** “Corrigido” muda uma decisão ou limite de cobertura. “Condicionado” exige identificar modo, vínculo, agrupamento ou proxy. “Detalhado” acrescenta contratos de partes, eventos ou restrições. “Mantido” preserva a decisão principal da versão anterior.

### Comandos, seleção e valores

| Componente | Revisão | Tipo oficial e padrões | Restrições e aceite no Demo | Etapa |
|---|---|---|---|---:|
| [TDACButton](../../Source/Controls/DAC.Components.Controls.Button.pas#L58) | Mantido | O `Kind` define o estilo. Em todos os sete estilos de comando, inclusive botão só com ícone, usar [Button 50000](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportbuttoncontroltype) com `Invoke`. | Verificar nome, disponibilidade e um efeito. `Loading` impede executar. `SplitMain` e `SplitMenu` no Demo são dois comandos independentes. | 1 |
| [TDACCheckBox](../../Source/Controls/DAC.Components.Controls.CheckBox.pas#L120) | Mantido | Com `mskCheckBox`, [CheckBox 50002](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportcheckboxcontroltype) com `Toggle`. Mapear `Checked` para `Off` e `On`. | “Enviar por e-mail” deve informar mudança por clique, Espaço, UIA e código. Sem `Invoke` adicional ou terceiro estado inventado. | 1 |
| [TDACToggleSwitch](../../Source/Controls/DAC.Components.Controls.ToggleSwitch.pas#L10) | Corrigido | Com `mskToggleSwitch`, [Button 50000](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportbuttoncontroltype) com `Toggle`. Usar `IToggleProvider` e `ToggleState`. A primeira versão usava `CheckBox`. | “Avisar na entrega” começa ligado. Ler estado, alternar e verificar uma mudança. Recusar modificações bloqueadas. Não expor `Invoke` ou `SelectionItem`. | 1 |
| [TDACRadioButton](../../Source/Controls/DAC.Components.Controls.RadioButton.pas#L10) | Condicionado | Com `mskRadioButton`, [RadioButton 50013](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportradiobuttoncontroltype) com `SelectionItem`. Resolver `SelectionContainer` no grupo efetivo. | O código atual marca o próprio rádio. Não há exclusão mútua automática. Confirmar os limites do grupo antes do aceite. Proibir `Toggle` e a desmarcação arbitrária de irmãos. | 2 |
| [TDACSlider](../../Source/Controls/DAC.Components.Controls.Slider.pas#L21) | Detalhado | [Slider 50015](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportslidercontroltype) com `RangeValue`. Expor mínimo, máximo, valor, passo pequeno 1 e bloqueio efetivo. [Thumb 50027](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportthumbcontroltype) com `Transform` apenas se o alvo arrastável for publicado como parte própria. | Verificar extremos, setas, arraste e tentativa de escrita bloqueada. `Value` e `Position` da DAC são o mesmo número. O foco fica no slider. | 2 |
| [TDACProgress](../../Source/Controls/DAC.Components.Controls.Progress.pas#L33) | Detalhado | Linear e circular numéricos usam [ProgressBar 50012](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportprogressbarcontroltype) com `RangeValue` somente leitura. A faixa é de 0 a `Maximum`. | `ShowValue` apenas mostra o número. Reservar `Value` textual para informação de progresso adicional. Não criar um `Text` filho para repetir a porcentagem. Recusar escrita. | 2 |

### Editores, listas, datas e abas

| Componente | Revisão | Tipo oficial e padrões | Restrições e aceite no Demo | Etapa |
|---|---|---|---|---:|
| [TDACEdit](../../Source/Controls/DAC.Components.Controls.Edit.pas#L62) | Detalhado | Um [Edit 50004](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supporteditcontroltype) no `TMaskEdit` efetivo. Verificar `Text` e `Value` no campo de uma linha. Preservar o tratamento protegido quando `mekPassword`. | O nome vem do rótulo. Conferir obrigatório, máscara, erro, busca, somente leitura e ausência de vazamento no filho e no pai. Evitar um segundo editor. | 1 |
| [TDACMemo](../../Source/Controls/DAC.Components.Controls.Memo.pas#L38) | Condicionado | O `TMemo` é multilinha. Medir [Document 50030](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportdocumentcontroltype) ou [Edit 50004](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supporteditcontroltype) no proxy do HWND real. Exigir `Text` e testar `Value` para alteração de texto quando editável. | Preservar o tipo nativo válido e documentar padrões ausentes. Navegar linhas e seleção. Não prometer `SetValue` a partir da legenda “editor”. | 2 |
| [TDACNumericEdit](../../Source/Controls/DAC.Components.Controls.NumericEdit.pas#L40) | Condicionado | [Edit 50004](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supporteditcontroltype) com `Text` e `Value` textual. Formatação decimal, quantidade de casas ou modo BCD não definem sozinhos uma faixa com limites. | A classe não publica mínimo e máximo nem comandos de incremento. Sem `Spinner` ou `RangeValue` arbitrários. Comparar texto pt-BR, sinal, vazio e BCD exato sem conversão para `Double`. | 2 |
| [TDACButtonEdit](../../Source/Controls/DAC.Components.Controls.ButtonEdit.pas#L21) | Detalhado | Conjunto de [Edit 50004](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supporteditcontroltype) com `Text` e `Value` e [Button 50000](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportbuttoncontroltype) com `Invoke`. São alvos irmãos no agrupamento lógico do campo. | Nomear a ação mesmo com legenda vazia. F3 e o botão executam a busca uma vez. Uma parada de Tab. O acionamento não expande lista por definição. | 2 |
| [TDACDateTimePicker](../../Source/Controls/DAC.Components.Controls.DateTimePicker.pas#L39) | Corrigido | Manter [Edit 50004](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supporteditcontroltype) e [Button 50000](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportbuttoncontroltype) de abertura com `Invoke`. Data abre [Calendar 50001](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportcalendarcontroltype) com `Grid`, `Table` e `Selection`. Hora abre [Group 50026](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportgroupcontroltype) com [Text 50020](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supporttextcontroltype) e botões de ajuste. | Validar dias, mês, ano, passo real dos minutos, limpar, confirmar e cancelar. Distinguir escolha provisória e valor confirmado. O tipo do calendário pertence ao popup de data. | 3 |
| [TDACQuickPeriodPicker](../../Source/Controls/DAC.Components.Controls.QuickPeriodPicker.pas#L21) | Detalhado | [Button 50000](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportbuttoncontroltype) com `ExpandCollapse` para acesso ao painel. Cada mês, ano e comando de navegação continua [Button 50000](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportbuttoncontroltype) com `Invoke`. | `Expand` e `Collapse` são idempotentes. Evitar `Invoke` idêntico na âncora. A escolha altera dois campos. As doze posições não representam dias de um calendário. | 3 |
| [TDACComboBox](../../Source/Controls/DAC.Components.Controls.ComboBox.pas#L34) | Detalhado | [ComboBox 50003](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportcomboboxcontroltype) com `ExpandCollapse` no modo suspenso. [List 50008](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportlistcontroltype) com `Selection`, [ListItem 50007](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportlistitemcontroltype) com `SelectionItem` e seta [Button 50000](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportbuttoncontroltype). Incluir [Edit 50004](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supporteditcontroltype) e `Value` quando houver entrada livre. | Distinguir `csDropDownList` de `csDropDown`. Confirmar seleção pelo combo ou pela lista. `Scroll` cabe à lista. Verificar outros estilos antes de declarar equivalência. | 3 |
| [TDACTabs](../../Source/Controls/DAC.Components.Controls.Tabs.pas#L88) | Detalhado | [Tab 50018](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supporttabcontroltype) com `Selection` e [TabItem 50019](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supporttabitemcontroltype) com `SelectionItem`. O conteúdo da página ativa pode ser hospedado por [Pane 50033](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportpanecontroltype). Preservar o proxy válido. | Conferir seleção única nas 11 abas principais e nas 3 internas. Verificar ocultação, foco e retângulos. `TabItem` nunca recebe `Invoke`. | 1 |

### Estrutura, indicadores e mensagens

| Componente | Revisão | Tipo oficial e padrões | Restrições e aceite no Demo | Etapa |
|---|---|---|---|---:|
| [TDACBackdrop](../../Source/Controls/DAC.Components.Controls.Backdrop.pas#L16) | Detalhado | O serviço `TComponent` não é um alvo. O formulário modal real usa [Window 50032](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportwindowcontroltype) com `Window` e `Transform` pelo host nativo. | Verificar `IsModal`, bloqueio do fundo e retorno do foco. Nenhuma ação para a camada de escurecimento. Não publicar uma nova janela por causa do fundo. | 2 |
| [TDACContainer](../../Source/Controls/DAC.Components.Controls.Container.pas#L33) | Condicionado | [Group 50026](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportgroupcontroltype) quando há agrupamento compreensível com título próprio ou rótulo associado. Estrutura puramente visual pode ficar fora de Control e Content. | Na galeria, associar o título gráfico “Preferências do pedido” ao grupo. Manter os descendentes navegáveis e evitar repetir o título. | 2 |
| [TDACGridContainer](../../Source/Controls/DAC.Components.Controls.GridContainer.pas#L35) | Condicionado | Contêiner de layout. Se houver grupo semântico, usar [Group 50026](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportgroupcontroltype). Em um arranjo puramente geométrico, manter somente os filhos úteis nas visões filtradas. | Redimensionar e verificar ordem de leitura. A grade de layout não fornece `Grid`, `DataGrid`, `Table` ou células de dados. | 2 |
| [TDACScrollContainer](../../Source/Controls/DAC.Components.Controls.ScrollContainer.pas#L36) | Detalhado | [Pane 50033](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportpanecontroltype) com `Scroll` nos eixos disponíveis. Preservar [ScrollBar 50014](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportscrollbarcontroltype) e [Thumb 50027](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportthumbcontroltype) nativos quando corretos. | Verificar deslocamento e limites. A barra não implementa `Scroll`. Se o contêiner não der suporte à rolagem, verificar `RangeValue` na barra. | 2 |
| [TDACSummaryCard](../../Source/Controls/DAC.Components.Controls.SummaryCard.pas#L42) | Condicionado | Informativo usa [Group 50026](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportgroupcontroltype) com [Text 50020](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supporttextcontroltype) para valor e contexto. Se o cartão inteiro for um comando inequívoco, [Button 50000](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportbuttoncontroltype) com `Invoke`. | Conferir título, unidade e rodapé. Exigir ação definida e equivalente de teclado antes de tratá-lo como botão. A existência de `OnClick` publicado não decide o tipo. | 2 |
| [TDACBadge](../../Source/Controls/DAC.Components.Controls.Badges.pas#L43) | Detalhado | [Text 50020](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supporttextcontroltype) para indicação estática. Com remoção, [Group 50026](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportgroupcontroltype) com conteúdo e [Button 50000](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportbuttoncontroltype) nomeado de fechar. Se o corpo executar comando próprio, expô-lo separadamente. | Testar `ShowClose`, `OnCloseClick`, `CloseRect` e restauração. Fechar não deve ativar o corpo. Não emitir dois comandos quando houver um único alvo. | 2 |
| [TDACLoading](../../Source/Controls/DAC.Components.Controls.Loading.pas#L26) | Corrigido | Se representar operação real, [ProgressBar 50012](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportprogressbarcontroltype) indeterminado, sem `RangeValue` fictício. Se apenas decorar outro estado, comunicar no dono, sem alvo próprio. | `Active` controla o temporizador. Não inferir trabalho de negócio de uma animação. Não usar `Spinner`, que representa ajuste de valores. Sem evento por quadro. | 2 |
| [TDACStatusBar](../../Source/Controls/DAC.Components.Controls.StatusBar.pas#L20) | Detalhado | [StatusBar 50017](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportstatusbarcontroltype) com partes [Text 50020](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supporttextcontroltype) identificáveis para `LeftText` e `RightText`. `Grid` opcional apenas com endereçamento completo das partes. | Conferir alteração da mensagem após “Salvar”. Comunicar a parte alterada uma vez. Texto estático não suporta `Value`. | 2 |
| [TDACToast](../../Source/Controls/DAC.Components.Controls.Feedback.pas#L23) | Condicionado | [Text 50020](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supporttextcontroltype) para mensagem simples ou [Group 50026](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportgroupcontroltype) com título e corpo. Anunciar por região dinâmica ou notificação compatível com o Windows. | Alterar a mensagem sem roubar foco. A classe embutida não é `Window` ou `ToolTip`. Cor e severidade não substituem texto. | 2 |
| [TDACModalDialog](../../Source/Controls/DAC.Components.Controls.Feedback.pas#L69) | Mantido | [Group 50026](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportgroupcontroltype) com título e texto enquanto embutido. A classe herda de `TDACToast` e responde a Esc. O formulário de confirmação real é uma instância separada. | Distinguir o controle embutido da janela aberta por `Backdrop`. Não anunciar `Window` ou modalidade onde o código apenas alterna visibilidade. | 2 |
| [TDACTooltip](../../Source/Controls/DAC.Components.Controls.Feedback.pas#L76) | Detalhado | [ToolTip 50022](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supporttooltipcontroltype) associado ao alvo enquanto visível e `HelpText` no dono. Em Content, incluir a dica apenas se puder receber foco. | Verificar abertura, fechamento, associação, teclado e ausência de eco. `Window` só seria exigido para uma dica com mecanismo clicável de fechamento. | 2 |

### Paginação, árvores e grade

| Componente | Revisão | Tipo oficial e padrões | Restrições e aceite no Demo | Etapa |
|---|---|---|---|---:|
| [TDACPagination](../../Source/Controls/DAC.Components.Controls.Pagination.pas#L22) | Detalhado | [Group 50026](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportgroupcontroltype) com [Button 50000](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportbuttoncontroltype) e `Invoke` para navegação e números. Informar página atual em `ItemStatus`. [ComboBox 50003](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportcomboboxcontroltype) separado quando `ShowPageSize`. | O número de página é um comando. Testar primeiro, último, limites e troca de tamanho. Uma única recarga. A posição do botão é reciclada, o destino muda. | 3 |
| [TDACTreeView](../../Source/Controls/DAC.Components.Controls.TreeView.pas#L38) | Detalhado | [Tree 50023](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supporttreecontroltype) com `Selection` e `Scroll` conforme uso. [TreeItem 50024](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supporttreeitemcontroltype) com `ExpandCollapse` em todos os nós. `SelectionItem` na seleção persistente. [CheckBox 50002](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportcheckboxcontroltype) com `Toggle` para a marca visível e aplicável. | Com `ShowCheckBoxes`, testar marcação separada da seleção. Nas folhas informar `LeafNode`. Confirmar `ScrollItem`, busca e expiração de referências. | 4 |
| [TDACDBTreeView](../../Source/Controls/DAC.Components.Controls.DBTreeView.pas#L18) | Detalhado | [Tree 50023](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supporttreecontroltype) e [TreeItem 50024](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supporttreeitemcontroltype) com o mesmo contrato hierárquico. Marca [CheckBox 50002](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportcheckboxcontroltype) conforme permissão do nó. Distinguir estado local, `CheckField` e `CheckableField`. | Ler sem navegar. Só permitir mudança por solicitação explícita. Testar nó sem caixa, fonte em edição, recusa de escrita e troca de geração. | 4 |
| [TDACDBGrid](../../Source/Controls/DAC.Components.Controls.DBGrid.pas#L41) | Corrigido | [DataGrid 50028](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportdatagridcontroltype) com `Grid` e `Table` quando houver cabeçalhos. [Header 50034](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportheadercontroltype), [HeaderItem 50035](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportheaderitemcontroltype), linha [DataItem 50029](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportdataitemcontroltype) e células com `GridItem` e `TableItem`. Seleção e rolagem conforme modo. | `UpdateNativeOptions` configura somente leitura. Não expor edição genérica. Distinguir navegação, seleção por campo booleano, ordenação e ação “ver” na linha correta. | 5 |

### Gráficos e prévia de relatório

| Componente | Revisão | Tipo oficial e padrões | Restrições e aceite no Demo | Etapa |
|---|---|---|---|---:|
| [TDACChart](../../Source/Controls/DAC.Components.Controls.Charts.pas#L32) | Corrigido | [Group 50026](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportgroupcontroltype) para o gráfico explorável. [Image 50006](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportimagecontroltype) apenas para representação estática com alternativa. Separar comandos, visibilidade da legenda, seleção de pontos e valores. | Testar `legend.selectedMode`, `series.selectedMode`, paginação e `OnPointClick`. Proibir `Invoke` e `SelectionItem` em `Image`. Não interpretar hover como ação. | 6 |
| [TDACStatusTimelineChart](../../Source/Controls/DAC.Components.Controls.StatusTimelineChart.pas#L64) | Detalhado | [Group 50026](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportgroupcontroltype) com [Text 50020](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supporttextcontroltype) para intervalo, estado atual e segmentos em ordem de tempo. Para desenho puramente ilustrativo, [Image 50006](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportimagecontroltype) com descrição suficiente. | Ler início, fim, estado e lacunas sem depender da cor. Ausência de seleção real impede prometer navegação de lista selecionável. | 6 |
| [TDACReportViewer](../../Source/Controls/DAC.Components.Controls.ReportViewer.pas#L20) | Corrigido | Prévia atual em [Pane 50033](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportpanecontroltype) com [Text 50020](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supporttextcontroltype) extraído de um modelo de página. [Document 50030](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportdocumentcontroltype) requer `Text` e intervalos válidos. Os comandos do Demo são [Button 50000](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportbuttoncontroltype) externos. | Índice e percentual aparecem no desenho. Verificar conteúdo e escala reais antes de prometer navegação documental ou zoom. Não anunciar edição nem uma segunda barra de ações. | 6 |

**Regra transversal para textos.** `TDACSystemText` e `TDACSystemTextOverlay` precisam de tratamentos distintos. Um título ou uma instrução independente merece leitura pelo ancestral que o hospeda. O texto que apenas reproduz a legenda do botão deve compor o nome do botão. Um rótulo como “Desconto aplicado” deve identificar o slider correspondente por associação explícita. Não deduzir esse vínculo pela proximidade entre retângulos. Nenhuma dessas classes auxiliares aumenta o total da paleta.

## 5. Arquitetura proposta

### O que um provedor precisa devolver

O Windows consulta uma **propriedade** para saber que tipo de elemento encontrou. Consulta um **padrão** para saber o que consegue fazer. A **interface COM** implementa as operações. Um **evento** permite ao cliente acompanhar mudanças. Os números abaixo foram conferidos no `UIAutomationClient.h` e os nomes de interface em `UIAutomationCore.h` do SDK 10.0.26100.0. O código futuro deve usar constantes simbólicas. O número ajuda a auditar o que um cliente recebeu.

| Pergunta feita pelo cliente | Resposta esperada para “Salvar” | Resposta esperada para “Avisar na entrega” |
|---|---|---|
| Qual é o tipo em `UIA_ControlTypePropertyId` (30003)? | `UIA_ButtonControlTypeId` (50000) | `UIA_ButtonControlTypeId` (50000) |
| Quais são o nome e o ID local propostos? | `Salvar` e `btnKindPrimary` | `Avisar na entrega` e `demoToggle` |
| Qual interface resulta de `GetPatternProvider`? | `IInvokeProvider` para `UIA_InvokePatternId` (10000) | `IToggleProvider` para `UIA_TogglePatternId` (10015) |
| Qual capacidade deve estar ausente? | `Toggle` | `Invoke` |
| Qual resultado confirma a operação? | `UIA_Invoke_InvokedEventId` (20009) e o efeito da ação na galeria | `ToggleState` coerente com `Checked` e mudança de `UIA_ToggleToggleStatePropertyId` (30086) |

Pelo contrato proposto, um terceiro elemento, `demoCheck`, deve devolver `UIA_CheckBoxControlTypeId` (50002) e a mesma interface `IToggleProvider` do interruptor. A comparação impede que o teste aprove uma caixa identificada como botão só porque a alternância funciona.

No provedor, [GetPropertyValue](https://learn.microsoft.com/en-us/windows/win32/api/uiautomationcore/nf-uiautomationcore-irawelementprovidersimple-getpropertyvalue) preenche um `VARIANT` e [GetPatternProvider](https://learn.microsoft.com/en-us/windows/win32/api/uiautomationcore/nf-uiautomationcore-irawelementprovidersimple-getpatternprovider) devolve o objeto COM do padrão suportado. Do lado do cliente, verificar `CurrentControlType`, `GetCurrentPattern` e as propriedades de disponibilidade. `IsInvokePatternAvailable` (30031) e `IsTogglePatternAvailable` (30041) são verificações de capacidade. Um comando temporariamente indisponível continua tendo identidade e tipo.

### Identificadores dos padrões e interfaces do provedor

A tabela inclui os padrões usados ou avaliados neste estudo. A lista de [identificadores de tipos](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-controltype-ids) e a de [identificadores de padrões](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-controlpattern-ids) são independentes. Em particular, `UIA_GridControlTypeId`, `UIA_TabPageControlTypeId` e `UIA_ToggleSwitchControlTypeId` não existem no SDK conferido. Usar respectivamente o tipo do objeto que implementa `Grid`, um `TabItem` para o seletor de página e a combinação escolhida para o interruptor.

| Constante do padrão | ID | Interface COM | Responsabilidade |
|---|---:|---|---|
| `UIA_InvokePatternId` | 10000 | `IInvokeProvider` | Executar uma ação única como salvar. Confirmar `Invoke_Invoked` quando a operação for ativada. |
| `UIA_SelectionPatternId` | 10001 | `ISelectionProvider` | Obter a seleção do contêiner, multiplicidade e obrigatoriedade. |
| `UIA_ValuePatternId` | 10002 | `IValueProvider` | Ler ou alterar texto permitido e informar `IsReadOnly`. |
| `UIA_RangeValuePatternId` | 10003 | `IRangeValueProvider` | Ler mínimo, máximo, valor e incrementos. Escrita quando disponível. |
| `UIA_ScrollPatternId` | 10004 | `IScrollProvider` | Consultar e alterar rolagem do contêiner nos eixos disponíveis. |
| `UIA_ExpandCollapsePatternId` | 10005 | `IExpandCollapseProvider` | Abrir, recolher e consultar estado, inclusive folha em árvore. |
| `UIA_GridPatternId` | 10006 | `IGridProvider` | Consultar linhas, colunas e célula por coordenadas lógicas. |
| `UIA_GridItemPatternId` | 10007 | `IGridItemProvider` | Informar contêiner, linha, coluna e extensão do item. |
| `UIA_WindowPatternId` | 10009 | `IWindowProvider` | Operações e estado da janela, incluindo modalidade. |
| `UIA_SelectionItemPatternId` | 10010 | `ISelectionItemProvider` | Selecionar e consultar estado e contêiner. Respeitar seleção única ou múltipla. |
| `UIA_TablePatternId` | 10012 | `ITableProvider` | Relacionar cabeçalhos à grade e informar a orientação. |
| `UIA_TableItemPatternId` | 10013 | `ITableItemProvider` | Relacionar item aos respectivos cabeçalhos de linha e coluna. |
| `UIA_TextPatternId` | 10014 | `ITextProvider` | Documento, intervalos, seleção e posições. `ITextRangeProvider` representa cada intervalo. |
| `UIA_TogglePatternId` | 10015 | `IToggleProvider` | Alternar e obter `ToggleState`. Sem promessa de atribuição direta a um valor. |
| `UIA_TransformPatternId` | 10016 | `ITransformProvider` | Informar capacidades reais de mover, redimensionar e girar. |
| `UIA_ScrollItemPatternId` | 10017 | `IScrollItemProvider` | Trazer para a área visível um filho de contêiner rolável. |
| `UIA_ItemContainerPatternId` | 10019 | `IItemContainerProvider` | Buscar item por propriedade em coleção com acesso adequado. |
| `UIA_VirtualizedItemPatternId` | 10020 | `IVirtualizedItemProvider` | Materializar item previamente identificado sem confundir realização com rolagem. |

### Propriedades e eventos que o Demo deve conferir

As [propriedades comuns](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-automation-element-propids) são diferentes das [propriedades dos padrões](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-control-pattern-propids). Um cliente lê `IsEnabled` no elemento. Lê `IsReadOnly` no contrato de `Value` ou `RangeValue`. O modo somente leitura preserva o tipo do elemento.

| Propriedade comum | ID | Como verificar |
|---|---:|---|
| `UIA_ControlTypePropertyId` | 30003 | `VT_I4`. Valor numérico de tipo, como `50000`. |
| `UIA_NamePropertyId` | 30005 | `VT_BSTR`. Nome humano estável para a função. Nunca copiar o conteúdo de um editor para esse campo. |
| `UIA_AutomationIdPropertyId` | 30011 | `VT_BSTR`. Identidade local usada por automações. Não depende da tradução. |
| `UIA_ClassNamePropertyId` | 30012 | `VT_BSTR`. Classe exposta pelo provedor. Pode diferir no proxy do filho nativo. |
| `UIA_IsEnabledPropertyId` | 30010 | `VT_BOOL`. Disponibilidade efetiva, incluindo bloqueio pelo pai. |
| `UIA_IsKeyboardFocusablePropertyId` | 30009 | `VT_BOOL`. Capacidade real de receber foco. |
| `UIA_HasKeyboardFocusPropertyId` | 30008 | `VT_BOOL`. Foco atual do alvo. |
| `UIA_IsControlElementPropertyId` | 30016 | Participação na visão Control. |
| `UIA_IsContentElementPropertyId` | 30017 | Participação na visão Content. |
| `UIA_IsPasswordPropertyId` | 30019 | Proteção do conteúdo. Bloquear retorno do valor ao cliente no editor protegido. |
| `UIA_IsOffscreenPropertyId` | 30022 | Indisponibilidade visual por rolagem ou recolhimento. Distinguir remoção. |
| `UIA_ItemStatusPropertyId` | 30026 | Informação de estado significativa em linguagem de usuário. |

| Propriedade específica | ID | Verificação principal |
|---|---:|---|
| `UIA_ToggleToggleStatePropertyId` | 30086 | Caixa e interruptor. `Off` ou `On` para os seletores booleanos da DAC. |
| `UIA_SelectionItemIsSelectedPropertyId` | 30079 | Rádio, aba ou item selecionável. |
| `UIA_SelectionItemSelectionContainerPropertyId` | 30080 | Referência correta ao dono da seleção. |
| `UIA_ExpandCollapseExpandCollapseStatePropertyId` | 30070 | Árvore, lista suspensa e seletor de período. |
| `UIA_ValueValuePropertyId` | 30045 | Texto autorizado. Em senha, retornar erro ao tentar ler. |
| `UIA_ValueIsReadOnlyPropertyId` | 30046 | Edição de texto realmente permitida. |
| `UIA_RangeValueValuePropertyId` | 30047 | Valor confirmado do slider ou do progresso. |
| `UIA_RangeValueIsReadOnlyPropertyId` | 30048 | Progresso sempre protegido. Slider conforme estado. |
| `UIA_WindowIsModalPropertyId` | 30077 | Janela de confirmação real, quando modal. |

Um [evento UIA](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-event-ids) pode carregar o ID da propriedade alterada. Por exemplo, ao alternar o switch, o cliente observa o evento de propriedade 20004 relativo à propriedade 30086. `30086` é um ID de propriedade. O provedor usa a função própria de notificação de mudança de propriedade, com valores anterior e atual.

| Evento | ID | Verificação principal |
|---|---:|---|
| `UIA_Invoke_InvokedEventId` | 20009 | Comando ativado, sem repetição pelo pai. |
| `UIA_AutomationPropertyChangedEventId` | 20004 | Receber uma alteração de propriedade com o ID da propriedade específica. |
| `UIA_AutomationFocusChangedEventId` | 20005 | Acompanhar o foco, incluindo o retorno do popup. |
| `UIA_SelectionItem_ElementSelectedEventId` | 20012 | Selecionar um item em seleção única ou substituir a seleção. |
| `UIA_SelectionItem_ElementAddedToSelectionEventId` | 20010 | Acrescentar à seleção quando o modo permitir. |
| `UIA_SelectionItem_ElementRemovedFromSelectionEventId` | 20011 | Remover da seleção quando o modo permitir. |
| `UIA_StructureChangedEventId` | 20002 | Inserir, remover ou reorganizar um ramo identificável. |
| `UIA_Text_TextChangedEventId` | 20015 | Conteúdo do provedor de texto alterado sem expor conteúdo protegido. |
| `UIA_Text_TextSelectionChangedEventId` | 20014 | Mudança da seleção textual. |
| `UIA_ToolTipOpenedEventId` | 20000 | Abertura da dica associada ao alvo. |
| `UIA_ToolTipClosedEventId` | 20001 | Fechamento da dica. |
| `UIA_LiveRegionChangedEventId` | 20024 | Atualização relevante em região dinâmica. |
| `UIA_NotificationEventId` | 20035 | Aviso explícito quando a função existir no sistema. |

As tabelas são um recorte para a DAC. Conferir também os requisitos completos das fichas dos tipos, principalmente posição, visibilidade, propriedades de faixa, obrigatoriedade de seleção e estrutura nas três visões. A consulta ao SDK confirma os identificadores disponíveis nos cabeçalhos. A disponibilidade da função no Windows em execução continua sendo uma verificação separada.

### Integração por composição

A aplicação consumidora continua usando os mesmos componentes. Um adaptador por família traduz o modelo da DAC para um provedor COM. Um **fragmento** é o conjunto de elementos lógicos que o provedor mantém quando o Windows enxerga uma janela e a interface mostra vários alvos. Por exemplo, uma única árvore pode ter centenas de nós selecionáveis.

| Camada sugerida | Entrada e responsabilidade | Saída e verificação |
|---|---|---|
| `Source/Core/DAC.Components.Accessibility.Model.pas` | Descrição pequena de identidade, papel, estado, relações e operações. Sem dependências de VCL, Skia ou COM. | Dados imutáveis por revisão. Verificar nomes, transições e omissão de dados protegidos. |
| `Source/Controls/` nas unidades dos controles e adaptadores comuns | Capturar valores efetivos, vínculo, geometria e regras de execução. Reaproveitar operações privadas com acesso controlado na própria unidade. | Estado e comandos da família. Comparar com a entrada existente. Evitar dependências circulares entre provedor e classes concretas. |
| `Source/Windowing/DAC.Components.UIA.Interop.pas` | Declarações Win32 mínimas, GUIDs, tipos, funções e resolução dos recursos do Windows. | Uma fronteira de ABI Delphi/COM verificável pelos cabeçalhos do SDK. |
| `Source/Windowing/DAC.Components.UIA.Provider.pas` | Identidade COM, interfaces de provedor e padrões, navegação, geometria em tela, tradução de erros. | Provedor simples ou de fragmento. Validar consultas, navegação inversa, foco e ações. Dividir por padrão à medida que a cobertura crescer. |
| `Source/Windowing/DAC.Components.UIA.Host.pas` | Associar a geração do HWND ao adaptador, atender mensagens, delegar comandos e invalidar referências. | Integração local durante a vida da janela. Verificar recriação, reentrância e destruição. |
| `Source/Windowing/DAC.Components.UIA.Events.pas` | Comparar estado anterior e atual e coordenar notificações. | Eventos sem duplicação por pintura. Verificar ordem, quantidade, valores e assinatura tardia. |
| `demo/Demo.ValidacaoUIA.pas` | Futuro cliente de diagnóstico no próprio Demo. | Evidências por visão, padrão, ação e evento, incluindo falhas e custo. Sem executável adicional. |

Os nomes de unidades são ilustrativos. Preservar os ordinais de `TDACAccessibleRole` e a assinatura de `TDACSkiaVisualElement`. Adaptar os papéis úteis e tratar a descrição de ações como contrato separado. Um papel isolado não distingue, por exemplo, um campo somente leitura de um campo bloqueado pela origem de dados.

### Ciclo de vida e mensagens

1. **Criação segura.** Antes de haver janela válida, o modelo pode existir sem provedor. Não acessar `Handle` para forçar sua criação. Respeitar `csDesigning`, `csLoading`, `csDestroying`, controles sem pai, troca de pai e recriação da hierarquia. O projeto precisa continuar abrindo no designer sem “Control '' has no parent window”.
2. **Atendimento local.** No caminho de mensagens do próprio controle, usar `WM_GETOBJECT` para o identificador `UiaRootObjectId` e um provedor habilitado. Comparar o identificador com a largura e sinal apropriados. Passar os parâmetros originais a `UiaReturnRawElementProvider`. Delegar os demais casos ao herdado, inclusive MSAA, sem interceptar o formulário inteiro. Ver o [exemplo de exposição do provedor](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-howto-expose-serverside-uiautomation-provider).
3. **Janela simples.** Implementar `IRawElementProviderSimple` com `ProviderOptions_ServerSideProvider`, propriedades, padrões e `HostRawElementProvider` obtido por `UiaHostProviderFromHwnd`. Reutilizar a mesma identidade COM durante a geração válida. Nos editores nativos, primeiro conservar o provedor que já atende ao Windows.
4. **Vários alvos.** A raiz implementa também `IRawElementProviderFragment` e `IRawElementProviderFragmentRoot`. Cada alvo lógico implementa o contrato simples e de fragmento. Garantir pai, filhos e irmãos coerentes, `GetFocus`, `SetFocus`, `ElementProviderFromPoint` e retângulos. Elemento virtual sem janela própria não recebe o provedor de host da raiz. Uma janela auxiliar com HWND próprio precisa de integração nos dois sentidos com o pai lógico. Seguir o [guia de provedores do lado do controle](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-serversideprovider).
5. **Destruição.** Revogar a geração antes de soltar o controle. Cancelar operações ainda não iniciadas e recusar chamadas antigas com `UIA_E_ELEMENTNOTAVAILABLE`. Na destruição do HWND que publicou provedor, usar [UiaReturnRawElementProvider(hwnd, 0, 0, nil)](https://learn.microsoft.com/en-us/windows/win32/api/uiautomationcoreapi/nf-uiautomationcoreapi-uiareturnrawelementprovider). Avaliar [UiaDisconnectProvider](https://learn.microsoft.com/en-us/windows/win32/api/uiautomationcoreapi/nf-uiautomationcoreapi-uiadisconnectprovider) para objetos que deixaram de existir, impedindo devolução reentrante do mesmo objeto. Não desconectar outros provedores do processo.
6. **Recriação.** Criar nova geração mesmo se o Windows reutilizar o número do HWND. Manter o identificador lógico estável quando se tratar da mesma função. Nunca redirecionar uma referência antiga para um controle novo.

### Delphi 10.2, COM e concorrência

- Na instalação Studio 19.0 há `Winapi.Messages` e `Winapi.OleAcc`. Na busca local não foi confirmada uma unit Pascal completa com os provedores clássicos de UIA para desktop. Os tipos XAML/WinRT com `IInspectable` não têm o contrato COM Win32 esperado aqui. Os cabeçalhos `UIAutomationCore.h`, `UIAutomationCoreApi.h` e `UIAutomationClient.h` estão disponíveis no Windows SDK 10.0.26100.0.
- Isolar o subconjunto necessário e conferir ordem da vtable, GUID, `IUnknown`, `HRESULT`, `stdcall`, `BOOL`, inteiros de 32 bits, `WPARAM`, `LPARAM`, `BSTR`, `VARIANT`, `SAFEARRAY` e `UiaRect`. Inicializar saídas, documentar posse e liberar cada recurso pelo mecanismo compatível. Nunca deixar exceções Delphi atravessarem COM. Em [GetPatternProvider](https://learn.microsoft.com/en-us/windows/win32/api/uiautomationcore/nf-uiautomationcore-irawelementprovidersimple-getpatternprovider), capacidade ausente deve resultar em ponteiro nulo.
- Em `System.Classes.pas` do Tokyo, linhas 16635–16661, `TComponent._AddRef` e `_Release` retornam −1 na ausência de `FVCLComObject`. Dar ao provedor uma vida COM própria, por exemplo com `TInterfacedObject`, um contexto revogável e geração. Evitar referência forte circular com o dono. A última liberação pode ocorrer fora da thread VCL e deve ser segura mesmo após a destruição do formulário.
- Validar o apartamento COM da thread que hospeda os controles. Avaliar [ProviderOptions_UseComThreading](https://learn.microsoft.com/en-us/windows/win32/api/uiautomationcore/ne-uiautomationcore-provideroptions) com STA confirmado. Preservar o modelo COM já escolhido pela aplicação. Toda interação com VCL, objetos de dados e foco ocorre na thread da interface. Fora dela, permitir leitura de uma cópia coerente e revogável, ou encaminhar a operação com política explícita de término. Nenhuma espera circular, bloqueio mantido durante callback ou chamada indiscriminada a `Application.ProcessMessages`.
- [Invoke deve retornar imediatamente](https://learn.microsoft.com/en-us/windows/win32/api/uiautomationcore/nf-uiautomationcore-iinvokeprovider-invoke), inclusive se abrir um modal. Enfileirar uma ação identificada por geração, revalidar disponibilidade na execução e garantir descarte seguro. Para alterações de valor e seleção, respeitar o contrato de retorno de cada padrão. Não informar sucesso de uma alteração síncrona que ainda pode ser rejeitada. Erros de disponibilidade, de argumento e de edição protegida precisam de resultados distinguíveis.
- Carregar apenas a API do sistema, com resolução segura e detecção das funções opcionais. A versão mínima de Windows suportada pela DAC ainda precisa ser definida. Se faltar a integração, preservar o fluxo nativo. Não impor registro COM global, serviço, novo pacote visual ou instalação de cliente nas aplicações.

## 6. Contrato semântico para as aplicações

### Identidade, nome e privacidade

O identificador que um teste usa deve sobreviver a uma troca de tema, tradução, recriação da janela e mudança de posição. A [referência de propriedades UIA](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-automation-element-propids) diferencia nome, identificador, proteção, foco e coordenadas.

| Informação | Regra proposta | Exemplo da galeria |
|---|---|---|
| `AutomationId` | Identificador explícito opcional fornecido pela aplicação em execução, depois `TComponent.Name` estável e único entre irmãos. Para uma parte interna, usar uma função estável no contexto do dono. | `btnKindPrimary`, `demoCheck`, `CustomerCode.Action`, `Delivery.List`. São metas, não IDs observados. |
| `Name` | Nome acessível explícito, depois `LabelText`, `Caption`, `Title` ou texto associado significativo. Em ação sem legenda, usar finalidade contextual ou dica inequívoca. | “Enviar por e-mail”, “Código”, “Buscar código”, “Abrir calendário de entrega”. O valor editado não substitui o nome do campo. |
| `LabeledBy`, `HelpText` | Apontar para o rótulo quando existir um elemento próprio. Usar a instrução ou a dica em ajuda. Evitar duas leituras do mesmo conteúdo. | “Buscar cliente” permanece como nome. “Nome ou documento” pode orientar a entrada mesmo depois de preenchida. |
| `IsRequiredForForm`, `IsDataValidForForm`, `ItemStatus` | Usar regras de validação efetivas, com mensagem curta e segura. Cor, ícone e destaque não bastam para classificar erro. | Campo obrigatório e “Informe um e-mail válido” no [DFM da galeria](../../demo/Demo.Principal.dfm#L698). |
| Disponibilidade, foco e edição | Distinguir `IsEnabled`, `IsKeyboardFocusable`, `HasKeyboardFocus` e `IsReadOnly` do padrão aplicável. Respeitar bloqueio do pai, modal, carregamento e vínculo. | Um campo somente leitura pode receber foco e permitir seleção. O comando carregando não deve executar. |
| `RuntimeId` | A raiz hospedada pelo HWND deixa o Windows compor a identidade. Partes lógicas usam `UiaAppendRuntimeId` e identificador único no fragmento. | Uma linha continua sendo a mesma ao rolar. Um botão reciclado para outra página não pode atender à referência antiga com outro significado. Ver [GetRuntimeId](https://learn.microsoft.com/en-us/windows/win32/api/uiautomationcore/nf-uiautomationcore-irawelementproviderfragment-getruntimeid). |

Se o componente dinâmico estiver sem nome, usar identificação fornecida pelo dono ou registrar uma lacuna de configuração no diagnóstico. Índice visual, endereço do objeto, HWND, legenda traduzida e ordem de criação são inadequados para seletores persistentes. Propor um resolvedor opcional de metadados em execução antes de considerar novas propriedades publicadas. Adotar seletores por janela, ancestral e ID local. O código do cliente não deve depender de uma busca global por “Salvar”.

**Senha é bloqueio de liberação.** Conferir `IsPassword`, leitura por `Value`, `Text`, intervalos, propriedades herdadas, filhos nativos, eventos e caminhos legados. O [campo protegido](../../Source/Controls/DAC.Components.Controls.Edit.pas#L617) configura a aparência do editor. Isso, sozinho, não comprova sigilo por API. Usar valor sintético e registrar somente se a proteção funcionou. Excluir conteúdo de senha de nomes, ajuda, identificação, cópias de estado e logs, inclusive em erros. Não disponibilizar campos ocultos, chaves de banco, objetos associados nem o JSON bruto da fonte.

### Geometria, foco e eventos

- Preservar os retângulos de layout e os mesmos critérios do hit test. Converter uma vez a origem do cliente para pixels físicos de tela, considerando DPI, deslocamento, scroll, recorte e monitor com coordenadas negativas. O retângulo pode conter pontos não clicáveis. Só fornecer `ClickablePoint` em uma região realmente acionável.
- Para o ponto sob o cursor, devolver o alvo lógico mais específico. Por exemplo, o botão de uma célula prevalece sobre a célula. Uma sobreposição usada para texto nunca deve capturar a identidade do controle.
- Diferenciar ocultação estrutural, item recolhido, item temporariamente fora da área visível e nó removido. Usar `IsOffscreen` nos casos aplicáveis. Excluir do conteúdo ativo os controles de páginas inativas. Preservar os seletores de abas disponíveis.
- O foco real do campo pertence ao editor nativo. Em uma árvore com um HWND, o nó ativo pode representar o foco lógico enquanto a árvore mantém o foco Win32. Seleção, indicação sob o mouse e foco são estados independentes. Não acrescentar paradas de Tab para facilitar o teste.
- Detectar mudanças no caminho de estado, inclusive alterações programáticas. Publicar depois de estabilizado o valor e fora de `Paint`, `OnDraw`, `WM_PAINT` e do relógio da animação. Se um callback destruir o componente, verificar a geração antes de continuar.

| Mudança efetiva | Notificação a verificar | Controle de duplicação |
|---|---|---|
| Comando aceito | `Invoke_Invoked` no botão, conforme a execução do comando | Não notificar recusas nem reproduzir o clique pelo cliente. |
| Marcação, expansão, faixa, nome ou disponibilidade | Evento de propriedade com valor anterior e atual, por exemplo `ToggleState` | Atribuir o mesmo valor ou redesenhar não produz evento. |
| Seleção ou foco | Evento de seleção pertinente e `AutomationFocusChanged` quando o foco realmente mudar | Verificar o que o proxy nativo já emite. Não copiar o evento do filho para o pai. |
| Inserção, remoção, filtro, troca de página e reorganização | `StructureChanged` no ramo afetado e atualização de disponibilidade | Em lote, consolidar alterações da mesma revisão. Evitar invalidar a aplicação toda. |
| Mensagem ou progresso | Mudança de propriedade, região dinâmica ou notificação conforme a finalidade | Não anunciar o mesmo conteúdo por três canais. Preservar conclusão, erro e cancelamento. |

As [regras gerais de eventos](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-eventsoverview) e [mudanças de propriedade](https://learn.microsoft.com/en-us/windows/win32/api/uiautomationcoreapi/nf-uiautomationcoreapi-uiaraiseautomationpropertychangedevent) orientam o emissor. Usar [UiaClientsAreListening](https://learn.microsoft.com/en-us/windows/win32/api/uiautomationcoreapi/nf-uiautomationcoreapi-uiaclientsarelistening) para poupar trabalho de notificações, sem bloquear a descoberta inicial. [UiaRaiseNotificationEvent](https://learn.microsoft.com/en-us/windows/win32/api/uiautomationcoreapi/nf-uiautomationcoreapi-uiaraisenotificationevent) requer Windows 10 versão 1709 ou posterior. Prever uma alternativa compatível quando essa função não estiver disponível.

## 7. Decisões que exigem cuidado por família

### Regras de identidade e de implementação por família

A interface do provedor deve ser escolhida pela função efetiva. A declaração `TDACSelector.Kind` é pública para os descendentes e [pode mudar no controle](../../Source/Controls/DAC.Components.Controls.CheckBox.pas#L550). Reavaliar tipo, padrões e eventos quando mudar o papel, inclusive em DFMs antigos. Se o cliente mantiver um padrão incompatível em cache, invalidar a parte afetada e exigir nova descoberta. O [Kind de TDACButton](../../Source/Controls/DAC.Components.Controls.Button.pas#L27), por sua vez, descreve aparência. Mudar de primário para secundário preserva a ação.

| Exemplo | Representação correta | O que não deve ser anunciado |
|---|---|---|
| [Novo pedido e Outras ações](../../demo/Demo.Principal.dfm#L622) | Dois `Button` com `Invoke`. Ambos usam [ActionClick](../../demo/Demo.Principal.pas#L423). | `SplitButton` só seria aplicável a um comando padrão com abertura real de opções, exigindo [Invoke e ExpandCollapse](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportsplitbuttoncontroltype). O ícone de seta não cria essa função. |
| Interruptor, checkbox e rádio | O [interruptor da Microsoft](https://learn.microsoft.com/en-us/uwp/api/windows.ui.xaml.automation.peers.toggleswitchautomationpeer?view=winrt-26100) é uma referência de comportamento para escolher `Button` com `Toggle` na DAC. A referência vem do XAML, sem dependência WinRT na VCL. | No [Button](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportbuttoncontroltype), `Invoke` e `Toggle` não coexistem para a mesma função. [RadioButton](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportradiobuttoncontroltype) não aceita `Toggle`. A marca do rádio não pode ser removida por uma alternância genérica. |
| Botão que apenas abre uma superfície | Para o período rápido, adotar `ExpandCollapse` na âncora. Há precedente no [DropDownButton da Microsoft](https://learn.microsoft.com/en-us/windows/windows-app-sdk/api/winrt/microsoft.ui.xaml.automation.peers.dropdownbuttonautomationpeer?view=windows-app-sdk-1.8). | [Invoke](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-implementinginvoke) não deve repetir a operação já descrita por `ExpandCollapse`. Para o botão simples do campo de data, onde a ação é abrir, usar uma única rota de comando. |
| Slider com indicador arrastável | O [slider](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportslidercontroltype) numérico precisa de `RangeValue`. O indicador arrastável pode ser uma parte [Thumb](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportthumbcontroltype) com `Transform.Move` se puder ser manipulado como tal. | Não criar botões de incremento invisíveis. Não deslocar o foco do slider para a parte arrastável. Se a parte não tiver contrato próprio, manter o valor na raiz e registrar a limitação. |

### Botões, seletores e valores

**Caminho de comando.** [TDACButton.Click](../../Source/Controls/DAC.Components.Controls.Button.pas#L590) verifica `Loading`. O adaptador deve verificar também a habilitação efetiva, contexto e geração. Chamar uma única vez a operação normal. Invocar diretamente o evento `OnClick` ignora a lógica da classe e de seus descendentes. No `TDACQuickPeriodPicker`, por exemplo, o método [Click](../../Source/Controls/DAC.Components.Controls.QuickPeriodPicker.pas#L226) alterna a abertura antes de chamar o herdado. `Expand` e `Collapse` precisam solicitar um estado específico, de maneira idempotente.

**Caixa e interruptor.** [Click](../../Source/Controls/DAC.Components.Controls.CheckBox.pas#L192) testa `Enabled`, `ReadOnly` e `FBindingCanModify`, alterna o valor e chama o herdado. [Espaço](../../Source/Controls/DAC.Components.Controls.CheckBox.pas#L269) chama `Toggle` diretamente. [SetChecked](../../Source/Controls/DAC.Components.Controls.CheckBox.pas#L527) dispara `OnChange` quando o estado muda. A proposta é tratar um pedido UIA de alternância como uma ativação pelo caminho de clique, observar a transição efetiva no estado comum e preservar a diferença já existente no teclado. Medir `OnClick` e `OnChange` por origem, inclusive ao clicar no texto e no indicador. O [contrato de CheckBox](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportcheckboxcontroltype) inclui o evento da propriedade de marcação.

**Rádio.** [TDACSelector.Toggle](../../Source/Controls/DAC.Components.Controls.CheckBox.pas#L599) atribui `True` ao rádio. A classe não define exclusão automática entre irmãos. O tipo [RadioButton](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportradiobuttoncontroltype) requer `SelectionItem` e identificação do contêiner de seleção. Definir a semântica pelo `Kind` efetivo. Resolver o grupo por uma relação real fornecida pelo dono ou pela estrutura inequívoca da tela. Se os limites forem ambíguos, registrar o grupo como pendência, sem criar um grupo fictício para passar no teste. Não declarar seleção exclusiva de vários controles até comprová-la. Não desmarcar irmãos, introduzir `GroupIndex` ou trocar o rádio por um interruptor durante essa migração.

**Slider.** [KeyDown](../../Source/Controls/DAC.Components.Controls.Slider.pas#L245) bloqueia alterações indevidas. [SetValue](../../Source/Controls/DAC.Components.Controls.Slider.pas#L513) limita o inteiro ao intervalo e chama `OnChange`. Escrever diretamente em `Value` pelo provedor contornaria as proteções de entrada. Propor recusa de valores fora do intervalo, não finitos ou fracionários no limite UIA. Manter o comportamento legado da propriedade Delphi e explicitar esse critério nos testes.

### Campos e texto nativo

1. **Medir o provedor existente.** No `TMaskEdit`, conferir o [contrato de Edit](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supporteditcontroltype), `Text`, `Value`, foco, posição do cursor, proteção, máscara e edição. Testar acentos, entrada por IME, seleção e área de transferência.
2. **Separar o multilinha.** O [TDACNativeMemo](../../Source/Controls/DAC.Components.Controls.Memo.pas#L191) deriva de `TMemo`. O [catálogo Win32](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-controlsupport) relaciona a classe de janela Edit a `Edit` e `Document`. O [guia do provedor Win32 de Value](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-implementingvalue) pede `ITextProvider` para leitura e `IValueProvider` em multilinha alterável. Já a [orientação de cliente .NET](https://learn.microsoft.com/en-us/dotnet/api/system.windows.automation.valuepattern.setvalue?view=windowsdesktop-9.0) alerta para a ausência de `ValuePattern` em multilinha. Priorizar o contrato Win32 no desenho do provedor da DAC e medir o que o proxy realmente oferece. Se faltar `Value` no modo editável, registrar a lacuna e avaliar integração específica antes de prometer escrita automatizada.
3. **Corrigir lacunas no nível certo.** Começar por rótulo, associação, descrição e nome do filho nativo. Avaliar [anotação dinâmica MSAA](https://learn.microsoft.com/en-us/windows/win32/winauto/dynamic-annotation-api) apenas quando o proxy observado aproveitar essas anotações. Se o proxy ignorar metadados ou contornar regras, desenhar uma integração específica e confirmar que `Text`, seleção e proteção continuam disponíveis. Publicar um segundo `Edit` sobre o editor cria ambiguidade e exige outra implementação de texto.
4. **Conservar regras de domínio.** [TDACNumericEdit](../../Source/Controls/DAC.Components.Controls.NumericEdit.pas#L655) restringe a API `Double` em `nvmExactBcd`. Preservar texto, separador e precisão do caminho `TryGetEditedValueBcd`. [TDACDateTimePicker](../../Source/Controls/DAC.Components.Controls.DateTimePicker.pas#L454) distingue edição e confirmação. Consultar o campo não pode provocar `CommitEditorValue`, saída de foco, validação ou gravação no conjunto de dados.
5. **Uma ação interna por função.** [ButtonEdit](../../Source/Controls/DAC.Components.Controls.ButtonEdit.pas#L108) cria botão com legenda vazia, fora da sequência de Tab. F3 passa por `CanModifyValue` e `ActionClick`. Dar nome à ação conforme o contexto e preservar foco. [DateTimePicker](../../Source/Controls/DAC.Components.Controls.DateTimePicker.pas#L344) também cria um botão real. Ambos devem aproveitar o provedor do botão em vez de duplicá-lo em um filho virtual.

### Abas, listas e janelas auxiliares

- **Abas.** [TDACTabs](../../Source/Controls/DAC.Components.Controls.Tabs.pas#L88) mantém `TPageControl` e um cabeçalho desenhado. Comparar os retângulos obtidos do Windows com [TabRectForPage](../../Source/Controls/DAC.Components.Controls.Tabs.pas#L770), `HitTestPageAt`, `TabVisible`, `ActivePageHeaderOnly`, deslocamento e orientação. Verificar a diferença entre índice de página e índice de aba visível. Se o proxy selecionar corretamente e errar a posição, isolar a correção ao cabeçalho. Se for indispensável substituir a navegação, comprovar que permaneceu um único conjunto de itens e que os filhos da página ativa continuam navegáveis. Manter `CM_DESIGNHITTEST` fora desse trabalho.
- **Combo.** O padrão [csDropDownList](../../Source/Controls/DAC.Components.Controls.ComboBox.pas#L1645) oculta o filho nativo. No modo com edição, o filho volta a aparecer. O [popup](../../Source/Controls/DAC.Components.Controls.ComboBox.pas#L1571) usa `TForm` e `TSkPaintBox`. Expor `List` e `ListItem` com `SelectionItem`, diferenciando destaque temporário e `ItemIndex` confirmado. Seguir o fluxo de [seleção e fechamento](../../Source/Controls/DAC.Components.Controls.ComboBox.pas#L904). `Value` atende texto livre, e a rolagem pertence à lista, conforme [ComboBox](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportcomboboxcontroltype). Testar listas maiores que `DropDownCount` antes de declarar todos os itens alcançáveis.
- **Confirmação.** [TDACModalDialog](../../Source/Controls/DAC.Components.Controls.Feedback.pas#L345) deriva de `TDACToast` e pode ocultar-se com Esc. O [Demo abre a confirmação](../../demo/Demo.Principal.pas#L479) com `TConfirmacaoPedido` e `Backdrop.ShowModalWithBackdrop`. A janela real deve expressar modalidade, devolver foco e impedir comandos no fundo. Preservar o provedor do Windows na área não cliente, incluindo os botões da barra de título.

### Calendário, hora, período e lista suspensa

**Data.** A entrada por texto permanece no editor. A janela de [data e hora](../../Source/Controls/DAC.Components.Controls.DateTimePickerPopup.pas#L27) desenha vários alvos. No modo data, o calendário organiza [dias em linhas e colunas](../../Source/Controls/DAC.Components.Controls.DateTimePickerPopup.pas#L221). Implementar os contratos de [Calendar](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportcalendarcontroltype) e [Grid](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-implementinggrid) antes de usar esse tipo. A ficha ilustra um `DataGrid` interno. Se essa camada for necessária, delegar à mesma representação e preservar um único conjunto de dias.

| Parte | Tipo e padrões | Aceite |
|---|---|---|
| Calendário mensal | `Calendar` (50001) com `Grid`, `Table` e `Selection` para uma data. Avaliar `Scroll` para navegação paginada por mês. | A seleção aponta para o dia real. Não oferecer `Value` na raiz do calendário. |
| Dias da semana | `Header` e sete `HeaderItem` na ordem usada pelo calendário. | Cada dia encontra o cabeçalho da coluna correspondente. |
| Dia válido | `ListItem` (50007) com `SelectionItem`, `GridItem` e `TableItem` quando associado aos cabeçalhos. | Nome com data completa, índices de base zero e posição coerente com o hit test. O [SelectDay](../../Source/Controls/DAC.Components.Controls.DateTimePickerPopup.pas#L565) altera a escolha provisória. |
| Espaço vazio na primeira ou última semana | Em coordenada válida da grade, fornecer célula vazia sem seleção ou ação, com a relação `ContainingGrid`. | Consultar espaço vazio não seleciona data de outro mês. Fora da faixa, devolver erro de argumento. |
| Anterior e próximo | Quatro `Button` com `Invoke` para mês e ano nos dois sentidos. | O mês visível e as referências de dias são atualizados sem confirmar alteração no editor. |
| Rodapé | `Button` com `Invoke` para Hoje, Limpar e OK conforme [tratamento das ações](../../Source/Controls/DAC.Components.Controls.DateTimePickerPopup.pas#L513). | Distinguir estado provisório, limpeza, confirmação e cancelamento. Voltar ao campo sem dupla notificação. |

**Hora.** O desenho apresenta valor de hora, ações de diminuir e aumentar e rodapé. Tratar como `Group` com `Text` e botões enquanto não existir um campo de incremento com contrato de [Spinner](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportspinnercontroltype). A forma visual e o uso de setas não bastam para declarar uma faixa linear ajustável. Conferir passagem de hora e meia-noite, teclas e ações com a janela aberta.

**Divergência estática encontrada.** [DrawTime](../../Source/Controls/DAC.Components.Controls.DateTimePickerPopup.pas#L262) mostra “− 1 min” e “+ 1 min”. O [clique](../../Source/Controls/DAC.Components.Controls.DateTimePickerPopup.pas#L535) e o [teclado](../../Source/Controls/DAC.Components.Controls.DateTimePickerPopup.pas#L346) usam `FTimeStepMinutes`. O [valor padrão do token](../../Source/DesignSystem/DAC.Components.DesignSystem.ControlTokens.pas#L1456) é 5 e a [janela recebe o valor configurado](../../Source/Controls/DAC.Components.Controls.DateTimePickerPopup.pas#L589). Homologar passos de 1, 5 e outro valor configurado. O rótulo visível e o nome acessível devem derivar do mesmo passo. A alteração do fonte permanece fora deste estudo.

**Período rápido.** [CanSelectPeriod](../../Source/Controls/DAC.Components.Controls.QuickPeriodPicker.pas#L185) verifica carregamento, hierarquia, atualização e os dois destinos. O [painel de doze botões](../../Source/Controls/DAC.Components.Controls.QuickPeriodPickerPopup.pas#L26) reaproveita posições para meses e anos. Em cada troca de modo, rever identidade, legenda, dica, visibilidade e foco. Destacar o mês atual não estabelece, por si só, um padrão de seleção persistente. Uma referência para janeiro não pode posteriormente escolher um ano por engano.

**Combo.** [ExpandCollapse](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-implementingexpandcollapse) pertence ao combo agregado, sem repetição na seta. Na visão Control, procurar o `ComboBox`, o editor quando houver texto livre, a seta, a lista e os itens. A visão Content pode mostrar uma estrutura mais simples. Preservar o proxy já existente quando o filho nativo está visível. Para `csSimple` ou estilos desenhados pelo proprietário, verificar a [sincronização do estilo](../../Source/Controls/DAC.Components.Controls.ComboBox.pas#L1695) e a janela real antes de prometer expansão ou edição.

**Esc tem semântica específica.** No [tratador do popup](../../Source/Controls/DAC.Components.Controls.ComboBox.pas#L739), as setas já alteram `ItemIndex` e chamam `NotifyValueChanged`. Esc fecha a lista sem desfazer automaticamente uma alteração anterior. Diferenciar movimento de mouse que só destaca, tecla que muda a seleção, escolha pelo clique e fechamento sem mudança. O teste de UIA precisa reproduzir essas diferenças.

### Árvores, grade e paginação

A maior dificuldade é manter uma identidade coerente enquanto a visualização muda. Uma consulta de leitor de tela pode ocorrer durante uma ordenação, uma edição ou uma troca de página.

| Operação | Regra de leitura | Regra de comando |
|---|---|---|
| Árvore em memória | Usar o [modelo de nós visíveis](../../Source/Controls/DAC.Components.Controls.TreeView.Model.pas#L213), os vínculos pai-filho, chave interna e geometria do [hit test](../../Source/Controls/DAC.Components.Controls.TreeView.pas#L762). Evitar tornar plana uma árvore filtrada. | Selecionar, expandir ou marcar pelo método que já atualiza o modelo. `ExpandCollapse` em todo `TreeItem`, inclusive estado `LeafNode` para folhas. |
| Árvore vinculada | Ler a revisão materializada e a seleção atual. Distinguir marcação local, campo de dados e seleção do registro. | [SetSelectedKey](../../Source/Controls/DAC.Components.Controls.DBTreeView.pas#L886) pode navegar. `TrySetChecked` pode escrever. Só uma solicitação explícita pode executar essas operações, verificando permissões, edição, erros e revisão. |
| Grade | [A preparação das linhas](../../Source/Controls/DAC.Components.Controls.DBGrid.pas#L974) percorre `DataLink.ActiveRecord` e o restaura. Não chamar a rotina de desenho em uma consulta. Preparar uma representação de leitura dos valores permitidos, fora do desenho, com revisão e paginação. | Revalidar a linha, coluna, ação e permissão. Usar `DisplayCellRect`, `ActionRect` e a mesma rota de comando do controle. Recusar a ação antiga após troca de página se o contexto já mudou. |
| Paginação | Os [botões internos](../../Source/Controls/DAC.Components.Controls.Pagination.pas#L454) são reutilizados. Identificar o destino lógico e a página atual, com nomes específicos para ícones. | Passar por `SetPageIndex` ou pela alteração válida do tamanho. Confirmar uma única chamada ao fluxo de [recarga do Demo](../../demo/Demo.Principal.pas#L494). |

### Composição das árvores e da grade

**Árvores.** Em [Tree](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supporttreecontroltype), retornar a seleção atual somente quando houver seleção persistente. Em [TreeItem](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supporttreeitemcontroltype), suportar `ExpandCollapse` inclusive em folhas, `SelectionItem` para o nó selecionável e `ScrollItem` se a árvore suportar rolagem. O ícone de expansão é parte da ação do nó. Expor uma caixa própria apenas para a marca visível, com nome contextual. A [árvore manual](../../Source/Controls/DAC.Components.Controls.TreeView.pas#L576) verifica visibilidade da caixa e permissão. A [árvore vinculada](../../Source/Controls/DAC.Components.Controls.DBTreeView.pas#L468) avalia se o nó pode ser marcado e distingue marcação local de campo vinculado. Testar um nó selecionado e desmarcado, um nó marcado sem ser o selecionado e uma folha.

**Grade.** A [configuração do TDACDBGrid](../../Source/Controls/DAC.Components.Controls.DBGrid.pas#L2347) define `ReadOnly := True`, títulos e redimensionamento. Também permite mudar entre navegação por linha e por célula. O [contrato de DataGrid](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportdatagridcontroltype) exige uma grade consultável. A presença de cabeçalhos exige as relações de tabela. A interface de edição de texto livre fica fora da grade atual.

| Região ou estado | Contrato proposto | Limite verificável |
|---|---|---|
| Grade e cabeçalhos | `DataGrid` com `Grid`, `Table`, `Selection` e `Scroll` conforme a função disponível. `Header` e `HeaderItem` aparecem em Control e ficam fora de Content. | `HeaderItem.Invoke` apenas se a coluna aceita ordenação. `Transform` nas colunas que permitem [redimensionamento](../../Source/Controls/DAC.Components.Controls.DBGrid.pas#L1716). |
| Linha e célula | Linha `DataItem` como contexto. Para cada posição, `Grid.GetItem` retorna o alvo de célula com `GridItem` e `TableItem` se houver cabeçalho. Uma célula estática pode ser `Text` com essas interfaces. | Verificar ordem visual de colunas, índices de base zero, relação à grade e cabeçalhos. Incluir células vazias. `GridItem` e `TableItem` são padrões, não tipos. |
| Seleção | Aplicar `SelectionItem` à unidade de seleção efetiva. `ScrollItem` para o item que pode ser trazido à vista. | Se o modo selecionar a célula, expô-la como `DataItem` selecionável. Evitar seleção simultânea artificial de linha e célula. Foco simples não equivale a seleção. |
| Marcador e seleção em massa | `CheckBox` com `Toggle` para cada marca oferecida. Incluir o controle do cabeçalho apenas com `AllowSelectAll` ativo. Mapear [dgssMixed](../../Source/Controls/DAC.Components.Controls.DBGrid.SelectionController.pas#L62) para `Indeterminate` no cabeçalho. | [ToggleCurrentSelection](../../Source/Controls/DAC.Components.Controls.DBGrid.pas#L2285) e [ToggleSelectAll](../../Source/Controls/DAC.Components.Controls.DBGrid.pas#L2313) têm efeitos distintos. Respeitar as opções, o contexto e a disponibilidade. |
| Comando de coluna | `Button` com `Invoke` dentro da célula correspondente, com nome que identifique a ação e o contexto permitido. | Verificar `ActionRect`, chave e revisão imediatamente antes de executar. Não aplicar a operação à linha que passou a ocupar o mesmo retângulo. |

**Risco de gravação.** A leitura das células está protegida contra edição genérica. Já o [controlador da seleção](../../Source/Controls/DAC.Components.Controls.DBGrid.SelectionController.pas#L134) pode chamar `Edit`, atribuir um booleano e executar `Post`. Manter `GetSelection`, `GetItem`, foco e leitura de `ToggleState` sem escrita. Somente a ação explícita de marcação pode seguir o fluxo autorizado da seleção. Nunca “testar” uma consulta alternando duas vezes o mesmo item.

**Limite de cobertura.** O número de registros do buffer do `DataLink` não estabelece a quantidade lógica da grade. Na galeria paginada, propor a página carregada como escopo do grid e comunicar a página no paginador. Se apenas a área visível estiver disponível, demonstrar operações sobre o restante da página ou declarar cobertura parcial. Não divulgar uma grade completa com contagens incorretas.

Para fontes grandes, criar sob demanda objetos COM das partes consultadas, manter identificadores opacos por chave e revisão e testar filtro, ordenação e reciclagem. Avaliar [ItemContainer e VirtualizedItem](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-workingwithvirtualizeditems) quando a fonte puder localizar e materializar o item com segurança. Realização e rolagem precisam ser distinguíveis. Se não houver chave estável, expirar as referências na mudança de revisão. Nenhum getter pode chamar `Locate`, `First`, `Next`, `Edit`, `Post`, buscar páginas, disparar ações ou alterar `ActiveRecord`.

### Gráficos, indicadores e relatórios

**Gráfico.** O [controle](../../Source/Controls/DAC.Components.Controls.Charts.pas#L373) pode disparar `OnPointClick` e chamar o [motor de interação](../../Source/Skia/DAC.Components.Charts.Engine.pas#L1014) na mesma entrada. A leitura deve partir dos dados e da geometria já preparados, sem executar `Activate` ou refazer a consulta. Uma única imagem é adequada para uma ilustração estática com descrição. A [especificação de Image](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportimagecontroltype) impede usar esse mesmo objeto para invocar ações ou selecionar itens.

| Função do gráfico | Representação proposta | Cenário de aceite |
|---|---|---|
| Resumo sem interação | `Group` e `Text` com título, série, categoria, valor e unidade. `Image` só quando a alternativa textual for suficiente. | A informação essencial continua compreensível sem distinguir cores. |
| Página da legenda | Dois `Button` com `Invoke` quando os comandos existirem. | Conferir limites e substituição dos itens acessíveis. |
| `legend.selectedMode` | Em `false`, texto informativo. Em múltiplo, `CheckBox` com `Toggle` associado à visibilidade. Em único, `List` com `Selection` e `ListItem` com `SelectionItem` se houver grupo exclusivo comprovado. | O estado marcado significa série visível. Não usar a seleção de ponto para inferir visibilidade da série. |
| `series.selectedMode` | Uma coleção selecionável pode usar `List` e `ListItem`. Respeitar multiplicidade efetiva e o escopo em que o motor limpa a seleção. | Testar duas séries, dois pontos com a mesma legenda e seleção que persiste depois de redesenhar. |
| Ponto com comando | `Button` com `Invoke` se for apenas comando. Quando também houver seleção, oferecer `Invoke` em um [ListItem](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportlistitemcontroltype) somente para ação distinta. | Não disparar o callback de negócio ao consultar o ponto. Se o comando e a seleção forem inseparáveis, manter uma operação sem duplicá-la e registrar o limite. |

O [tratamento de teclado atual](../../Source/Controls/DAC.Components.Controls.Charts.pas#L376) trata Esc. A navegação entre pontos depende de suporte adicional. Para a linha temporal, comunicar os segmentos e o estado atual em ordem de tempo. Sem seleção real, elementos de texto são preferíveis a itens selecionáveis artificiais.

**Indicadores.** Em [ProgressBar](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportprogressbarcontroltype), expor a faixa numérica do progresso determinado como somente leitura. Incrementos de alteração não se aplicam e devem seguir o contrato do padrão. [ProgressRing da Microsoft](https://learn.microsoft.com/en-us/uwp/api/windows.ui.xaml.automation.peers.progressringautomationpeer?view=winrt-26100) é referência para o indicador de atividade, sem um valor percentual inventado. O [timer da DAC](../../Source/Controls/DAC.Components.Controls.Loading.pas#L434) depende de `Active`, `Enabled` e visibilidade. No [exemplo de animação](../../demo/Demo.Principal.pas#L466), desligar o movimento não prova conclusão de uma tarefa. Quando vários efeitos ilustram o mesmo estado, anunciar uma única vez no dono.

**Mensagens e barra de estado.** Usar `StatusBar` com partes de leitura identificadas. [Grid é opcional na barra](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportstatusbarcontroltype). As duas strings atuais não justificam simular campos editáveis. Para [ToolTip](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supporttooltipcontroltype), verificar a associação ao alvo lógico mesmo que [o pai visual seja compartilhado](../../Source/Controls/DAC.Components.Controls.Feedback.pas#L535). Um aviso que muda e uma dica aberta pelo usuário têm eventos diferentes.

**Prévia.** [TDACReportViewer.PaintBoxDraw](../../Source/Controls/DAC.Components.Controls.ReportViewer.pas#L131) desenha `PageIndex` e `ZoomPercent` nos indicadores e contém texto demonstrativo. Os [botões externos](../../demo/Demo.Principal.pas#L533) alteram essas propriedades. O fonte analisado não evidencia paginação real do conteúdo nem transformação de escala da página por esses valores. Não inferir `Transform2.Zoom` do nome `ZoomPercent`. Antes de [Document](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportdocumentcontroltype), extrair uma representação de página compartilhada com a apresentação, com ordem de leitura, `ITextProvider`, `ITextRangeProvider`, busca, intervalos, seleção suportada e retângulos no nível de zoom efetivo.

## 8. Entrega incremental e impacto de compatibilidade

A estimativa é relativa ao trabalho e risco observados. A duração em dias depende da primeira prova COM no Tokyo, da fidelidade dos proxies nativos e da cobertura de itens fora da tela.

| Etapa | Dependência e escopo | Critério de saída | Risco |
|---|---|---|---|
| 0. Medir | Instrumentação opcional dentro do Demo, sem novos provedores. Capturar linha de base de propriedades, padrões, ações, eventos, foco e custo. | Comparação reproduzível para as 11 páginas e os popups, com dados sensíveis omitidos. | Médio |
| 1. Provar a integração | Após 0, implementar host, identidade e eventos em botão, caixa e interruptor. Sondar editor protegido e abas sem substituir o que funciona. | Distinguir os dois tipos e os dois padrões, sem ação duplicada. Confirmar senha, foco, destruição segura e modo desativado. | Alto |
| 2. Ampliar casos simples | Após 1, aplicar contratos compartilhados de seleção, faixa, editores, textos, grupos, avisos e modalidade. | Passar pelos casos da matriz, incluindo grupo de rádio validado, bloqueios, BCD e ausência de perda de foco. | Médio a alto |
| 3. Integrar janelas auxiliares | Após 1 e 2, unificar lista, campos de data, períodos rápidos, abas com lacuna comprovada e paginação. | Uma raiz lógica por função, abertura e fechamento idempotentes, cancelamento, seleção e foco coerentes. | Alto |
| 4. Validar hierarquias | Após infraestrutura de fragmentos, árvore em memória e depois árvore de dados. | Navegação reversível, recorte correto e nenhum movimento de registro na consulta. | Alto |
| 5. Validar grade | Após 3 e 4, cabeçalhos, células, seleção, ações, bloqueio de edição e virtualização. | Cobertura declarada de linhas, ação no registro correto, consultas sem gravação e referência obsoleta recusada. | Muito alto |
| 6. Completar conteúdo complexo | A partir da infraestrutura de fragmentos, gráficos, linha temporal e modelo de relatório. Pode evoluir em paralelo à grade. | Tarefas de leitura e ação por teclado e tecnologia assistiva, com limitações de texto documentadas. | Alto a muito alto |

### Adoção e reversão

1. Na fase piloto, ativação explícita só no Demo e controle central da cobertura por família. Após aceite, integração automática sob demanda nas famílias aprovadas, sem alteração obrigatória no DPR ou DFM dos consumidores. Prever opção de desativação antes da criação das janelas. Mudar o provedor de uma janela em uso exige tratar referências já entregues.
2. Preservar nomes das classes, propriedades, valores padrão, ordinais, eventos e fluxo de streaming. A alteração da árvore visível é um contrato novo para clientes externos. Publicar uma tabela de migração dos seletores frágeis, por exemplo, de painel com legenda “Salvar” para `Button` com ID estável. A compatibilidade de fonte e DFM não garante compatibilidade binária de DCUs e BPLs.
3. Na implementação, manter as novas unidades de runtime no [pacote combinado](../../Package/DACSkiaComponents.dpk) e no [pacote de execução](../../Package/DACSkiaComponentsRuntime.dpk). O [pacote de design](../../Package/DACSkiaComponentsDesign.dpk) continua dependendo do runtime. Verificar o caminho de units no [Demo](../../demo/Demo.dproj). Evitar inicialização de UIA no carregamento da BPL pelo Delphi.
4. Se uma família causar duplicidade, perda de foco, travamento ou escrita indevida, suspender aquela integração antes da criação dos controles e recuperar o comportamento herdado. Registrar a cobertura removida e verificar o modo desativado no Demo. Não prometer que desligar UIA na DAC elimina os proxies do Windows.

## 9. Como homologar exclusivamente no Demo oficial

**Proposta ainda não implementada.** Acrescentar um modo opcional `-validar-uia` ao [Demo.dpr](../../demo/Demo.dpr). Manter o `Demo.exe` único e o fluxo normal de mensagens da aplicação ativo durante o diagnóstico. O modo `-validar-skia` existente deve conservar o comportamento atual. Não criar cliente de teste em outro projeto, executor separado ou cópia modificada do executável.

O cliente de diagnóstico `IUIAutomation` deve operar em uma thread COM MTA sem janelas, conforme a [orientação de threading da Microsoft](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-threading). Fazer consultas e registro ou remoção de assinaturas nessa thread. Restringir a busca à janela do Demo e às suas janelas auxiliares identificadas. Encaminhar à thread VCL apenas os passos de preparação e conferência do modelo. Evitar que ela espere bloqueada pelo cliente que precisa da própria VCL para responder.

| Verificação | Evidência a coletar | Aceite proposto |
|---|---|---|
| Descoberta | Visões `Raw`, `Control` e `Content`, caminho, tipo, ID, nome permitido, padrões, foco, retângulo e estados. Repetir com leitor conectado depois da criação. | Um alvo funcional por operação e IDs locais sem colisão. Sem controles decorativos duplicando nomes ou ações. |
| Comandos | Comparar separadamente UIA, mouse, teclado e alteração programática. Conferir contador de callbacks, mensagem de estado e efeito real. | Um efeito por comando permitido, nenhum em comando negado. Mudança efetiva com evento correspondente. |
| Edição | Entrada manual, colagem, seleção, máscara, BCD, erro, senha e vínculo somente leitura. | Um editor, sem vazamento nos dados coletados e sem mudança de valor causada por consulta. |
| Geometria | 96, 120, 144 e 192 PPI quando disponíveis, dois temas, rolagem, redimensionamento e troca de monitor. Conferir `ElementFromPoint` e clique em partes internas. | O centro útil e as bordas testadas atingem o alvo correto. A troca de tema conserva ID e função. |
| Vida útil | Criar sem pai, carregar e salvar DFM legado, montar hierarquia, recriar janela, remover nó, fechar popup e formulário com referências ainda vivas. | Sem erro de pai ausente, travamento ou acesso a objeto destruído. Consultas obsoletas falham de maneira controlada. |
| Dados | Comparar registro, edição, seleção, filtros, alterações pendentes, quantidade de leituras e notificações antes e depois de enumerar. | Zero movimentação ou gravação decorrente de leitura. A ação explícita afeta somente o contexto validado. |
| Desempenho | Comparar integração DAC desativada, habilitada sem cliente, cliente lendo e cliente inscrito. Medir abertura, rolagem, consultas frias e repetidas, mediana, percentil 95, memória, objetos COM e recursos da interface. | Nenhum evento por quadro, nenhuma varredura integral por consulta pontual e nenhum crescimento contínuo após ciclos. Fixar orçamento de latência a partir da etapa 0. |
| Uso assistivo | Percorrer o próprio Demo com teclado e Narrador do Windows. Registrar o que foi anunciado, o que o usuário conseguiu executar e o foco após o fechamento. | Localizar, entender, operar e conferir o resultado sem depender da cor ou de coordenadas memorizadas. |

### Provas negativas que impedem aceitar um tipo incorreto

| Cenário | Resultado que reprova a integração |
|---|---|
| Botão, caixa e interruptor | O comando simples oferece `Toggle`, o interruptor é classificado como caixa ou uma única operação gera duas ativações. |
| Rádio e aba | O rádio aceita `Toggle`, a aba oferece `Invoke` ou a seleção anunciada não corresponde à página ativa. |
| Campo e filho | O valor digitado vira nome, uma senha é legível, a busca aparece duas vezes ou o adaptador quebra a seleção nativa. |
| Combo e período | A raiz do combo anuncia `Scroll`, a opção aparece em duas listas ou a segunda chamada a `Expand` fecha o painel. |
| Data e hora | Dia fora do mês fica acionável, uma consulta confirma a edição ou a quantidade anunciada de minutos difere do efeito real. |
| Árvore, grade e paginação | Uma consulta move o cursor, grava seleção, executa o comando de outra linha ou trata o índice reciclado como identidade permanente. |
| Mensagem, animação e relatório | Uma animação gera anúncios a cada quadro, um controle embutido é anunciado como janela modal ou uma prévia sem intervalos anuncia `Document`. |

Para cada caso, registrar a classe DAC e o modo ativo, o alvo e o ancestral, as visões inspecionadas, `AutomationId`, `CurrentControlType`, padrões encontrados e ausentes, operação solicitada, eventos efetivos e resultado no modelo. Separar **aprovado**, **divergente**, **não aplicável** e **não verificado**. Conferir a resposta de `GetCurrentPattern` mesmo quando a propriedade de disponibilidade disser que a capacidade existe. Não incluir valores protegidos.

### Primeiro roteiro de decisão

1. Encontrar “Salvar” e invocar. Conferir [ActionClick](../../demo/Demo.Principal.pas#L423) e a barra de estado. Repetir com “Indisponível” e “Salvando” e exigir zero ações.
2. Localizar `demoCheck`, ler o estado, assinar a propriedade, alternar por UIA e retornar pelo teclado. Repetir por mouse e por `Checked`. Comparar as transições e a quantidade de eventos Delphi de cada origem.
3. Comparar `demoToggle` com `demoCheck`. Ambos permitem `Toggle` e recusam `Invoke`. Confirmar `Button` no primeiro e `CheckBox` no segundo. Verificar a disponibilidade da ação com edição bloqueada.
4. Verificar `Password`, `CustomerEmail`, `CustomerCode` e `Locked`. Usar texto sintético protegido, erro visível e F3. Conferir seleção, foco e proteção tanto no pai quanto no filho. Omitir textos protegidos do relatório.
5. Alternar entre os níveis de abas e voltar. Comparar foco, página visível, `SelectionItem`, clique e área útil do cabeçalho. Recriar a janela e repetir a descoberta.
6. Encerrar com referências antigas em mãos, confirmar falha segura, repetir com o recurso desligado e comparar custo, DFM e comportamento visual.

**Decisão de avanço.** Aprovada a etapa 1, aplicar a infraestrutura às famílias seguintes. Suspender a ampliação se houver acesso a conteúdo protegido, bloqueio da interface, alteração indevida dos dados, perda de teclado, duplicação de uma ação ou provedor inválido após recriação. A coleta desta análise estabelece a evidência inicial da interface. Os ensaios COM, os testes com leitor de tela, a matriz de DPI, a compilação dos pacotes com a nova integração e a homologação no designer continuam pendentes.
