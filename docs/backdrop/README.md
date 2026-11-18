# TDACBackdrop

Componente não visual da paleta **DAC Skia** para escurecer a origem de um
diálogo VCL. A nomenclatura acompanha a suíte: `TDACBackdrop`,
`TDACBackdropRequest`, `IDACBackdropSession` e units
`DAC.Components.Controls.Backdrop.*`.

O efeito padrão é preto com opacidade **82/255**, aproximadamente 32%. Somente
a janela da máscara recebe transparência. O diálogo, seus controles e a tela
de origem conservam cores, estilos e transparência próprios.

## Uso em um formulário existente

Adicione `TDACBackdrop` ao formulário pelo designer ou crie-o com
`TDACBackdrop.Create(Self)`. Não é necessário mudar a classe base dos formulários.

```pascal
uses
  DAC.Components.Controls.Backdrop,
  DAC.Components.Controls.Backdrop.Types;

procedure TFrmPrincipal.Editar;
var
  LRequest: TDACBackdropRequest;
  LDialog: TFrmEdicao;
begin
  LRequest := Backdrop.CreateRequest(Self, Self);
  LRequest.Placement := dbpCenterTarget;
  LDialog := TFrmEdicao.Create(Self);
  try
    if Backdrop.ShowModalWithBackdrop(LDialog, LRequest) = mrOk then
      AtualizarConsulta;
  finally
    LDialog.Free;
  end;
end;
```

O chamador cria e libera o diálogo. Nesse padrão, seu `OnClose` deve manter
`caHide`; não combine `caFree` com o `Free` do `finally`. O backdrop nunca chama
`Free` no diálogo. A regra de negócio permanece no chamador.

## Configuração

| Propriedade | Padrão | Comportamento |
|---|---|---|
| `Enabled` | `True` | Afeta novas sessões. Desabilitado, `ShowModalWithBackdrop` ainda executa `ShowModal` normalmente. |
| `Color` | `clBlack` | Cor uniforme da máscara. Aceita `TColor`. |
| `Opacity` | `82` | Única representação de opacidade, de 0 a 255. Percentual = `Opacity * 100 / 255`. |
| `Coverage` | `dbcClient` | Área cliente ou retângulo da janela (`dbcWindow`). |
| `Placement` | `dbpPreserve` | Preservar política original de posição, centralizar no alvo ou na hospedeira. |

`CreateRequest(HostWindow, TargetControl)` inicializa **todos** os campos. Quando
`TargetControl` é omitido, usa o formulário informado. A fábrica resolve a
janela superior real para formulários embutidos e MDI. Não usa implicitamente
`Screen.ActiveForm` ou `Application.MainForm` para escolher o contexto.

A requisição é copiada na abertura. Alterar as propriedades do componente ou o
record original não muda sessões existentes. `Opacity = 0` é visualmente
transparente; a modalidade continua pertencendo ao `ShowModal`.

## Mensagens

Para mensagens VCL criadas com `CreateMessageDialog`, o helper cria e libera
somente o formulário que ele próprio criou:

```pascal
LResult := Backdrop.MessageDialog('Deseja excluir este registro?',
  mtConfirmation, [mbYes, mbNo], Backdrop.CreateRequest(Self, Self));
if LResult = mrYes then
  ExcluirRegistro;
```

Também é possível criar a mensagem explicitamente e passar seu `TForm` para
`ShowModalWithBackdrop`. Um aviso personalizado segue exatamente o exemplo de
`TFrmEdicao`, com seus próprios controles e botões. `MessageBox` e `TaskDialog`
nativos não são interceptados nem adaptados nesta entrega.

## Modais encadeados

Dentro do primeiro diálogo, use **esse diálogo** como origem da próxima abertura:

```pascal
LRequest := Backdrop.CreateRequest(Self, Self);
LRequest.Opacity := 60;
LChild := TFrmDetalhes.Create(Self);
try
  Backdrop.ShowModalWithBackdrop(LChild, LRequest);
finally
  LChild.Free;
end;
```

A confirmação aberta por `TFrmDetalhes` usa `TFrmDetalhes` como origem, podendo
usar opacidade 51. O primeiro nível pode continuar em 82. São opções de cada
abertura, sem regras globais por profundidade. O botão que abre outro diálogo
deve manter o resultado modal do formulário atual em `mrNone`.

Cada sessão tem sua própria máscara. A ligação com a anterior é explícita:
a janela hospedeira da nova sessão corresponde ao diálogo de uma sessão ativa.
Isso também funciona entre instâncias diferentes de `TDACBackdrop`.

## Sessão manual

`BeginBackdrop` aceita `AForeground = nil` para uso exclusivamente visual:

