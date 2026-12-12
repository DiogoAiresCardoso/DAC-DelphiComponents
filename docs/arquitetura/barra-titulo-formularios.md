# Barra de título da DAC em todos os formulários

**Estudo de arquitetura · 12/12/2026 · Delphi 10.2 Tokyo / VCL / Win32 · proposta para avaliação**

> **Implementação no Demo** — Consulte o [guia do serviço de janelas](janelas-dac.md) para a API, a estratégia adotada, as verificações e os limites atuais. O texto abaixo preserva a proposta original.

## Recomendação

Ativar um serviço de janelas uma única vez no programa. A partir daí, cada formulário elegível recebe a aparência da DAC ao abrir e acompanha as mudanças de tema. A aplicação conserva suas classes de formulário, seus DFMs e seus eventos. A paleta continua com 32 componentes. A proposta não depende de `TFormStyleHook`, de um arquivo de estilo ou de uma classe base comum.

Começar com **moldura, título e botões do próprio Windows**, usando as cores resolvidas pela DAC quando o sistema suportar. Se a identidade visual exigir ícones, altura ou estados de botão exclusivos, a mesma infraestrutura poderá receber uma segunda implementação que desenha a barra. A decisão sobre botões personalizados é independente da descoberta dos formulários.

Há dois riscos que o primeiro experimento precisa medir. A notificação de uma janela pode chegar depois que a barra padrão já apareceu. E a largura mínima de uma tela pode impedir certas disposições de janelas mesmo quando o botão de maximizar funciona.

| Necessidade | Primeira etapa proposta | Quando o desenho próprio entra |
|---|---|---|
| Tema claro e escuro em todas as telas | Um serviço acompanha o modo da aplicação e cada janela | Usa o mesmo serviço e a mesma paleta |
| Fundo, título e contorno | Atributos da janela no Windows 11 compatível | Aparência exata em versões e estados onde os atributos são insuficientes |
| Minimizar, maximizar, restaurar e fechar | Botões nativos, respeitando o que cada tela permite | Ícones, medidas, cores e realce de cada botão passam a ser responsabilidade explícita da DAC |
| Título, fonte e alinhamento | O Windows usa a legenda e a tipografia do sistema | O Windows mede e exibe o texto com a tipografia DAC. O Skia desenha a superfície e os ícones |
| Aplicações que já usam a DAC | Adesão explícita no início do programa. Sem adesão, comportamento atual | Mesma regra, com opção de retornar à moldura nativa por aplicação ou classe |

## O que existe hoje

