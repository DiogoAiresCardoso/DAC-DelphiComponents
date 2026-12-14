# Barra de título dos formulários VCL

A DAC acompanha os formulários da thread principal por meio de um serviço instalado no programa. A aplicação escolhe se usa o serviço. Recompilar os pacotes preserva o comportamento das aplicações que ainda não o instalaram. A paleta continua com 32 componentes.

## Integração

Adicione `DAC.Components.TitleBarLayout` e `DAC.Components.WindowManager` ao `uses` do programa. Se o projeto compila os fontes, inclua `Source\Windowing` no caminho de pesquisa junto às pastas da DAC. Mantenha a inicialização do tema que a aplicação já usa.

```pascal
Application.Initialize;
Application.MainFormOnTaskbar := True;
TDACWindowManager.Install(dwmSkia);
try
  Application.CreateForm(TForm1, Form1);
  TDACWindowManager.Refresh;
  Application.Run;
finally
  TDACWindowManager.Uninstall;
end;
```

A [inicialização do Demo](../../demo/Demo.dpr) inclui também a validação no mesmo executável. Use os métodos na thread da VCL. Instalar novamente conserva a configuração inicial. Para mudar de modo em execução use `SetMode`. Para retirar também o observador e liberar as sessões use `Uninstall` antes de descarregar os pacotes.

| Escolha | Resultado |
| --- | --- |
| Sem instalação | Windows e hospedeiro mantêm o controle da janela. Equivale a abrir o Demo com `-janela-sistema`. |
| `dwmObserve` | Vincula e mede sessões sem pintar. |
| `dwmNative` | Padrão de `Install` sem argumentos. Solicita cores ao DWM e conserva botões, métricas e fonte do Windows. Use `-janela-nativa` no Demo. |
| `dwmSkia` | Escolha explícita do Demo. Desenha a barra e os símbolos com Skia e a legenda com texto nativo do Windows. A homologação física desta opção continua em aberto. |
| `dwmSystem` | Devolve o desenho ao Windows, mantendo o serviço disponível para uma nova troca. |

Para preservar uma classe com moldura própria, forneça o predicado opcional ao instalar. Retorne `True` para os formulários que a DAC deve acompanhar. O predicado pode rodar durante a criação da janela. Restrinja-o a uma decisão rápida, sem criar janelas nem acionar eventos.

```pascal
TDACWindowManager.Install(dwmSkia,
  function(Form: TCustomForm): Boolean
  begin
    Result := not (Form is TFormComMolduraPropria);
  end);
```

## Marca e troca de tema

A sobrecarga `TDACWindowManager.Install(dwmSkia, GalleryBranding)` recebe um `TDACWindowBranding`. O [Demo](../../demo/Demo.Principal.pas) define a marca uma vez em `GalleryBranding`. Em cada janela elegível, o Skia apresenta o SVG da aplicação no espaço do ícone. O Windows continua responsável pela legenda. O menu do sistema permanece acessível pela marca nas janelas com esse menu.

- `LogoSvg` recebe o SVG em memória. O valor `currentColor` acompanha a cor definida pelo Design System. No tema claro, o fundo é branco e a marca verde. No escuro, a faixa é verde com marca e legenda brancas.
- `LogoWidth` descreve a largura proporcional a 16 unidades lógicas de altura. Em janelas estreitas, a barra prioriza os comandos nativos e o título.
- `ToggleTheme` é uma ação opcional da aplicação. Somente a tela principal exibe a lua ou o sol. A ação deve continuar válida enquanto o serviço estiver instalado. No Demo, o mesmo comando responde a Ctrl+Shift+T.

A chamada original sem configuração de marca continua usando o ícone do hospedeiro. Os modos nativo e do sistema conservam o desenho da barra pelo Windows.

## O que acontece ao abrir uma tela

