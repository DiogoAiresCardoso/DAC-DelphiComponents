[Manual](README.md) · [Anterior](02-renderizacao.md) · 3 de 7 · [Próximo](04-uia-provedor.md)

# Como evitar e diagnosticar cintilação visual

Uma tela pode terminar correta depois de exibir um quadro branco. A imagem final registra só o estado de chegada. Para avaliar **flicker**, acompanhe o intervalo entre uma ação e a estabilização da tela. Registre o primeiro quadro incorreto, a região e o estado que o antecedeu.

## 1. Classifique o sintoma

| O que se vê | Primeira hipótese a testar | Experimento discriminante no Demo |
|---|---|---|
| Flash branco ao abrir uma página ou aumentar a janela | O fundo padrão ficou visível antes do desenho | Correlacione `WM_ERASEBKGND` do pai e do filho com as regiões cobertas em `WM_PAINT`. Observe especialmente a faixa recém-exposta. |
| O desenho aparece correto e depois recebe outro ícone | Duas rotas de pintura disputam a região | Compare a captura imediata com a captura após a espera de hover. Conte os encaminhamentos da mesma mensagem. |
| Rastro ao mover o indicador ou o foco | Faltou invalidar o limite anterior | Marque os limites antigo e novo, incluindo sombra e antialiasing. Verifique os pixels que só pertenciam ao antigo. |
| Cantos escurecem a cada passagem | Alpha aplicado repetidamente sobre conteúdo anterior | Reconstrua o mesmo quadro duas vezes a partir do mesmo fundo, depois sobre o destino preservado. Compare os cantos. |
| Texto desaparece até a próxima movimentação | A fila de texto ou a camada de cima está defasada | Compare as revisões do quadro gráfico e da legenda. Teste legenda cheia, vazia e cheia outra vez. |
| Botão fica com tema anterior no designer | O quadro em cache não foi descartado | Confira os caminhos de `Invalidate` e `TSkPaintBox.Redraw` e as condições de existência das janelas. |
| Texto treme ou muda de tamanho em repouso | Escala dupla, arredondamento ou fonte diferente | Registre o retângulo e a linha de base em quadros com o mesmo estado. Meça pelo Windows com a fonte efetiva. |
| Grade trava sem exibir uma cor intermediária | Preparação, acesso a dados ou rasterização excessivos | Meça essas fases separadamente. Compare primeira exibição e repetições com os mesmos dados. |
| Clique falha onde o desenho parece correto | Origem, escala ou alvo de mouse diferente | Compare o centro da área desenhada, o controle que recebe a mensagem e `FromPoint` no cliente UIA. |

Use a hipótese para decidir o próximo teste. Um contador alto de mensagens pode ser legítimo durante resize. Uma única apresentação contendo pixels antigos já constitui um defeito.

## 2. Dê um responsável a cada região

Desenhe a pilha real de janelas e filhos. Para cada linha, indique origem, recorte, quem solicita a atualização, quem limpa, quem desenha e quem torna o resultado visível.

| Região | Quem prepara e apresenta | O que revisar |
|---|---|---|
| Seletor e foco | `TDACSelector` prepara, `TSkPaintBox` pinta a superfície e `TDACSystemTextOverlay` apresenta a legenda | A superfície cobre os cantos e a legenda não vira uma segunda fonte de preenchimento. |
| Campo com editor | O host recompõe a moldura. O editor Windows mantém o texto, o caret e a seleção dentro de seus próprios limites. | O campo não redesenha o valor editável sob a janela nativa. Ajuda e erro têm regiões próprias. |
| Linhas e cabeçalhos | A grade ou árvore prepara o quadro, desenha no DIB e transfere a composição ao destino. | As células usam a mesma revisão dos dados. Nenhuma ação busca registros durante a pintura. |
| Barras de rolagem | Caminho normal ou adaptador localizado, de acordo com o modo ativo | Verifique os [dois registros de compatibilidade](../../Source/Hooks/DAC.Components.Hooks.Register.pas). Registro não comprova execução. |
| Botões da moldura | [WindowFrame](../../Source/Windowing/DAC.Components.WindowFrame.pas) no modo Skia | Preserve a identificação de comandos, o arraste e o redimensionamento ao suprimir o segundo desenho. |

Analise também o caminho herdado, filhos com HWND próprio, `WM_NCPAINT`, ativação, maximização, captura e a volta de um modal. Um buffer no pai não ordena automaticamente os quadros de todas as janelas filhas.

## 3. Programe a transição inteira

**Ao mudar estado**