```pascal
var
  LSession: IDACBackdropSession;
begin
  LSession := Backdrop.BeginBackdrop(nil,
    Backdrop.CreateRequest(Self, pnlResultados));
  try
    ExecutarOperacaoSincronaCurta;
  finally
    LSession.Close;
  end;
end;
```

Uma sessão mantida em um campo de interface pode permanecer ativa durante
operações assíncronas, sendo encerrada no callback da interface. A aplicação
precisa continuar processando mensagens para pintar e sincronizar janelas.
Criar a máscara **não estabelece modalidade de teclado** nem substitui políticas
de entrada para carregamentos. Não execute trabalho demorado na thread da UI.

Se um formulário em primeiro plano for informado a `BeginBackdrop`, ele deve
estar oculto, sem `Parent`, e ser uma janela independente. O chamador cuida da
apresentação e do encerramento da sessão. Para modais, prefira a rotina síncrona.

| Membro da sessão | Contrato |
|---|---|
| `Close` | Idempotente. Fecha agora ou marca encerramento pendente quando há descendentes ativos. |
| `UpdateGeometry` | Atualização imediata da geometria; normalmente os eventos do Windows fazem isso. |
| `Active` | Continua `True` enquanto um encerramento está pendente. |
| `ClosePending` | Indica que a sessão aguarda seus descendentes. |
| `MaskHandle`, `Bounds` | Diagnóstico somente leitura. Não modifique nem destrua esse HWND. |

Ao fechar o último descendente, os encerramentos pendentes são concluídos de
baixo para cima. A última referência da interface encerra seus recursos.
As referências para sessões anteriores mantêm ancestrais vivos sem formar ciclos.

`CloseAll` encerra as sessões do componente e os descendentes que dependem delas.
A destruição do componente ou de um contexto observado invalida esse ramo,
inclusive descendentes de outra instância, para não deixar diálogos vinculados
a uma máscara destruída. Sessões independentes são preservadas. Nenhum desses
caminhos libera a memória dos diálogos do chamador.

## Geometria e janelas

- `dbcClient`: converte a área cliente do alvo para coordenadas de tela e recorta
  por ancestrais nativos, incluindo o viewport MDI.
- `dbcWindow`: parte de `GetWindowRect`. Inclui a área não cliente do alvo e
  continua recortando pelos ancestrais quando ele é um filho.
- A máscara é retangular. Não reproduz recortes de regiões, cantos arredondados
  ou sombras externas do DWM; `GetWindowRect` pode incluir margens invisíveis.
- Coordenadas já estão no espaço de tela da aplicação: não se aplica uma segunda
  multiplicação por DPI. A configuração de DPI do executável consumidor é preservada.
- Alvos sem área, ocultos, minimizados ou movidos para outra janela hospedeira
  ocultam a máscara. Uma mudança definitiva para outra hospedeira requer nova sessão.
- Centralização ocorre uma vez, na abertura, limitada à área de trabalho do
  monitor da área escolhida. Movimentos posteriores do diálogo são preservados.
- Cobrir um painel, um formulário embutido ou um filho MDI é uma decisão visual.
  O alcance de bloqueio continua sendo o `ShowModal` padrão da VCL.

A cadeia de janelas é `HostWindow -> máscara -> diálogo`, por `PopupMode =
pmExplicit` e `PopupParent`. O `Owner` Delphi continua determinando somente
propriedade de memória. A máscara usa `WS_EX_TOOLWINDOW` e `WS_EX_NOACTIVATE`,
sem `WS_EX_APPWINDOW` ou promoção a topmost. Reposicionamento usa
`SetWindowPos` com `SWP_NOACTIVATE`. Não há chamadas repetidas para recuperar
foco, nem alteração de `Enabled` dos formulários pelo componente.

O `ShowModal` da VCL continua responsável por resultado, Enter, Escape, X,
Alt+F4, habilitação e retorno de foco. Clique externo mantém o diálogo aberto.
Não há fechamento por clique na máscara. As listas, calendários e menus
continuam pertencendo ao diálogo, sem captura global de entrada pelo backdrop.

## Ciclo de vida, observação e falhas

Criação, configuração, consultas e encerramento devem ocorrer na **thread
principal**. A última liberação de uma interface numa worker transfere sua
referência para `TThread.ForceQueue`; a destruição da máscara ocorre na UI.
Essa limpeza requer que a thread principal ainda processe sua fila. Destrua
o componente na UI e encerre operações antes de finalizar a aplicação.

A observação usa `FreeNotification` para objetos e `SetWinEventHook` limitado
ao processo e à thread principal, em `WINEVENT_OUTOFCONTEXT`. Eventos de criação,
visibilidade, posição, parentesco e minimização produzem uma mensagem de
atualização coalescida por sessão. Não há timer, polling permanente, substituição
de `WindowProc`, hooks de estilos globais ou substituição de eventos de movimento.
A recriação comum de HWND é recuperada pelos eventos de criação. Aplicações
que criam/reparentam janelas nativas sem emitir eventos de acessibilidade podem
chamar `UpdateGeometry` após sua alteração.