- O [gerenciador](../../Source/Windowing/DAC.Components.WindowManager.pas) consulta os formulários existentes com identificador alocado. Inscreve um único ouvinte no tema da aplicação. Preserva os eventos da VCL, os DFMs e os registros de compatibilidade das barras de rolagem.
- A [descoberta](../../Source/Windowing/DAC.Components.WindowDiscovery.pas) usa `WH_CALLWNDPROCRET` restrito à thread principal da aplicação. Examina o retorno da criação e da exibição da janela. O vínculo ocorre de forma síncrona e dispensa uma fila com referências aos formulários. Verifica a identidade VCL, o identificador e a moldura. Ignora o designer, janelas filhas, controles sem título, formulários em destruição e janelas de terceiros. A máscara do Backdrop, o calendário e as listas suspensas ficam de fora.
- Uma [sessão](../../Source/Windowing/DAC.Components.WindowSession.pas) por `HWND` acompanha a ativação, os estilos, o DPI e o tema. A associação com `SetWindowSubclass` termina em `WM_NCDESTROY`. Uma nova janela recebe outra geração. `TryGetInfo` informa o modo efetivo, os retângulos da barra personalizada em coordenadas de tela e os instantes observados no contador de desempenho. O valor zero indica que a sessão não viu o evento.
- O [adaptador DWM](../../Source/Windowing/DAC.Components.WindowDwm.pas) trata fundo e legenda como par. Se a segunda escrita falhar, reverte a primeira. A borda é opcional. Tenta recuperar os valores anteriores e usa os padrões do sistema quando a leitura falha. Aplicações que administram esses atributos diretamente devem excluir as janelas correspondentes.
- Em alto contraste ou com estilo VCL externo que controla a borda prevalece o desenho do sistema ou do hospedeiro. Janelas de ferramenta, MDI principal, barras de menu nativas, vidro, rolagem não cliente, espelhamento de janela, transparência em camadas e ajuda contextual conservam os comandos nativos. Se o sistema recusar a personalização, o serviço tenta a opção nativa e, em seguida, devolve o desenho ao Windows.

## Desenho e comandos

No modo `dwmSkia`, a [moldura](../../Source/Windowing/DAC.Components.WindowFrame.pas) usa 140% da altura visível da barra nativa, com arredondamento ao pixel mais próximo. O cálculo parte da resposta original a `WM_NCCALCSIZE` em pixels da janela. O redimensionamento usa a mesma área para o desenho, o arraste e os botões. O SVG substitui o ícone apenas na pintura da barra personalizada.

Em tamanho normal, o serviço amplia a altura externa para preservar o espaço dos controles e desfaz o acréscimo ao desligar. Recriar o identificador não acumula altura. Na maximização, os limites da área de trabalho permanecem fixos. O acréscimo ocupa parte da área interna e desconsidera a borda de redimensionamento que fica fora da tela. As opções nativa e do sistema mantêm as métricas do Windows.

O [Design System](../../Source/DesignSystem/DAC.Components.DesignSystem.WindowTheme.pas) define cores, tipografia e estados. O [layout](../../Source/Core/DAC.Components.TitleBarLayout.pas) calcula os mesmos retângulos para desenho, cliques e `WM_GETTITLEBARINFOEX`. O [pintor](../../Source/Skia/DAC.Components.Skia.TitleBarPainter.pas) usa a superfície raster do motor. O Windows desenha o título com reticências e preserva caracteres como `&`.

Os botões encaminham os comandos de sistema à VCL. Soltar fora do alvo, perder a captura ou cancelar interrompe o clique. O fechamento passa por `OnCloseQuery`. O Windows continua recebendo os pedidos de acessibilidade, o menu do sistema, o arraste e o redimensionamento.