1. Pare se o valor efetivo for igual. Guarde os limites visuais conhecidos antes de alterar o estado.
2. Confirme o novo valor e verifique o que mudou. Uma mudança de cor pede pintura. Uma fonte maior pode exigir nova medida e layout. Uma alteração de permissão também afeta a semântica e o cursor.
3. Calcule a nova geometria e aplique somente os limites diferentes. Agrupe mudanças relacionadas. Caso a família possua bloqueio de atualização, balanceie entrada e saída com `try/finally` e conclua com uma única solicitação consolidada.
4. Una os limites visuais anterior e atual. Arredonde para fora, inclua o alcance da borda, foco, sombra e pixels suavizados. Converta uma vez ao espaço cliente do host e interseccione com sua área. Se o efeito invade o pai, atualize também a região que pertence ao pai.
5. Marque a superfície ou o cache correto para recomposição. Sinalize `DacUIAChanged` quando a descrição acessível ficar desatualizada. A notificação semântica e a invalidação gráfica têm finalidades distintas.
6. Ao executar callbacks externos, considere que o controle pode perder o pai, ser destruído ou mudar de valor novamente.

Exemplo de invalidação parcial para **um host opaco que mantém seu próprio conteúdo**. `OldVisual` e `NewVisual` são `TRect` em pixels do mesmo cliente e já incluem os efeitos. Este trecho não invalida por si só o cache de um filho Skia.

```pascal
if HandleAllocated and not (csDestroying in ComponentState) then
begin
  Dirty := OldVisual;
  Dirty.Union(NewVisual);
  Dirty.Intersect(ClientRect);
  if not Dirty.IsEmpty then
    Winapi.Windows.InvalidateRect(Handle, @Dirty, False);
end;
```

Considere explicitamente o caso em que uma das regiões é vazia. Em um controle pequeno, invalidar a superfície inteira pode ser mais simples. Em uma grade, prefira as células de saída e de entrada do hover quando a revisão e o layout permitirem.

**Durante o desenho**

- Reconstrua o trecho afetado começando pelo fundo correto. Preserve as regiões externas ao recorte. Para um buffer parcial recém-alocado, inicialize o restante antes de apresentá-lo inteiro.
- Desenhe em ordem definida. Isole matriz e recorte, termine a fila de texto, sincronize a superfície e apresente o quadro preparado. Faça uma única transferência por quadro no caminho raster opaco.
- Evite `SetBounds`, `Invalidate`, `Redraw`, `Repaint`, `Update`, `Application.ProcessMessages`, foco, criação de janelas, temporizadores, callbacks de negócio, instalação de fontes e acesso ao banco dentro de um painter. Essas operações podem reentrar no desenho ou criar outro quadro antes do término do atual.
- Em animação, o temporizador avança o estado fora da pintura e pede nova apresentação. Pare quando o alvo for atingido ou o controle ficar oculto. O desenho usa o progresso capturado para aquela revisão.

### Quando cada mecanismo ajuda

| Mecanismo | Condição de uso | Risco de uso indiscriminado |
|---|---|---|
| `Invalidate` | Marcar uma área para o ciclo normal de pintura | Pode reapresentar o cache de um filho que não sabe que o conteúdo mudou. |
| `FPaintBox.Redraw` | Descartar o quadro Skia quando seu conteúdo mudou e a hierarquia já permite | Repetição em cada setter, inclusive durante streaming, aumenta trabalho e pode exigir uma janela precocemente. Veja [TDACButton.Redraw](../../Source/Controls/DAC.Components.Controls.Button.pas). |
| `csOpaque` | O controle cobre todos os pixels prometidos, inclusive cantos e estado vazio | O pai pode deixar de reconstruir pixels que deveriam permanecer visíveis. |
| `WM_ERASEBKGND` | Retorno de sucesso exige que a região esteja atendida pelo contrato de limpeza do host | Responder `1` por padrão deixa sujeira em superfícies parciais. Confirme cobertura, recorte e primeira apresentação. |
| `DoubleBuffered` | Um HWND apresenta etapas intermediárias que podem ser compostas em memória | Cópias e memória adicionais. Pode continuar havendo dois responsáveis ou um filho desenhando depois. |
| `Repaint` ou `Update` | Só quando há uma necessidade específica de sincronismo e a preparação terminou | Pode apresentar estados parciais entre setters. Evite como solução geral para hover e resize. |