O `OnShow` do diálogo é encadeado temporariamente para capturar falhas que a VCL
normalmente consumiria no despacho de mensagens. Em caso de falha, solicita-se
cancelamento pelo próprio fluxo modal, respeitando `OnCloseQuery`; depois do
retorno de `ShowModal`, a exceção original é relançada e a máscara é removida.
Se `OnCloseQuery` recusar esse cancelamento, o diálogo permanece aberto até
aceitar seu fechamento. `OnShow`, `PopupMode`, `PopupParent` e `Position` são
restaurados; se o chamador substituir `OnShow` durante a sessão, seu novo evento
é preservado. `OnClose`, `OnDestroy`, `OnCloseQuery` e eventos de controles não
são substituídos.

Mantenha componente, requisição/contexto e diálogo vivos durante
`ShowModalWithBackdrop`. `FreeNotification` trata destruições observáveis, mas
não torna seguro executar `Free` arbitrário num formulário enquanto o próprio
`ShowModal` dele está na pilha. O encerramento normal da sessão ocorre após o
retorno dessa chamada. Destrutores preservam a exceção original durante limpeza.

## Organização e instalação

| Unit | Responsabilidade |
|---|---|
| `Controls.Backdrop` | Componente `TComponent`, padrões, fábrica, integração modal e mensagens. |
| `Controls.Backdrop.Types` | Requisição, enums, interface e exceção. |
| `Controls.Backdrop.Session` | Sessões, parentesco, restauração e referências. |
| `Controls.Backdrop.Observer` | Notificações de objetos e eventos nativos. |
| `Controls.Backdrop.Geometry` | Hospedeira real e recorte em coordenadas de tela. |
| `Controls.Backdrop.Window` | `TCustomForm.CreateNew`, Skia e transparência uniforme da janela. |
| `DesignSystem.BackdropTokens` | Cor e opacidade padrão. |

Todas usam o prefixo `DAC.Components.`. O runtime e o package combinado contêm
as units. O registro de designer fica em `DAC.Components.Design.Register`, na
paleta existente `DAC Skia`; o registro de streaming fica em `Controls.Register`.
O runtime não depende de `DesignIntf`. Como o componente público é não visual e
a máscara é uma janela especializada, não é necessário registrar um novo
`TStyleHook`: Skia desenha a superfície e o Windows compõe as janelas.

## Demonstração e validação

Execute na raiz do repositório:

```powershell
.\tools\test-backdrop.ps1
```

O script compila os testes Win32, executa as verificações, compila a demonstração
e verifica sua inicialização. Aceita `-BdsRoot`, `-SkiaRoot`, `-OutputDirectory`
e `-SkipDemo`. O alvo local é Delphi 10.2 Tokyo e Skia4Delphi da mesma instalação
da suíte. A demonstração pode ser aberta pelo projeto
`demo-backdrop/DACBackdropDemo.dproj` ou pelo executável gerado em
`Build/Backdrop/Demo/DACBackdropDemo.exe`. Também está na aba **Backdrop** da
galeria oficial. Seu manifesto de DPI pertence somente ao executável de exemplo.

Resultados e limites efetivamente observados estão em [validation.md](validation.md).

Os exemplos incluem modal simples, três níveis, mensagem própria,
`CreateMessageDialog`, painel, janela inteira, opacidade por abertura, sessão
manual, fechamento recusado e exceção em `OnShow`. Há `TEdit`, seletores VCL,
`TDBGrid` com dados locais, controles DAC e um desenho Skia.

Verificações automatizadas incluem geometria, clipping, coordenadas negativas,
eventos de movimento/visibilidade, alvo sem área, recriação de HWND, escalas
96/120/144/192, resultados modais, três níveis, cancelamento, Enter, recusa de
fechamento, falha em `OnShow`, restauração, encerramento fora de ordem, componentes
independentes, streaming DFM, liberação em worker e repetição com contagem de
recursos GDI/USER. Consulte os logs gerados para o resultado efetivamente obtido.

Homologação física ainda deve conferir Alt+Tab, troca para outro aplicativo,
combos/calendários/menus abertos, arraste, maximização/minimização e monitores
com DPIs distintos. As verificações sintéticas de DPI não substituem essa prova.
Win64 precisa ser compilado e executado quando esse compilador estiver disponível.
Blur, animações, recortes, clique externo para fechar e adaptação de diálogos
nativos do Windows ficam para implementações futuras.

Referências técnicas:
[SetWinEventHook](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-setwineventhook),
[SetWindowPos](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-setwindowpos),
[janelas e propriedade no Windows](https://learn.microsoft.com/en-us/windows/win32/winmsg/window-features).