No modo `dwmSkia`, a [moldura](../../Source/Windowing/DAC.Components.WindowFrame.pas) trata o movimento, a permanência e a saída do ponteiro nos botões. Isso evita uma segunda pintura de botões clássicos pelo Windows. A área de arraste continua com o processamento nativo. O retorno `HTMAXBUTTON` de `WM_NCHITTEST` identifica Maximizar e Restaurar para o [menu de encaixe do Windows 11](https://learn.microsoft.com/en-us/windows/apps/desktop/modernize/ui/apply-snap-layout-menu).

## Verificação

Execute `powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\tools\build-oficial.ps1 -Capturar` com a área da galeria visível. O script compila os pacotes e o Demo oficial em Debug e Release Win32. Os registros e as imagens ficam em `Build\Provenance\Demo\Win32\<configuração>`.

A [validação integrada](../../demo/Demo.ValidacaoJanela.pas) cobre o filtro, a instalação e a retirada repetidas, a falha parcial do DWM, as duas paletas, o tamanho do cliente, a posição do cabeçalho, o popup, o modal, a recriação, os comandos dos botões por mensagens e o veto ao fechamento. Consulta nomes, ações e estados pelo MSAA e aciona Fechar por essa API. As geometrias de 96, 120, 144 e 192 DPI são verificadas em memória.

O teste de roteamento em `-validar-skia` verifica a entrega de mensagens à VCL na área de arraste e a exclusividade da DAC nos botões. Para verificar também os pixels após o tempo de hover do sistema, execute o seguinte comando em uma sessão com a galeria visível. O Demo move o ponteiro temporariamente e restaura sua posição ao final de cada sequência se não houver intervenção.

```powershell
.\Build\Exe\Win32\Release\Demo.exe -validar-skia -capturar -hover-janela
```

A opção `-hover-janela` percorre os botões nos temas claro e escuro, no diálogo de confirmação e na janela maximizada. O Demo compara o fundo dos botões com a paleta e verifica a saída do ponteiro. Com `-capturar`, grava os recortes `hover-*.png` e as imagens `encaixe-*.png` para inspeção visual do menu de encaixe, sem escolher uma zona. Os arquivos ficam ao lado de `Demo.exe` ou, com `-evidencias-locais`, no diretório de trabalho.

## Verificação da altura no Demo

Em Win32 Debug e Release, a barra passou de 31 para 43 pixels na galeria, de 26 para 36 no diálogo e de 23 para 32 na janela maximizada. A galeria em tamanho normal manteve 764 pixels de altura útil e o diálogo manteve 192. A validação conferiu a faixa adicional de arraste e fechamento, o cancelamento do clique de tema, a alternância dos modos durante a maximização e a restauração das dimensões após recriar a janela.

## Verificação da marca no Demo

Os builds Win32 Debug e Release passaram com 22 capturas das páginas e 14 da moldura por configuração. A validação acionou a troca de tema pela barra nos dois sentidos, verificou o acesso ao menu pela marca e confirmou que apenas a janela principal exibe o botão de tema. As capturas compactas exercitam uma largura temporária de 540 unidades lógicas e conferem a restauração da janela.

Na validação de 13/12/2026, alternar entre a moldura nativa e a da DAC preservou o estado da janela minimizada ou oculta e suas dimensões ao reexibir. Soltar o mouse fora do botão Fechar cancelou a ação e liberou a captura. O Demo Release também passou ao iniciar com `-janela-nativa` e `-janela-sistema`.

Nos três ciclos de criação de janelas, a variação de objetos GDI foi de +2, 0 e 0 em Debug e Release. A variação de USER foi de +1, −1 e 0. Os três ciclos de navegação terminaram sem variação de GDI e USER em ambas as configurações. Os contadores abrangem o processo e a amostra é curta.

## Evidências da execução anterior à integração da marca em 12/12/2026

No Delphi 10.2 Tokyo, os pacotes combinado, runtime e design e o Demo passaram em Win32 Debug e Release. Cada configuração gerou 22 imagens de páginas e 12 evidências da moldura. As seis associações registradas em cada execução ocorreram com a janela ainda invisível, antes da exibição e da primeira mensagem de pintura não cliente observada. O teste rejeita a associação tardia. O Windows expôs Minimizar, Maximizar e Fechar no MSAA e respeitou o veto ao fechamento invocado por essa API.

Na primeira rodada de janelas, que inclui maximização e acessibilidade, o processo terminou com três objetos GDI adicionais. As duas rodadas seguintes tiveram variação zero de GDI e USER e sempre restou apenas a sessão da galeria. Na navegação final pelas 11 páginas, o saldo foi de dois objetos GDI em Debug e zero em Release. Os contadores do processo não isolam a origem dessa variação. Esses dados cobrem uma execução curta.

Em Release, a mediana de três ciclos de navegação foi de 2.185 ms com botões DAC, 2.223 ms com botões nativos e 2.362 ms com o serviço desligado. Os três caminhos concluíram com `PASS Demo`. As execuções ocorreram em sequência e a primeira também coletou as imagens. Os valores servem para reproduzir a comparação local, sem estabelecer ganho de desempenho.

A homologação física inclui Snap Layouts, arraste entre monitores com escalas diferentes, alto contraste real, teclado, Narrador e outras versões do Windows. Os tempos de associação e as capturas estáticas não comprovam ausência de cintilação. Para essas verificações consulte a [matriz do estudo](barra-titulo-formularios.md#sequência-de-implementação-e-aceite).