- O [programa do Demo](../../demo/Demo.dpr#L16) inicializa a VCL, define o tema e cria o formulário principal. O ponto de instalação sugerido fica entre a definição do tema e a primeira chamada a `Application.CreateForm`.
- A [galeria](../../demo/Demo.Principal.dfm#L1) tem uma barra de título do Windows e um [TopBar de 72 px](../../demo/Demo.Principal.dfm#L14) dentro da área cliente. O segundo contém marca, identificação e troca de tema. Esta proposta preserva esse conteúdo e seu alinhamento. Unir as duas faixas seria outra decisão de interface.
- A [confirmação](../../demo/Demo.Confirmacao.dfm#L1) é um `TForm` com `bsDialog`. Ela já recebe o [tema no contêiner principal](../../demo/Demo.Confirmacao.pas#L33). A barra deve seguir o mesmo modo e respeitar os comandos de diálogo.
- O [gerenciador de tema](../../Source/DesignSystem/DAC.Components.DesignSystem.Theme.pas#L121) aceita apenas uma inscrição por proprietário. O [botão da galeria](../../demo/Demo.Principal.pas#L342) já publica a mudança de modo. O serviço de janelas pode ouvir esse único sinal.
- A DAC já observa janelas em [Backdrop.Observer](../../Source/Controls/DAC.Components.Controls.Backdrop.Observer.pas#L80) e aplica um atributo DWM em [Backdrop.Window](../../Source/Controls/DAC.Components.Controls.Backdrop.Window.pas#L100). São referências de integração. A duração de uma máscara modal é diferente da duração do serviço da aplicação.
- Os [dois registros de StyleHook](../../Source/Hooks/DAC.Components.Hooks.Register.pas#L26) atendem à rolagem da grade e do contêiner. A solução de janelas mantém os dois intactos. A [regra do projeto](../../AGENTS.md#independência-dos-estilos-globais) continua valendo.

### Quem recebe a barra

| Janela | Decisão da política central |
|---|---|
| Principal, cadastro, consulta, tela secundária ou modal VCL com título | Incluir automaticamente, mesmo se a tela não contiver controles DAC |
| Diálogo com proprietário, inclusive sobre Backdrop | Incluir. Ter um proprietário é normal para o modal e difere de estar embutido como filho |
| Formulário principal MDI | Considerar somente a moldura externa. Validar o menu e a maximização dos filhos antes de liberar desenho próprio |
| Filho MDI, formulário embutido em painel ou aba, controle com `WS_CHILD` | Preservar a área do hospedeiro. Não criar segunda barra |
| Janela de ferramenta com título | Manter as métricas e os comandos nativos da ferramenta. Começar somente com cores |
| [Calendário e horário](../../Source/Controls/DAC.Components.Controls.DateTimePickerPopup.pas#L98), [período rápido](../../Source/Controls/DAC.Components.Controls.QuickPeriodPickerPopup.pas#L99), [lista do ComboBox](../../Source/Controls/DAC.Components.Controls.ComboBox.pas#L935), [máscara](../../Source/Controls/DAC.Components.Controls.Backdrop.Window.pas#L46) | Excluir. São superfícies sem borda, com função e desenho próprios |
| Designer, janela oculta de `Application`, dicas, diálogos do sistema e janelas de outro processo ou outra thread | Excluir. Uma janela VCL criada pelo próprio aplicativo com `CreateMessageDialog` passa pela mesma verificação dos demais formulários |
| Janela com moldura autoral, estilo externo que assume a área não cliente ou exclusão configurada | Preservar o desenho existente. Oferecer filtro por classe ou predicado na configuração da aplicação |

A regra combina identidade VCL, thread, processo, tipo de janela e presença de moldura. Verificar `TCustomForm`, `HandleAllocated`, correspondência entre objeto e `HWND`, `Parent`, `FormStyle`, `BorderStyle` e estilos efetivos da janela. Não deduzir elegibilidade apenas por nome de classe, proprietário ou legenda preenchida. Reavaliar quando o identificador ou o estilo da janela mudar.

## Organização proposta

Os nomes são sugestões para o estudo. Cada linha descreve um contrato. A primeira etapa precisa apenas dos cinco primeiros módulos.

| Módulo | Entrada e saída | Responsabilidade e limite |
|---|---|---|
| `WindowManager` | Configuração do programa e mudanças de modo → sessões ativas | Instalar, atualizar e encerrar. Ser o único ponto de uso pela aplicação |
| `WindowDiscovery` | Formulários existentes e notificações Win32 → candidatos | Identificar, filtrar e reconciliar janelas na thread da VCL, sem criar handles por consulta |
| `WindowSession` | Janela válida, política e geração → estado por janela | Cuidar do vínculo com o `HWND`, ativação, ciclo de vida, implementação escolhida e liberação |
| `WindowTheme` | Modo DAC, ativação, contraste e preferência da aplicação → paleta resolvida | Permanecer no Design System. Entregar dados prontos sem manipular janelas |
| `WindowDwm` | Paleta opaca e `HWND` → resultado de cada atributo | Adaptar as chamadas do Windows e restaurar apenas as alterações assumidas pela DAC |
| `TitleBarLayout` | Largura, DPI, estado, direção, ícone e ações disponíveis → retângulos | Núcleo independente de VCL. Compartilhar geometria entre pintura e identificação dos cliques |
| `TitleBarPainter` | Layout e aparência → fundo, bordas e ícones | Usar o motor Skia existente. Receber o canvas emprestado. O adaptador de texto Windows recebe o mesmo retângulo do título |
| `WindowFrame` | Mensagens da janela, geometria e comandos → apresentação e interação | Implementar a moldura própria somente após os testes de compatibilidade. Encaminhar mensagens e preservar os contratos da VCL |

```mermaid
flowchart TD
    A["Inicialização da aplicação"] --> B["WindowManager"]
    C["TDACThemeManager"] --> D["WindowTheme"]
    D --> B
    E["WindowDiscovery"] --> B
    B --> F["WindowSession por janela"]
    F --> G{"Política e suporte"}
    G --> H["Windows padrão"]
    G --> I["WindowDwm com cores DAC"]
    G --> J["WindowFrame opcional"]
    J --> K["TitleBarLayout"]
    K --> L["Skia para formas e ícones"]
    K --> M["Windows para o texto"]
    K --> N["Regiões de interação"]
```

A implementação futura pode agrupar os adaptadores em `Source/Windowing`, mantendo o resolvedor em `Source/DesignSystem`, a geometria em `Source/Core` e os painters em `Source/Skia`. Se criar a pasta, incluir seu caminho no [Demo](../../demo/Demo.dproj#L50), no projeto combinado e no [build oficial](../../tools/build-oficial.ps1). Declarar as units no [runtime](../../Package/DACSkiaComponentsRuntime.dpk#L39) e no [pacote combinado](../../Package/DACSkiaComponents.dpk#L41). Manter a instalação fora do registro da paleta e do carregamento automático das BPLs.

### Como uma aplicação usaria o serviço

Exemplo de integração no DPR. O [programa do Demo](../../demo/Demo.dpr) mostra também a escolha de modo.

```pascal
Application.Initialize;
Application.MainFormOnTaskbar := True;
TDACThemeManager.SetApplicationMode(dtmLight);
TDACWindowManager.Install;
try
  Application.CreateForm(TForm1, Form1);
  Application.Run;
finally
  TDACWindowManager.Uninstall;
end;
```

Em uma aplicação que já escolhe o tema, conservar a escolha existente. No Demo, o bloco protegido deve incluir também o caminho de `-validar-skia`. Instalação e desligamento serão idempotentes, na thread principal. Uma falha parcial desfaz os vínculos já feitos. O programa continua com o comportamento do Windows. Evitar que uma DLL ou BPL instale uma segunda cópia do serviço no mesmo processo.

## Descoberta e vida útil das janelas

### Evidência no Delphi instalado

A inspeção usou os fontes de `Studio/19.0/source` da instalação local. Os números de linha referem-se a essa versão.

| Local | O que determina para o desenho da solução |
|---|---|
| `vcl/Vcl.Forms.pas`, linhas 3714, 3768 e 8381–8399 | A VCL inclui e remove formulários de `Screen.CustomForms`. O registro pode existir antes de haver janela. Não há evento público de inclusão nesses métodos |
| `vcl/Vcl.Forms.pas`, linhas 8372, 9824 e 10079 | A mudança de formulário ativo é tardia, o evento de início modal depende do nível de modal e `HookMainWindow` trata mensagens da janela de `Application`. Nenhum cobre sozinho todas as criações e recriações |
| `vcl/Vcl.Controls.pas`, linhas 3518–3533, 3595–3609 e 9775 | A VCL associa o objeto ao identificador durante a criação. `FindControl` permite conferir essa associação. A mesma instância pode recriar a janela |
| `vcl/Vcl.Forms.pas`, linhas 6283, 6446, 6480, 6647, 6763, 6803 e 7076 | A VCL já trata arraste, fechamento, comandos, limites, geometria e DPI. A integração deve respeitar esses caminhos |
| `rtl/win/Winapi.DwmApi.pas`, linhas 386, 419 e 445, e `Winapi.CommCtrl.pas`, linhas 10254–10271 | Tokyo expõe as funções DWM e de subclassificação. Faltam nomes de atributos recentes de cor. Isolar as constantes documentadas no adaptador de compatibilidade |

### Estratégia a experimentar primeiro

1. Na instalação, examinar `Screen.CustomForms` e vincular somente formulários elegíveis com janela já criada. Uma leitura de `Handle` sem verificar `HandleAllocated` pode antecipar a criação da janela.
2. Observar criação e exibição de janelas do próprio processo e da thread principal, seguindo o padrão do [observador do Backdrop](../../Source/Controls/DAC.Components.Controls.Backdrop.Observer.pas#L49). Filtrar `OBJID_WINDOW` e `CHILDID_SELF`. Usar a identificação do evento para agendar uma reconciliação curta e agrupada. Não percorrer todas as telas a cada mensagem de mouse.
3. Na reconciliação, validar novamente o identificador e o objeto, pular formulários em destruição, adiar os que ainda carregam o DFM e verificar se a sessão já existe. A criação e a exibição podem apontar para a mesma janela. Não guardar um ponteiro de formulário vindo de uma notificação atrasada.
4. Para cada janela acompanhada, associar uma sessão com identificador de geração. Um vínculo local com [SetWindowSubclass](https://learn.microsoft.com/en-us/windows/win32/api/commctrl/nf-commctrl-setwindowsubclass) pode observar ativação, mudança de estilo e destruição. Usar `DefSubclassProc` ao delegar e [RemoveWindowSubclass](https://learn.microsoft.com/en-us/windows/win32/api/commctrl/nf-commctrl-removewindowsubclass) ao desligar. A API exige a mesma thread e não administra a vida útil da sessão.
5. Ao receber `WM_NCDESTROY`, marcar a sessão como encerrada, retirar o vínculo e encaminhar a mensagem uma vez. Invalidar tarefas da geração antiga. Adiar a destruição do estado até o retorno de eventuais chamadas aninhadas. Uma janela recriada começa outra sessão mesmo que o endereço do formulário permaneça igual.
6. Na troca de tema, obter a paleta atual e atualizar somente janelas ainda válidas. Usar uma identidade privada para a inscrição em `TDACThemeManager`, preservando os ouvintes existentes de `Application` e dos formulários. A API atual pede um proprietário `TComponent`. Uma instância privada da classe base pode servir de chave de duração do serviço, sem definir uma nova classe visual ou registrar nada na paleta.
7. Ao desligar, bloquear novas notificações, retirar a inscrição de tema e os observadores, restaurar as janelas ainda vivas e liberar os vínculos antes de descarregar qualquer pacote. Isolar exceções dentro dos callbacks Win32. Em caso de falha, registrar operação, identificação da janela, resultado e motivo de retorno ao padrão.

Esse caminho usa um **observador Win32 limitado ao processo e à thread da aplicação**. É uma integração distinta de `TStyleHook`. Não substitui `Screen.OnActiveFormChange`, `Application.OnMessage`, `OnShow`, `OnCloseQuery` ou o `WindowProc` declarado por cada consumidor.

### Risco do primeiro quadro

[SetWinEventHook](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-setwineventhook) com `WINEVENT_OUTOFCONTEXT` entrega notificações de forma assíncrona e admite reentrada. [Criação e exibição](https://learn.microsoft.com/en-us/windows/win32/winauto/event-constants) são sinais para descobrir uma janela. Por si sós, esses eventos não asseguram que o título já terá a cor correta na primeira imagem visível.

**Experimento decisivo.** No Demo, registrar o instante de criação, descoberta, aplicação dos atributos, exibição e primeira pintura observável. Comparar com uma captura temporal da moldura. Para a tela principal, conciliar novamente após `CreateForm` e antes de `Run`, sem forçar o identificador. Repetir com a confirmação criada sob demanda, inclusive aninhada e com a janela recriada.

Se houver uma faixa clara momentânea, avaliar uma alternativa de descoberta síncrona limitada à thread da interface, usando [WH_CALLWNDPROCRET](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-setwindowshookexw) após `WM_CREATE` bem-sucedido. Verificar o vínculo VCL e o estado de carregamento antes de agir. Essa opção observa muito mais mensagens e precisa de medição de custo e reentrada. Não mantê-la junto com o observador assíncrono por padrão. O estudo não considera comprovado o tratamento anterior ao primeiro quadro.

## Duas formas de apresentar a barra

### 1. Moldura nativa com as cores da DAC

O Desktop Window Manager (DWM) do Windows 11, a partir da compilação 22000, documenta os [atributos de cor da janela](https://learn.microsoft.com/en-us/windows/win32/api/dwmapi/ne-dwmapi-dwmwindowattribute). A chamada a [DwmSetWindowAttribute](https://learn.microsoft.com/en-us/windows/win32/api/dwmapi/nf-dwmapi-dwmsetwindowattribute) é individual por janela. A decisão de cobrir todas as telas pertence ao serviço.

| Atributo | Fonte proposta no [Design System](../../Source/DesignSystem/DAC.Components.DesignSystem.ControlTokens.pas#L920) | Observação |
|---|---|---|
| `DWMWA_CAPTION_COLOR` | `ContainerHeaderBackground` ou `ContainerSuiteBackground` | Escolher uma cor sólida que se distinga da superfície interna |
| `DWMWA_TEXT_COLOR` | `ContainerTitle` ou `SystemTextPrimary` | Verificar contraste no título ativo e inativo |
| `DWMWA_BORDER_COLOR` | `ContainerSuiteBorder` | Atualizar a borda se a aparência variar com a ativação |

Usar [TDACComponentColors.ToVclColor](../../Source/DesignSystem/DAC.Components.DesignSystem.ColorTokens.pas#L653) na fronteira. Converter para `COLORREF` com canais corretos. Compor eventual transparência sobre o fundo antes da conversão. Verificar o `HRESULT` de cada operação. Tratar texto e fundo como par para evitar um título ilegível se apenas uma das operações funcionar.

- **Compatibilidade.** Se o suporte faltar, manter a moldura original. No Windows 10, essa primeira etapa preserva os botões e cores que o sistema oferece. A aparência idêntica entre versões exigirá avaliar a segunda etapa.
- **Reversão.** Se a aplicação já administra atributos da moldura, excluí-la por política ou aceitar valores de restauração informados pelo hospedeiro. Não pressupor leitura de todos os atributos de escrita. Para atributos originalmente nativos assumidos pelo serviço, restaurar `DWMWA_COLOR_DEFAULT`. Não alterar a política de cantos do Backdrop.
- **Acessibilidade.** Verificar [alto contraste](https://learn.microsoft.com/en-us/windows/win32/winauto/high-contrast-parameter) ao instalar e ao mudar configurações ou cores do sistema. Nessa condição, devolver a aparência ao Windows e reavaliar quando a condição terminar. Reaproveitar o padrão da [rolagem da DAC](../../Source/Skia/DAC.Components.Skia.ScrollBarRenderer.pas#L199), evitando dependência do pintor de barras.
- **Limite.** Nesse modo o Windows controla o desenho dos botões, inclusive realce, símbolo e área de interação. Os atributos de cor não oferecem uma paleta separada por botão ou a escolha de fonte do título.

### 2. Moldura própria com botões desenhados pela DAC

Esta etapa atende ao objetivo de personalizar também os ícones e as respostas de cada botão. Reutiliza descoberta, sessões e tema. O trabalho novo é manter o comportamento que o Windows entregava com a moldura.

- **Área cliente.** Projetar o uso de [WM_NCCALCSIZE](https://learn.microsoft.com/en-us/windows/win32/winmsg/wm-nccalcsize) e da [moldura personalizada](https://learn.microsoft.com/en-us/windows/win32/dwm/customframe) sem alterar as medidas dos DFMs. Uma barra desenhada sobre o conteúdo pode cobrir o `TopBar` alinhado ao topo. Medir o retângulo útil antes e depois. Se o protótipo exigir reposicionar controles ou perder área útil, conservar a solução nativa e rever a estratégia. Preservar borda de redimensionamento, cantos, menu, sombra e área de trabalho ao maximizar.
- **Geometria.** Resolver em uma passagem bordas, ícone, legenda, região de arraste e botões. Reservar primeiro as ações disponíveis, depois truncar o título com reticências no Windows. Pintura e [WM_NCHITTEST](https://learn.microsoft.com/en-us/windows/win32/inputdev/wm-nchittest) usam os mesmos limites. Tratar coordenadas de tela com sinal, monitores à esquerda e direção de leitura invertida.
- **Propriedade da região.** Cada região tem um único responsável. Se algum botão continuar nativo, encaminhar primeiro a [DwmDefWindowProc](https://learn.microsoft.com/en-us/windows/win32/api/dwmapi/nf-dwmapi-dwmdefwindowproc) os testes da moldura gerenciada pelo DWM e tratar a saída do mouse. Se os botões forem próprios, impedir que o sistema desenhe ou execute a mesma ação duas vezes. Evitar repintar por cima de uma barra já composta.
- **Comandos.** Respeitar `BorderIcons`, `BorderStyle`, estado da janela e habilitação no menu do sistema. Expor minimizar, maximizar ou restaurar e fechar apenas quando permitidos. Manter duplo clique, arraste, Alt+Espaço, Alt+F4, clique direito e cancelamento da captura. Delegar à rota normal de [WM_SYSCOMMAND](https://learn.microsoft.com/en-us/windows/win32/menurc/wm-syscommand) uma única vez. Preservar `OnCloseQuery`, `OnClose`, `ModalResult` e as regras da janela principal.
- **Encaixe.** Para o botão de maximizar ou restaurar, o Windows 11 espera `HTMAXBUTTON`. A [orientação da Microsoft para Snap Layouts](https://learn.microsoft.com/en-us/windows/apps/desktop/modernize/ui/apply-snap-layout-menu) também recomenda largura mínima de até 500 pixels efetivos para ampla cobertura. A galeria tem [MinWidth de 820](../../demo/Demo.Principal.dfm#L8). Testar separadamente a abertura do menu e o encaixe em zonas de tamanhos diferentes. Preservar a largura mínima existente.
- **DPI.** O Demo usa `Scaled = False` nos dois formulários. O manifesto incorporado ao Release examinado contém Common Controls 6 e não declara consciência de DPI. Conferir o contexto efetivo em execução. Não trocar o modo de DPI do processo pela biblioteca. Usar [GetDpiForWindow](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-getdpiforwindow) quando disponível e compatibilizar [coordenadas virtualizadas](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-getwindowrect) com as medidas do destino. Em [WM_DPICHANGED](https://learn.microsoft.com/en-us/windows/win32/hidpi/wm-dpichanged), a VCL e a sessão devem ter um único responsável pelo redimensionamento.
- **Acessibilidade.** Botões desenhados precisam de nome, ação, estado habilitado e invocação por teclado e tecnologia assistiva. Se a representação nativa for perdida, avaliar o [provedor de UI Automation](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-serversideprovider). Só liberar desenho próprio depois de validar leitura e invocação. Em alto contraste, priorizar a moldura do sistema.

## Sequência de implementação e aceite

Todas as verificações futuras ficam dentro de [demo/Demo.dproj](../../demo/Demo.dproj) e do seu [módulo de validação](../../demo/Demo.ValidacaoSkia.pas#L1078). Nenhum aplicativo auxiliar é necessário. As entregas são incrementais e cada uma pode voltar à anterior por configuração.

| Ordem | Resultado verificável | Critério para prosseguir |
|---|---|---|
| 1. Observar sem pintar | Inventário com classe, motivo de inclusão ou exclusão, geração, ordem das mensagens e custo da descoberta | Uma sessão por janela elegível. Zero alterações visuais e nenhum handle criado apenas para inspeção |
| 2. Aplicar cores nativas | Galeria e confirmação seguem o modo da DAC. Uma opção no Demo permite comparar com o serviço desligado | Nenhuma mudança na área cliente. Título legível nos dois temas. Avaliação do primeiro quadro concluída. Falha simulada de atributo restaura o par de cores |
| 3. Validar ciclo de vida | Abrir, fechar, alternar tema, minimizar, restaurar, ocultar, mostrar, recriar identificador e desligar o serviço duas vezes | Sem inscrições duplicadas, callbacks tardios sobre objetos destruídos ou recursos retidos. Volta ao estado anterior ao desligar |
| 4. Prototipar botões próprios se necessários | Mesma infraestrutura com layout e pintura da barra sob opção experimental | Equivalência de comandos, área útil, Snap, teclado, alto contraste e acessibilidade. Se faltar uma delas, manter a apresentação nativa |
| 5. Integrar nos builds oficiais | Pacotes combinado, runtime e design e o Demo em Debug e Release Win32 | Preservar contratos públicos, leitura dos DFMs e comportamento quando o serviço está desligado. A instalação do pacote na IDE não pode ativá-lo |

### Casos do Demo que distinguem sucesso de falha

- **Janela principal.** Abrir com modo claro e escuro desde o início, trocar o tema com a janela ativa e inativa e conferir literalmente a legenda do formulário. Comparar `ClientRect`, posição de `TopBar`, abas, rodapé e tamanhos mínimos com o serviço desligado.
- **Confirmação e Backdrop.** Usar o [fluxo da galeria](../../demo/Demo.Principal.pas#L427) e a [validação de modal](../../demo/Demo.ValidacaoSkia.pas#L672). A confirmação acompanha a paleta, a máscara continua sem título e o foco volta ao proprietário. Verificar cancelamento, aceite e bloqueio de fechamento por `OnCloseQuery`.
- **Exclusões.** Abrir o [calendário](../../demo/Demo.ValidacaoSkia.pas#L626), horário, período rápido e lista do ComboBox. Seus identificadores devem aparecer como excluídos e manter geometria, foco e descarte originais.
- **Mudanças de janela.** Recriar o identificador da confirmação, fechar durante uma atualização pendente, reabrir e alternar o tema. Verificar que atualizações da sessão antiga são descartadas e o vínculo anterior foi removido.
- **Recursos e desempenho.** Estender [CheckResources](../../demo/Demo.ValidacaoSkia.pas#L1048) com ciclos de abertura e fechamento. Registrar número de sessões, atualizações por troca de tema, contagens GDI e USER, tempo de abertura e custo da descoberta em repouso. Comparar com o mesmo Demo sem o serviço, após aquecimento.
- **Matriz manual.** Conferir 96, 120, 144 e 192 DPI quando disponíveis, dois monitores, maximização, retorno ao tamanho anterior, contraste elevado e leitura dos botões. Registrar separadamente o que foi executado e o que depende de outra versão do Windows ou de equipamento adicional.

**Lacuna das evidências atuais.** [CapturePage](../../demo/Demo.ValidacaoSkia.pas#L461) usa `GetDC` e as dimensões do cliente. As 22 capturas por configuração da galeria deixam a moldura de fora. Conservar essas imagens para detectar regressão do conteúdo e acrescentar uma evidência da janela inteira já composta, incluindo título e botões. Uma captura estática após a abertura não demonstra ausência de cintilação. Verificar a sequência da abertura separadamente, sem capturar outras aplicações.

## Limites deste estudo

Foi feita inspeção dos fontes locais da DAC e do Tokyo, do manifesto já incorporado ao Demo Release e da documentação oficial vinculada ao longo do texto. As [premissas do motor](../../.agents/PREMISSAS_MOTOR_RENDERIZACAO_SKIA.md#14-integração-vcl-e-stylehook) e a [migração anterior](migracao-skia.md#independência-de-estilos-vcl) orientam a divisão de responsabilidades.

Não houve implementação, recompilação ou execução de protótipo nesta etapa. A cobertura anterior do Demo não comprova o funcionamento da futura barra. A primeira entrega recomendada é o inventário de janelas no próprio Demo, seguido da coloração nativa com desligamento central. A personalização completa dos botões depende das medições de comportamento e compatibilidade acima.