No Win32, o pedido de apagar o fundo em uma parte da área acumulada pode afetar a região inteira. Confira os contratos de [InvalidateRect](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-invalidaterect) e [WM_ERASEBKGND](https://learn.microsoft.com/en-us/windows/win32/winmsg/wm-erasebkgnd) antes de alterar o processamento de mensagens.

## 4. Como demonstrar que a falha desapareceu

Use o mesmo tamanho, posição, monitor, tema, fonte, dados e sequência antes e depois. Mantenha a janela visível. A captura em memória da superfície permite inspecionar o desenho. A captura da janela composta também inclui o efeito de outras camadas.

### Exemplo real da barra de título

O hover de minimizar, maximizar e fechar podia mostrar um segundo símbolo clássico. Em `dwmSkia`, a moldura agora trata `WM_NCMOUSEMOVE`, `WM_NCMOUSEHOVER` e `WM_NCMOUSELEAVE` nos seus botões. A área de arraste continua com o processamento normal e `WM_NCHITTEST` mantém `HTMAXBUTTON`.

O [validador de janelas](../../demo/Demo.ValidacaoJanela.pas) faz duas provas complementares.

- `CheckHoverRouting` conta as mensagens que chegam à VCL ao simular duas movimentações e uma permanência por botão, mais uma saída. Na janela com três botões, o total indevido passou de dez para zero. A mensagem de controle sobre a área de arraste ainda deve chegar.
- `CheckPointerHover` move o ponteiro real quando solicitado, aguarda o maior valor entre 900 ms e o tempo de hover do sistema mais 300 ms, confere o fundo dos botões em dois pontos fora dos símbolos e verifica a saída. Interferência do usuário ou janela encoberta invalida a sequência.

Com o Demo Release já compilado, execute a partir da raiz. A opção de hover move o ponteiro e tenta restaurá-lo ao terminar se ele continuar onde o teste o deixou.

```powershell
.\Build\Exe\Win32\Release\Demo.exe -validar-skia -capturar -hover-janela
```

Aguarde o encerramento. Consulte `ValidacaoSkia.log`, `hover-*.png` e `encaixe-*.png` junto ao executável. Verifique visualmente a abertura do menu de encaixe, a integridade dos símbolos, o fechamento no modal e a restauração do estado normal. O teste não seleciona uma zona de encaixe. A [entrega documentada](../arquitetura/entrega-barra-designer-uiautomation.md) distingue o encaminhamento reproduzido da sobreposição relatada.

### Roteiro para um novo componente

A bateria atual não contém um detector universal de cintilação. Quando o risco exigir, acrescente a observação temporal ao **próprio Demo**. O roteiro abaixo é uma proposta de instrumentação, sem novos executáveis ou opções de linha de comando presumidas.

1. Dispare uma sequência conhecida. Exemplos úteis são alternar o estado, mover o mouse do símbolo ao texto, sair do controle, focar por Tab, reduzir e ampliar a janela, rolar, abrir e fechar a página, trocar o tema e voltar do modal.
2. Colete em memória uma sequência monotônica com tempo, revisão do estado, janela, evento, área afetada e ordem de apresentação. Registre início e fim de preparação, rasterização e cópia. Evite escrita em disco no desenho. Descarregue o registro ao final.
3. Capture a região antes da ação, durante a transição e após a estabilização. Repita a sequência a frio e aquecida. Escolha pontos longe das bordas suavizadas e do caret. Para detectar um desenho extra, inclua pelo menos uma faixa que atravessa o local do defeito.
4. Em uma transição instantânea, determine os conjuntos de pixels válidos nos estados inicial e final. Identifique o primeiro quadro com fundo padrão indevido, legenda apagada ou resíduo. Para animações, compare com valores admissíveis para o progresso de cada quadro.
5. Registre intervalo real de amostragem, quantidade de repetições, quadros analisados, tempo por fase, pico, percentil 95 quando houver amostra suficiente e variação de recursos GDI/USER. Uma captura esparsa pode perder um flash mais curto que o intervalo entre amostras.
6. Repita com o mesmo protocolo após o ajuste. Confirme também teclado, tema, acessibilidade e estabilidade de recursos. Descreva o resultado como ausência do defeito **na sequência observada**.

**Modelo de evidência**

```text
Revisão e configuração
Windows, monitor, PPI, backend, fonte e tema
Controle, superfície, área em pixels e estado inicial
Sequência, repetições e intervalo efetivo entre amostras
Primeira divergência, mensagem anterior, revisão e região
Quadros válidos e divergentes antes e depois
Tempos de preparação, desenho e apresentação
Contadores de recursos antes e depois
Caminhos ainda não observados
```
