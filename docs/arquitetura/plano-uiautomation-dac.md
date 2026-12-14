# Plano de implementação do UI Automation na paleta DAC

Proposta para execução • 13/12/2026 • Delphi 10.2 Tokyo • VCL Win32

## 1. Resultado e escopo

Entregar os **32 componentes** da [paleta DAC Skia](../../Source/DesignTime/DAC.Components.Design.Register.pas#L46) com seus papéis, nomes, estados, relações e ações acessíveis pelo Windows. Os controles compostos devem expor cada função útil uma vez. Serviços e elementos gráficos decorativos também entram no aceite, pela ausência de alvos indevidos e pela acessibilidade da função que apoiam.

O [estudo revisado](uiautomation-dac.md) define os tipos e as interfaces. Este plano organiza a implementação, a prova de compatibilidade e a liberação. Todas as etapas são propostas. Os nomes de unidades e parâmetros novos podem ser ajustados durante a implementação. Os nomes dos controles citados nos testes vêm do DFM atual.

**Três decisões já fixadas pelo projeto**

- A primeira entrega completa cobre a paleta inteira. O piloto faz parte dela e precisa ser aprovado antes de repetir a infraestrutura nas demais famílias.
- Preservar a API Delphi, o streaming, a interação e o comportamento de aplicações existentes. A distribuição prevê recompilar as aplicações. Preservar a compatibilidade de fonte e de DFM não equivale a garantir intercâmbio binário de DCUs ou BPLs de versões diferentes.
- Toda verificação funcional pertence ao [Demo oficial](../../demo/Demo.dproj) e ao seu único `Demo.exe`. Os pacotes oficiais podem ser compilados como bibliotecas. Não criar projetos de teste, outros executáveis, cópias instrumentadas, clientes externos, scripts de automação da interface ou aplicações consumidoras de validação.

### Sequência de entrega

| Etapa | Depende de | Entrega verificável | Classes com primeiro aceite |
|---|---|---|---:|
| 0. Linha de base | Checkout e Demo atuais | Inventário, contratos atuais e cliente de diagnóstico integrado | 0 |
| 1. Infraestrutura e piloto | 0 | Comando, alternância, editor protegido e navegação em abas | 5 |
| 2. Famílias compartilhadas | 1 | Entradas, faixas, estrutura, mensagens e modalidade | 17 |
| 3. Controles compostos | 1 e 2 | Listas, datas, hora, período e paginação | 4 |
| 4. Hierarquia | 1 e 2, com fragmentos da etapa 3 | Árvores manual e vinculada | 2 |
| 5. Grade | 3 e 4 | Cabeçalhos, células, seleção, ações e acesso a itens fora da área visível | 1 |
| 6. Conteúdo complexo | 2 e 3 | Gráficos, linha temporal e prévia | 3 |
| 7. Homologação e distribuição | 0 a 6 | Regressão completa, reversão e guia de atualização | 32 reavaliadas |

O trabalho sobre gráficos e prévia pode avançar após a etapa 3, enquanto se concluem árvores e grade. As classes entram na contagem uma única vez. Uma etapa posterior precisa repetir as provas das dependências que modificar. O estudo fornece a [matriz completa](uiautomation-dac.md#L112) e a [relação de IDs e interfaces](uiautomation-dac.md#L179).

## 2. Como preservar os contratos

| Contrato | Antes de alterar | Regra para aceitar a mudança |
|---|---|---|
| API e DFM | Registrar classes, herança, assinaturas, propriedades publicadas, ordinais, valores padrão, `stored`, vínculos e métodos associados a eventos. Guardar no Demo a referência do DFM anterior em memória ou recurso de dados. | Carregar e regravar os mesmos valores sem propriedades obrigatórias novas, perda de referências ou ajustes nos formulários consumidores. Comparar a semântica persistida e diferenças de serialização relevantes. |
| Criação e designer | Exercitar criação sem pai, leitura do DFM, atribuição e remoção de pai, destruição e recriação do HWND. | Nenhum acesso antecipado a `Handle`, `HandleNeeded` ou geometria que force janela. Nenhum provedor no designer. Abrir o DFM oficial no Delphi e navegar pelas abas sem erro de janela pai. |
| Eventos e interação | Registrar ordem, quantidade, remetente e efeito de cada origem de entrada. Incluir caminhos que rejeitam alterações. | Preservar diferenças existentes entre mouse, tecla, atribuição Delphi e vínculo. Uma ação UIA aceita percorre uma só rota. Operação negada não dispara comando comercial. |
| Entrada nativa | Medir foco, atalhos, caret, seleção, IME, máscaras, validação, precisão BCD e proteção. | Um único editor real por função. Nenhum valor protegido em nomes, intervalos, eventos, capturas de diagnóstico ou logs. |
| Dados | Registrar posição, seleção, edição, conteúdo, alterações pendentes, recargas e chamadas de negócio. | Leitura UIA não movimenta registro, busca página, confirma edição ou grava. Toda operação explícita respeita permissão, contexto e revisão. |
| Renderização | Registrar os dois temas, textos do Windows, geometria e amostras de referência do Demo. | Skia, Windows e Design System mantêm seus papéis. Sem StyleHook novo, estilo global, pintura duplicada, consulta COM durante pintura ou evento por quadro. |
| Consumidores UIA | Capturar os seletores que já funcionam e quais dependem de `Pane`, legenda ou posição. | Preservar alvos válidos. Documentar os seletores que mudarem de papel, oferecer identificação estável e testar a reversão. Não duplicar o controle para conservar um seletor antigo. |

Ao encontrar um erro preexistente, reproduzir e registrar primeiro no Demo. Isolar a correção do defeito em uma mudança própria, sem redefinir o contrato geral para satisfazer o teste. O caso da legenda de minutos aparece na etapa 3.

## 3. Etapa 0 — tornar o Demo capaz de verificar a si próprio

### 0.1. Fixar a linha de base

1. Identificar revisão, alterações locais, configuração, compilador, SDK, biblioteca Skia, PPI, tema e modo de janela. Recompilar pelos [alvos oficiais](../../tools/build-oficial.ps1#L100). Executar e preservar a evidência existente de `-validar-skia` antes dos primeiros provedores.
2. Criar no Demo uma matriz de casos com classe da paleta, instância nomeada, ancestral, página, modo, filhos, tipos esperados, padrões exigidos e proibidos, efeito e evento. Cruzar o registro de design com o [DFM da galeria](../../demo/Demo.Principal.dfm). O [inventário de streaming](../../demo/Demo.ValidacaoSkia.pas#L1121) inclui classes auxiliares. Nem `Owner` nem o total de elementos visíveis definem a cobertura UIA.
3. Reaproveitar as instâncias das 11 páginas e o [diálogo de confirmação](../../demo/Demo.Confirmacao.dfm). Preparar variantes temporárias dentro da mesma galeria exclusivamente durante a validação. Restaurar propriedades, vínculos, callbacks, foco e dados em `finally`.
4. Ampliar [CheckStreaming](../../demo/Demo.ValidacaoSkia.pas#L618) para as famílias restantes. Verificar valores padrão e não padrão, referências entre controles, coleções, eventos e ida e volta da hierarquia. Manter os cenários de abas sem pai e leitura do DFM que já existem em [ValidarGaleria](../../demo/Demo.ValidacaoSkia.pas#L1274).

### 0.2. Executar o cliente UIA dentro do mesmo processo

O [Demo.dpr atual](../../demo/Demo.dpr#L29) executa `ValidarGaleria` antes de `Application.Run` e libera o formulário ao terminar. O [validador de teclado](../../demo/Demo.ValidacaoSkia.pas#L768) também troca eventos e simula mensagens. Essas provas continuam separadas para que o cliente UIA encontre a galeria em seu estado normal.

| Passo | Responsável proposto | Comportamento |
|---|---|---|
| Inicializar | `Demo.dpr` | Escolher uma única modalidade por execução. Manter a abertura interativa e os argumentos atuais. No modo UIA, escolher a política antes dos HWNDs e entrar em `Application.Run`. |
| Preparar | `Demo.ValidacaoUIA.pas` | Iniciar após exibição do formulário. Selecionar a página e preparar dados na thread VCL. Publicar sinal de prontidão da etapa sem bloquear a janela. |
| Consultar | `Demo.ValidacaoUIA.Cliente.pas` | Criar `IUIAutomation` em uma thread MTA sem janelas, restrita ao Demo e aos seus popups. Enumerar Raw, Control e Content, consultar padrões, assinar eventos e comandar os alvos. |
| Conferir | `Demo.ValidacaoUIA.Casos.pas` | Conferir a resposta do cliente, o evento e o efeito observado no modelo. Separar chamada COM, mensagem simulada e entrada física. Testar também a conexão tardia do cliente. |
| Encerrar | Coordenador do Demo | Cancelar solicitações pendentes, remover assinaturas na thread cliente, liberar interfaces e encerrar COM. Só depois finalizar o formulário principal. Testar referências expiradas em controles e janelas auxiliares antes disso. |

Usar passos com confirmação de conclusão e prazo definido. Evitar esperas fixas como prova de sucesso. A fila da VCL permanece livre enquanto o cliente consulta a própria aplicação. Um atraso excessivo deve registrar a etapa, falhar o caso e levar ao encerramento controlado. O script de build só compila, inicia o executável oficial e lê resultado e prazo. Nenhuma lógica de inspeção da interface sai do Demo.

### 0.3. Distinguir modos e resultados

| Entrada | Situação | Resultado esperado |
|---|---|---|
| `Demo.exe` | Existente | Galeria interativa, sem cliente de teste ou alteração dos dados de exemplo. |
| `Demo.exe -validar-skia` | Existente | Continuar gerando `ValidacaoSkia.log` com `PASS Demo` e saída zero quando a regressão passar. |
| `Demo.exe -validar-uia -uia-base` | Proposta | Capturar comportamento nativo com provedores DAC desligados. A coleta registra lacunas. Ela não aprova a implementação. |
| `Demo.exe -validar-uia` | Proposta | Validar as famílias ativadas e registrar explicitamente as pendentes. Um resultado parcial não vale como aprovação dos 32 componentes. |
| `Demo.exe -validar-uia -uia-completo` | Proposta | Exigir todos os casos obrigatórios automatizados, saída zero e `PASS UIA 32/32`. Falha ou pendência obrigatória gera saída diferente de zero. |

Manter o diretório de evidências já adotado por [EvidenceDirectory](../../demo/Demo.ValidacaoSkia.pas#L651), incluindo `-evidencias-locais`. Usar arquivos distintos por modo, com identificação da execução para impedir a leitura de resultados antigos. A aprovação automática não substitui as verificações presenciais da etapa 7.

**Saída da etapa 0.** Exigir uma linha de base reproduzível, classes 32/32 associadas a casos, encerramento sem bloqueio e regressão Skia intacta. Medir o custo com o recurso desligado antes de fixar orçamentos de tempo e memória.

## 4. Etapa 1 — provar a infraestrutura com cinco controles

### Ordem de construção

| Lote | Trabalho proposto | Prova antes de seguir |
|---|---|---|
| 1A. Interoperabilidade | Isolar em `Source/Windowing/DAC.Components.UIA.Interop.pas` as declarações indispensáveis do SDK. Conferir GUIDs, vtables, convenção de chamada Win32, tamanhos, sinal, `HRESULT`, `VARIANT`, `BSTR` e `SAFEARRAY`. Resolver funções opcionais de forma segura. | O próprio Demo inicializa e encerra o cliente, consulta um alvo nativo e simula indisponibilidade da integração DAC preservando a rota herdada. |
| 1B. Modelo | Adicionar em `Source/Core/` a descrição semântica independente de VCL e Skia. Adaptadores em `Source/Controls/` exportam estado, identidade, capacidades, geometria e comandos. Não reutilizar ordinais de `TDACAccessibleRole` como IDs do Windows. | A mesma entrada de modelo explica função, nome, estado, proteção e ação. Nenhuma leitura cria janela, altera modelo ou depende de pixels. |
| 1C. Janela e provedor | Em `Source/Windowing/` separar host e provedor. Tratar `WM_GETOBJECT` localmente para `UiaRootObjectId`, usar o provedor do HWND e delegar os demais pedidos ao herdado. Não substituir o gerenciador de janelas da DAC ou o suporte MSAA da barra de título. | Identidade COM estável por geração. Desconexão segura na destruição. Uma referência antiga retorna `UIA_E_ELEMENTNOTAVAILABLE` mesmo quando o número do HWND é reutilizado. |
| 1D. Execução e eventos | Dar vida própria aos objetos COM, com contexto revogável. Encaminhar alterações à VCL. Revalidar geração, operação e habilitação antes de agir. `Invoke` retorna sem esperar pelo fechamento do modal. Sinalizar estado confirmado fora do desenho, sem duplicar eventos nativos. | Uma ação permitida tem um efeito. Não há callback tardio, notificação de mesmo valor, exceção Delphi atravessando COM ou chamada à VCL fora da thread da interface. |
| 1E. Partes internas | Introduzir os contratos de fragmento e raiz quando mais de um alvo compartilhar uma janela. Implementar pai, irmãos, filhos, foco lógico, retângulo de tela e elemento sob o ponto. | Conferir navegação nos dois sentidos e posição nas partes reais. Um filho nativo e sua sobreposição representam uma só função. |

Integrar cada unidade ao [pacote combinado](../../Package/DACSkiaComponents.dpk) e ao [runtime](../../Package/DACSkiaComponentsRuntime.dpk). O [pacote de design](../../Package/DACSkiaComponentsDesign.dpk) continua referenciando o runtime. Verificar a resolução de units no Demo. As units de diagnóstico ficam fora das BPLs. A biblioteca não deve inicializar o cliente COM ao ser carregada pela IDE.

### Fluxo que o piloto precisa demonstrar

1. O cliente encontra `btnKindPrimary` pelo ancestral e pelo ID e confirma `Button` (50000) com `Invoke` (10000).
2. O provedor encaminha um comando à VCL. Revalida a geração e o estado, entra uma vez em [TDACButton.Click](../../Source/Controls/DAC.Components.Controls.Button.pas#L590) e mantém o [tratador da galeria](../../demo/Demo.Principal.pas#L423).
3. O cliente observa a ativação e a mudança em `StatusBar.LeftText`. Repetir com `btnLoading` e `btnDisabled` deve produzir zero efeitos.
4. Repetir o percurso com `demoCheck` e `demoToggle`. Os dois expõem `Toggle` (10015), com tipos distintos. Para atingir um estado desejado, primeiro ler `ToggleState` e alternar somente se necessário.

### Casos do piloto

| Caso e classe | Instância do Demo | Implementar | Comprovar antes de avançar |
|---|---|---|---|
| 1.1 [TDACButton](../../Source/Controls/DAC.Components.Controls.Button.pas#L58) | [btnKindPrimary](../../demo/Demo.Principal.dfm#L357) | Integrar `Button` e `Invoke`. Resolver nome de botão só com ícone. Preservar as variantes de `Kind`. | Testar Salvar, carregando, desabilitado, ícones, teclado, duplo clique e destruição em callback. Confirmar dois comandos separados em `SplitMain` e `SplitMenu`. |
| 1.2 [TDACCheckBox](../../Source/Controls/DAC.Components.Controls.CheckBox.pas#L120) | [demoCheck](../../demo/Demo.Principal.dfm#L905) | Integrar `CheckBox` e `Toggle` no seletor. Observar a transição de `Checked` sem alterar a diferença entre `Click` e Espaço. | Alternar no indicador e no texto, por teclado, COM e Delphi. Contar `OnChange` e `OnClick` separadamente. Bloquear escrita em leitura ou vínculo protegido. |
| 1.3 [TDACToggleSwitch](../../Source/Controls/DAC.Components.Controls.ToggleSwitch.pas#L10) | [demoToggle](../../demo/Demo.Principal.dfm#L919) | Usar `Button` com `Toggle`, sem `Invoke`. Escolher o papel pelo `Kind` efetivo do seletor. | Confirmar estado inicial ligado. Conferir a mudança de `Animate` nos três indicadores e o evento de estado uma só vez. |
| 1.4 [TDACEdit](../../Source/Controls/DAC.Components.Controls.Edit.pas#L62) | [Password](../../demo/Demo.Principal.dfm#L716) | Medir o `TMaskEdit` e complementar nome, ajuda e validação onde faltar. Preservar `Edit`, `Text` e `Value` conforme proteção. | Usar senha sintética, CPF, busca, obrigatório, `CustomerEmail` e `Locked`. Leitura de senha deve falhar. Nenhum texto sensível no pai, filho, intervalo, evento ou log. |
| 1.5 [TDACTabs](../../Source/Controls/DAC.Components.Controls.Tabs.pas#L88) | [GalleryTabs](../../demo/Demo.Principal.dfm#L74) | Preservar `Tab.Selection` e `TabItem.SelectionItem` nativos válidos. Comparar posição com o cabeçalho DAC e corrigir somente lacunas demonstradas. | Percorrer 11 páginas e as 3 abas de `ExampleTabs`. Testar `ActiveIndex`, `ActivePage`, `TabIndex`, abas ocultas, Ctrl+Tab, foco, DPI e designer. Reprovar `Invoke` em aba. |

**Saída da etapa 1.** As três combinações de tipo e ação precisam ser distinguíveis pela API. Um leitor que chega depois da criação encontra o estado atual. Senha e foco passam nas provas negativas. Uma referência antiga falha com segurança e o modo desativado preserva a rota anterior. Sem esses resultados, corrigir o piloto antes de ampliar.

## 5. Etapa 2 — famílias compartilhadas

### Seleção, valores e edição

Depois do piloto, aplicar o mesmo adaptador aos descendentes do seletor e do campo editável. As propriedades existentes continuam com a mesma semântica. Nunca transformar um valor de senha em nome de elemento, serializar intervalos protegidos ou registrar o texto de um erro com o valor digitado.

| Caso e classe | Instância do Demo | Implementar | Comprovar antes de avançar |
|---|---|---|---|
| 2.1 [TDACRadioButton](../../Source/Controls/DAC.Components.Controls.RadioButton.pas#L10) | [demoRadio](../../demo/Demo.Principal.dfm#L912) | Resolver `RadioButton.SelectionItem` e o contêiner a partir do grupo real. Não acrescentar exclusão automática nem `GroupIndex`. | Preparar mais um rádio no mesmo Demo e testar grupos conhecidos e ambíguos. Selecionar duas vezes não desmarca. Impedir `Toggle` e alterações implícitas em irmãos. |
| 2.2 [TDACSlider](../../Source/Controls/DAC.Components.Controls.Slider.pas#L21) | [demoSlider](../../demo/Demo.Principal.dfm#L937) | Expor `Slider.RangeValue`, mínimo, máximo, passo e bloqueios. Reutilizar o caminho de interação, com `Value` e `Position` coerentes. | Testar `progressSlider`, arraste, setas e extremos. Recusar fração, infinito e valor fora da faixa na API sem mudar o comportamento do setter Delphi. |
| 2.3 [TDACProgress](../../Source/Controls/DAC.Components.Controls.Progress.pas#L33) | [demoProgress](../../demo/Demo.Principal.dfm#L1115) | Expor `ProgressBar.RangeValue` somente leitura, incluindo a versão circular. | Comparar `demoCircularProgress` após mudar o slider e o máximo. Uma mudança por estado final, zero escritas e nenhum anúncio por quadro. |
| 2.4 [TDACNumericEdit](../../Source/Controls/DAC.Components.Controls.NumericEdit.pas#L40) | [Price](../../demo/Demo.Principal.dfm#L753) | Preservar `Edit` textual e conversão de domínio. Não sintetizar faixa arbitrária. Reutilizar o caminho BCD exato. | Em `Price` e `Weight`, conferir vazio, sinal, casas, separador pt-BR, modo legado e BCD além da precisão de `Double`. Ler sem confirmar. |
| 2.5 [TDACButtonEdit](../../Source/Controls/DAC.Components.Controls.ButtonEdit.pas#L21) | [CustomerCode](../../demo/Demo.Principal.dfm#L744) | Representar editor e ação de busca `Button.Invoke` com nome contextual. Respeitar `CanModifyValue`. | Comparar F3, botão, COM e vínculo bloqueado. Uma consulta por ativação, foco no editor e uma única parada de Tab. |
| 2.6 [TDACMemo](../../Source/Controls/DAC.Components.Controls.Memo.pas#L38) | [Notes](../../demo/Demo.Principal.dfm#L782) | Medir o proxy do `TMemo` multilinha. Preservar `Text`, seleção e rolagem. Resolver `Value` no modo alterável segundo a capacidade real. | Testar linhas, acentos, seleção, área de transferência, somente leitura, IME e construção sem pai. Documentar lacuna se escrita por COM não for comprovada. |

**Ponto de decisão.** O [seletor de rádio](../../Source/Controls/DAC.Components.Controls.CheckBox.pas#L599) apenas se marca. Resolver o grupo com uma relação real do dono ou estrutura inequívoca. Se ela faltar, registrar o modo como pendente e avaliar uma associação opcional em execução. Não atribuir exclusão mútua a rádios independentes. Para `Memo`, conferir o tipo e os padrões efetivos do proxy antes de escolher qualquer complemento.

### Organização, conteúdo e mensagens

Implementar primeiro o tratamento de [textos gráficos e sobreposições](../../Source/Controls/DAC.Components.Controls.SystemText.pas#L52). Associar a legenda ao controle por referência ou papel explícito. Proximidade entre retângulos não garante o vínculo. O foco do usuário continua seguindo a navegação VCL.

| Caso e classe | Instância do Demo | Implementar | Comprovar antes de avançar |
|---|---|---|---|
| 2.7 [TDACContainer](../../Source/Controls/DAC.Components.Controls.Container.pas#L33) | [SelectionsPanel](../../demo/Demo.Principal.dfm#L875) | Associar título e `Group` quando significativo. Hospedar texto independente sem HWND no ancestral correto. | Conferir “Preferências do pedido”, título próprio e contêiner sem cabeçalho. Não repetir texto ou perder filhos. |
| 2.8 [TDACGridContainer](../../Source/Controls/DAC.Components.Controls.GridContainer.pas#L35) | [OverviewCards](../../demo/Demo.Principal.dfm#L132) | Expor estrutura neutra ou grupo, sem padrões tabulares para o arranjo visual. | Redimensionar e comparar sequência dos cartões, posição e navegação. Nenhuma célula artificial. |
| 2.9 [TDACScrollContainer](../../Source/Controls/DAC.Components.Controls.ScrollContainer.pas#L36) | [viewOrders](../../demo/Demo.Principal.dfm#L1357) | Medir barras nativas e completar `Pane.Scroll` apenas nos eixos suportados. Manter os hooks de compatibilidade. | Conferir limites, rolagem, recorte e `IsOffscreen`. Não duplicar barras nem anunciar `Scroll` na própria barra. |
| 2.10 [TDACSummaryCard](../../Source/Controls/DAC.Components.Controls.SummaryCard.pas#L42) | [Revenue](../../demo/Demo.Principal.dfm#L153) | Organizar título, valor, unidade e rodapé. Expor comando apenas quando existir função efetiva e acesso por teclado. | Comparar `OrderCount`, `Ticket` e cartão com ação preparada no Demo. Leitura única e nenhuma operação em cartão informativo. |
| 2.11 [TDACBadge](../../Source/Controls/DAC.Components.Controls.Badges.pas#L43) | [Badge3](../../demo/Demo.Principal.dfm#L1179) | Separar estado e ação de remoção. Reutilizar `CloseRect` e o fluxo de `OnCloseClick`. | Remover e restaurar pelo Demo. A referência antiga expira. Badge sem fechar não expõe a ação. |
| 2.12 [TDACLoading](../../Source/Controls/DAC.Components.Controls.Loading.pas#L26) | [LoadingSpinner](../../demo/Demo.Principal.dfm#L1218) | Distinguir animação decorativa de progresso indeterminado no dono da operação. | Alternar `LoadingDots`, `LoadingSkeleton` e spinner. Sem porcentagem fabricada, aviso de conclusão indevido ou evento por quadro. |
| 2.13 [TDACStatusBar](../../Source/Controls/DAC.Components.Controls.StatusBar.pas#L20) | [StatusBar](../../demo/Demo.Principal.dfm#L65) | Expor `StatusBar` e partes `Text` para as duas mensagens. | Salvar e alterar o slider. Observar somente a parte que muda, preservando a outra e o foco. |
| 2.14 [TDACToast](../../Source/Controls/DAC.Components.Controls.Feedback.pas#L23) | [demoToast](../../demo/Demo.Principal.dfm#L1304) | Agrupar título e mensagem. Escolher um único mecanismo de anúncio compatível com o sistema. | Confirmar e cancelar pedido. A mensagem correspondente é lida uma vez sem tomar o foco. |
| 2.15 [TDACModalDialog](../../Source/Controls/DAC.Components.Controls.Feedback.pas#L69) | [demoModal](../../demo/Demo.Principal.dfm#L1312) | Expor `Group` enquanto for controle embutido. Distinguir o conteúdo da confirmação de sua janela real. | Testar visibilidade e Esc quando receber a tecla. Não declarar uma segunda janela modal. |
| 2.16 [TDACTooltip](../../Source/Controls/DAC.Components.Controls.Feedback.pas#L76) | [demoTooltip](../../demo/Demo.Principal.dfm#L1332) | Associar `HelpText` a `TipTarget` e `ToolTip` à dica aberta. Encerrar o vínculo quando o alvo desaparecer. | Comparar teclado, mouse e exibição manual. Conferir eventos de abrir e fechar, sem eco nem roubo de foco. |
| 2.17 [TDACBackdrop](../../Source/Controls/DAC.Components.Controls.Backdrop.pas#L16) | [Backdrop](../../demo/Demo.Principal.dfm#L1841) | Manter o serviço e o fundo sem alvo próprio. Validar a `Window` modal de `TConfirmacaoPedido`. | Abrir por `OpenModal`, consultar a janela, bloquear o fundo, acionar `Enviar` e `Cancelar` em percursos separados e restaurar o foco. |

**Saída da etapa 2.** Reexecutar o piloto, validar foco de retorno e anúncios no [fluxo de confirmação](../../demo/Demo.Principal.pas#L479). Testar textos independentes de rótulos, campos sem legenda, dois temas, nível de zoom do Windows e recorte do contêiner. Nenhum novo alvo decorativo na navegação.

## 6. Etapa 3 — janelas auxiliares, datas e paginação

Construir a navegação lógica entre o controle e a janela auxiliar. Uma consulta pelo ponto, pelo foco ou pela árvore deve alcançar o mesmo item. Testar clique fora, perda de foco, fechamento por Esc, reabertura e destruição do dono enquanto houver referências ao popup.

| Caso e classe | Instância do Demo | Implementar | Comprovar antes de avançar |
|---|---|---|---|
| 3.1 [TDACComboBox](../../Source/Controls/DAC.Components.Controls.ComboBox.pas#L34) | [Delivery](../../demo/Demo.Principal.dfm#L893) | Expor `ComboBox.ExpandCollapse`, lista, itens e seleção. Preservar o editor em modo livre. Unir o popup ao dono sem duplicar a seta. | Selecionar Expressa, testar lista longa, Esc, Enter, hover e setas. Testar `csDropDownList` e `csDropDown`. Medir demais estilos aceitos. |
| 3.2 [TDACDateTimePicker](../../Source/Controls/DAC.Components.Controls.DateTimePicker.pas#L39) | [demoPeriodStart](../../demo/Demo.Principal.dfm#L843) | Separar entrada, botão e popup. Em data, `Calendar` com `Grid`, `Table`, seleção, cabeçalhos, dias e comandos. Em hora, grupo de texto e ações. | Testar `demoPeriodEnd`, ano incompleto, espaços vazios, mês, ano, Hoje, Limpar, OK e Esc. Em `DeliveryTime`, validar passos 1, 5 e 15, virada de hora e foco. |
| 3.3 [TDACQuickPeriodPicker](../../Source/Controls/DAC.Components.Controls.QuickPeriodPicker.pas#L21) | [demoQuickPeriod](../../demo/Demo.Principal.dfm#L857) | Usar `Button.ExpandCollapse` na âncora e `Button.Invoke` nas posições para mês ou ano. Preservar validação dos dois destinos. | Repetir abertura, alternar ano e mês, cancelar, escolher ano inteiro e verificar uma confirmação. Referência de janeiro não escolhe ano. |
| 3.4 [TDACPagination](../../Source/Controls/DAC.Components.Controls.Pagination.pas#L22) | [demoPagination](../../demo/Demo.Principal.dfm#L1452) | Dar identidade lógica aos comandos, à página atual e ao combo de tamanho. Expirar referências de posições reaproveitadas. | Percorrer primeira, anterior, número, próxima e última. Trocar tamanho e exigir uma única recarga, inclusive na página incompleta. |

### Divergências a resolver antes do aceite

- O [combo modifica a seleção nas setas](../../Source/Controls/DAC.Components.Controls.ComboBox.pas#L739). Esc fecha e não desfaz automaticamente esse efeito. A verificação precisa distinguir fechamento sem alteração, alteração já notificada e simples destaque temporário.
- O [desenho da hora](../../Source/Controls/DAC.Components.Controls.DateTimePickerPopup.pas#L262) mostra um minuto, mas o [passo configurável](../../Source/Controls/DAC.Components.Controls.DateTimePickerPopup.pas#L535) tem [padrão cinco](../../Source/DesignSystem/DAC.Components.DesignSystem.ControlTokens.pas#L1456). Em alteração isolada, derivar o texto visível e acessível do passo real. Preservar valor padrão, incremento, máscara, comportamento de confirmação e eventos. Conferir o espaço da legenda em todos os PPIs testados.
- Em períodos e paginação, distinguir posição física de função. O mesmo botão interno pode representar outro mês, outro ano ou outra página depois de uma alteração. Revalidar o destino antes de executar um comando pendente.

**Saída da etapa 3.** Um caminho de descoberta por função, nenhuma ação em popup fechado, foco restaurado, campos manuais intactos e uma única alteração de negócio por escolha.

## 7. Etapa 4 — árvores e origem de dados

Implementar primeiro o modelo hierárquico sem dados vinculados. Separar identidade do nó, ordem visível e estado de expansão. Somente depois ligar as operações ao conjunto de dados. Reutilizar a lógica de árvore sem copiar decisões de escrita de uma classe para a outra.

| Caso e classe | Instância do Demo | Implementar | Comprovar antes de avançar |
|---|---|---|---|
| 4.1 [TDACTreeView](../../Source/Controls/DAC.Components.Controls.TreeView.pas#L38) | [ManualTree](../../demo/Demo.Principal.dfm#L1516) | Expor `Tree`, `TreeItem`, `ExpandCollapse`, seleção, rolagem e caixa quando habilitada. Usar o modelo e o hit test existentes. | Testar raiz, ramo, folha, busca, teclado, expansão, marcação distinta da seleção e remoção do nó referenciado. |
| 4.2 [TDACDBTreeView](../../Source/Controls/DAC.Components.Controls.DBTreeView.pas#L18) | [BoundTree](../../demo/Demo.Principal.dfm#L1528) | Aplicar o adaptador hierárquico à revisão materializada. Distinguir marca local, `CheckField` e `CheckableField`. | Consulta mantém o registro. Testar alteração autorizada, campo bloqueado, nó não marcável, edição, recarga, troca da fonte e destruição. |

### Dados locais para árvores e grade

Os [dados do Demo](../../demo/Demo.Dados.pas#L37) têm 82 pedidos paginados, e as [categorias](../../demo/Demo.Dados.pas#L69) usam identificador, pai e nome. Para testar marcação vinculada, preparar no modo de diagnóstico conjuntos temporários em memória com campos booleanos de marcação e permissão. Não mudar a estrutura da galeria em uso normal.

1. Salvar fonte, opção de seleção, posição, estado, filtros e callbacks existentes. Conectar os dados temporários na própria instância oficial.
2. Medir contadores de navegação, validação, escrita, publicação e recarga. Comparar antes e depois de enumerar a árvore, ler foco e consultar seleção. Conferir também o estado de edição e os valores fora do registro corrente.
3. Permitir a ação explícita prevista. Repetir com registro bloqueado, campo somente leitura, erro de gravação e troca da revisão durante o callback. Exigir efeito coerente ou falha sem falso sucesso.
4. Remover assinaturas, restaurar a fonte e opções originais e liberar os dados temporários, mesmo se o teste falhar.

**Saída da etapa 4.** Navegar e consultar não têm o mesmo efeito. Só uma ação de navegação solicitada pode mudar a posição. Só uma operação de marcação permitida pode alterar o campo.

## 8. Etapa 5 — grade de dados

A grade depende da paginação e do controle de referências e revisões exercitado nas árvores. Implementar a parte de leitura e provar sua ausência de efeitos antes de acrescentar operações de escrita ou comandos de linha.

| Caso e classe | Instância do Demo | Implementar | Comprovar antes de avançar |
|---|---|---|---|
| 5.1 [TDACDBGrid](../../Source/Controls/DAC.Components.Controls.DBGrid.pas#L41) | [demoDBGrid](../../demo/Demo.Principal.dfm#L1387) | Expor `DataGrid`, linhas, células e cabeçalhos. Implementar `Grid`, `Table`, `GridItem`, `TableItem` e comandos válidos da região. | Conferir célula vazia, ordem visual, rolagem, ordenação, filtro, paginação, ação “ver”, seleção booleana e escrita negada. Sem edição genérica. |

### Ordem interna da grade

1. **Representar a página.** Manter uma cópia coerente de leitura com colunas visíveis, chaves opacas, valores formatados permitidos e versão da página. A [preparação de linhas atual](../../Source/Controls/DAC.Components.Controls.DBGrid.pas#L974) altera temporariamente `ActiveRecord`. Não a chamar num getter UIA. Proibir `Locate`, `First`, `Next`, `Edit`, `Post` e recarga implícita na consulta.
2. **Relacionar célula e cabeçalho.** Para cada linha e coluna da página anunciada, `GetItem` deve encontrar o mesmo elemento que a navegação, inclusive em célula vazia. Relacionar `HeaderItem` a cada coluna, expor ordenação e redimensionamento apenas quando permitidos e conferir `DisplayCellRect` e `ActionRect`.
3. **Definir o alcance.** Manter página carregada, buffer e região visível como conceitos distintos. Se uma linha válida não estiver materializada, implementar descoberta e realização sob demanda quando a fonte permitir. Provar os itens fora da tela por rolagem. Se não houver acesso seguro, registrar cobertura parcial e impedir aprovação integral da grade.
4. **Separar foco, seleção e gravação.** [UpdateNativeOptions](../../Source/Controls/DAC.Components.Controls.DBGrid.pas#L2347) configura leitura das células. Já o [controlador de marcação](../../Source/Controls/DAC.Components.Controls.DBGrid.SelectionController.pas#L134) pode editar e gravar o booleano. Testar seleção unitária, todas, parcial e permissão negada, sem confundir o indicador com uma célula editável.
5. **Executar pelo contexto correto.** Revalidar o pedido e a revisão na [ação da linha](../../demo/Demo.Principal.pas#L511). Após reordenar, filtrar ou paginar, recusar referência expirada, ainda que o novo registro ocupe a mesma posição. Conferir o pedido mostrado na barra de estado contra o destino esperado.

**Saída da etapa 5.** Cobertura demonstrada da página anunciada, inclusive a última página incompleta. Nenhuma alteração por leitura, nenhuma ação transferida a outro pedido e nenhuma perda do estado de edição da fonte.

## 9. Etapa 6 — gráficos e relatórios

Reaproveitar o contrato de fragmentos, a identificação por revisão e a notificação de mudanças relevantes. O acesso ao conteúdo não pode repintar a tela, consultar o conjunto de dados, acionar o motor interativo ou depender da posição do mouse.

| Caso e classe | Instância do Demo | Implementar | Comprovar antes de avançar |
|---|---|---|---|
| 6.1 [TDACChart](../../Source/Controls/DAC.Components.Controls.Charts.pas#L32) | [demoBarChart](../../demo/Demo.Principal.dfm#L1617) | Expor resumo e séries. Separar comandos da legenda, visibilidade, seleção de pontos e ação específica. Criar navegação de teclado para alvos operáveis sem alterar atalhos atuais. | Percorrer os seis gráficos, seleção simples e múltipla, legenda paginada, `OnPointClick`, atualização de tema e destruição de pontos antigos. |
| 6.2 [TDACStatusTimelineChart](../../Source/Controls/DAC.Components.Controls.StatusTimelineChart.pas#L64) | [demoStatusTimeline](../../demo/Demo.Principal.dfm#L1717) | Organizar estado atual, intervalo e segmentos por tempo com texto independente da cor. | Conferir ordem, estado, transição, lacuna e conjunto vazio. Não atribuir seleção a texto informativo. |
| 6.3 [TDACReportViewer](../../Source/Controls/DAC.Components.Controls.ReportViewer.pas#L20) | [demoReportViewer](../../demo/Demo.Principal.dfm#L1786) | Extrair o modelo da prévia para desenho e leitura. Expor página em `Pane` com `Text`. Preservar os botões externos. | Testar ordem, texto, mudança de índice e percentual. Não prometer paginação real, transformação ou `Document` sem conteúdo e intervalos comprovados. |

### Entregas independentes

- Para gráficos, usar o estado do [motor de interação](../../Source/Skia/DAC.Components.Charts.Engine.pas#L1014). Expor separadamente a visibilidade da legenda, o conjunto selecionado e o comando do ponto. Se a seleção e a ação ainda forem inseparáveis, resolver essa relação sem duplicar o evento comercial. Validar o uso por teclado, além da operação COM.
- Na linha temporal, manter ordem e descrição do período mesmo sem legenda ou com o marcador desativado. Nunca deduzir estado apenas da cor.
- Na [prévia de relatório](../../Source/Controls/DAC.Components.Controls.ReportViewer.pas#L131), verificar a representação da página além dos indicadores de índice e zoom. A entrega cobre a leitura estruturada da prévia e as ações existentes. Um tipo `Document` só cabe se houver suporte real a texto, intervalos, busca e retângulos. Não introduzir um novo motor de relatórios para mudar a classificação UIA.

**Saída da etapa 6.** Todos os 32 componentes possuem um caso associado. Nenhum gráfico depende apenas de cores ou de hover para comunicar informação essencial. Cada ação acessível corresponde a uma operação comprovada da tela.

## 10. Etapa 7 — homologação e liberação

### Roteiro cumulativo

| Ordem | Procedimento exclusivo do Demo | Critério de aceite |
|---|---|---|
| 1. Compilar | Usar `./tools/build-oficial.ps1 -Validar` para recompilar os pacotes oficiais e o Demo em Debug e Release Win32. Executar cada configuração separadamente no próprio destino oficial. | Compilação bem-sucedida e regressão Skia aprovada. Nenhum cliente de teste nas bibliotecas e nenhum executável auxiliar. |
| 2. Comparar | Reabrir o mesmo `Demo.exe` para cada modalidade. Registrar integração desligada, ligada sem cliente, consulta sob demanda e cliente inscrito em eventos. | A linha de base coincide com os contratos preservados. O modo habilitado responde aos tipos, relações, padrões e eventos de cada caso. |
| 3. Percorrer | Visão geral, Botões, Campos, Datas e seleção, Contêineres e abas, Indicadores, Mensagens, Grade de dados, Árvores, Gráficos e Relatórios. | Cobrir raízes e filhos em Raw, Control e Content, com descoberta por ancestral, ID, foco e ponto. Ausência de um alvo oculto esperado não é defeito. |
| 4. Variar | Repetir nos temas claro e escuro. Em Release, conferir também `-janela-nativa` e `-janela-sistema`. Verificar 96, 120, 144 e 192 PPI, redimensionamento, recorte e troca de monitor quando disponíveis. | Tela, ponto clicável e retângulo físico correspondem. No modo DAC a [barra superior pode estar oculta](../../demo/Demo.Principal.pas#L309). Usar Ctrl+Shift+T e conferir a identidade depois da [recarga dos gráficos](../../demo/Demo.Principal.pas#L368). |
| 5. Conferir uso | Na mesma galeria, operar com mouse e teclado reais, IME e Narrador do Windows. Fazer o percurso de pedido, alterar preferência, consultar árvore, abrir confirmação e retornar. | Usuário identifica alvo, ação, bloqueio, resultado e foco restaurado. Separar evidência humana de chamada COM e de mensagens simuladas. |
| 6. Conferir ciclo de vida | Abrir o DFM do próprio Demo no designer com o pacote oficial. Alternar abas, salvar e reabrir sem gravar mudanças acidentais no repositório. Repetir criação, remoção, fechamento durante callback e recriação do HWND no modo integrado. | Sem erro de pai ausente, perda de dados de DFM, vazamento ou comando após destruição. A simulação de design não substitui a verificação no Delphi. |
| 7. Reverter | Desativar uma família antes de criar as janelas, reiniciar o Demo e repetir suas provas e as dos dependentes. Reativar e executar o conjunto completo. | O caminho herdado volta a funcionar. As famílias mantidas não perdem funções e nenhuma referência da execução anterior é reutilizada. |

O [script oficial](../../tools/build-oficial.ps1#L68) atualmente inicia o modo Skia e confere seu próprio log. Propor um parâmetro separado, por exemplo `-ValidarUIA`, apenas para orquestrar as execuções do mesmo Demo. Preservar `-Validar` e `-Capturar`, conferir o arquivo da execução atual e definir prazo adequado à matriz UIA sem alterar o contrato da validação Skia. O comando novo depende da implementação da etapa 0.

### Evidência mínima por caso

Registrar ID do caso, revisão, build, tema, PPI, modo de janela, classe, instância, alvo, papel esperado e obtido, padrões presentes e ausentes, estado anterior e final, evento, efeito de negócio e duração. Redigir logs a partir de uma lista permitida de atributos. Não armazenar valores de senha, campos ocultos, chaves de negócio ou despejos integrais da árvore com textos privados. Verificar a proteção dos logs também quando o cenário falhar.

| Estado | Condição de uso |
|---|---|
| Aprovado | O caso foi executado e o efeito, as restrições e a regressão passaram. |
| Divergente | Houve papel, operação, evento, foco, custo ou efeito diferente do contrato. |
| Não aplicável | A capacidade não existe naquela variante. Anexar justificativa e verificar a ausência da operação incorreta. |
| Não verificado | O ambiente, a evidência ou a implementação ainda não permitiu concluir. Nunca converter automaticamente em aprovado. |

Medir abertura, mudança de página, consulta por ID, navegação de coleção e ações em repetições frias e aquecidas. Comparar mediana, percentil 95, uso de memória, referências COM e recursos da interface no mesmo ambiente. A proposta inicial para medições repetíveis no Demo inclui 30 ciclos por cenário aquecido e 100 ciclos de abertura e destruição nos casos críticos. Ajustar a quantidade e registrar a tolerância a partir da variabilidade observada na etapa 0, antes de avaliar o piloto.

### Ativação proposta e reversão

1. Durante a implementação, habilitar a integração no Demo por família. Fora dele, conservar o caminho anterior até o aceite da entrega completa. Testar comportamento com a API do sistema indisponível e com o cliente conectado depois da criação.
2. Após a homologação, adotar exposição automática sob demanda nas famílias aprovadas. Evitar configuração obrigatória no DPR ou no DFM. Prever uma opção central e facultativa de retorno à rota anterior, aplicada antes da criação dos controles. A integração desativada não remove provedores nativos do Windows.
3. Registrar no guia da suíte os seletores antigos e novos, funções com e sem suporte, configuração de reversão, necessidade de recompilar e ordem de atualização das bibliotecas. Preservar as alternativas já existentes de pacote combinado ou Runtime e Design. Não carregar BPLs incompatíveis simultaneamente.
4. Se ocorrer vazamento de senha, escrita por leitura, ação em destino incorreto, comando duplicado, bloqueio, perda de foco ou incompatibilidade de DFM, interromper a liberação. Desativar a família e suas dependências afetadas, reproduzir no Demo e repetir todo o conjunto correspondente. Uma família revertida fica pendente, mesmo que a aplicação volte a abrir.

### Condições para encerrar

- [ ] Os 32 componentes estão cobertos pela matriz, com resultado por variante e justificativa para capacidades ausentes. Todos os casos obrigatórios aplicáveis passaram.
- [ ] Os contratos públicos, DFMs, eventos e interações estão preservados. Nenhuma alteração de funcionamento do consumidor foi introduzida para viabilizar a automação.
- [ ] A regressão Skia, o diagnóstico UIA completo e as verificações manuais da galeria foram registrados separadamente. Nenhuma pendência aparece como homologada.
- [ ] Não há leitura de senha, gravação por consulta, comando em alvo expirado, espera circular ou crescimento sustentado de recursos. A comparação de desempenho usa os limites definidos antes da ampliação.
- [ ] Guia de migração e reversão revisado. Recompilação dos consumidores prevista no processo de distribuição, sem usá-los como aplicação de teste.

**Primeira mudança para iniciar a implementação.** Dentro do Demo oficial, registrar o comportamento atual dos cinco casos piloto e preparar o diagnóstico independente com o laço VCL ativo. Só depois mudar a resposta dos controles a `WM_GETOBJECT`.
