[Manual](README.md) · 1 de 7 · [Próximo capítulo](02-renderizacao.md)

# Do primeiro requisito ao controle VCL

## 1. Escreva o que a pessoa consegue fazer

A tela de pedidos precisa permitir que alguém marque ou desmarque o envio por e-mail. Essa escolha persiste enquanto a pessoa muda de aba. O controle continua legível quando a edição estiver bloqueada. O leitor de tela precisa saber o nome, o estado e a ação disponível. Essas frases já orientam a API, o desenho e os testes.

Preencha esta ficha antes de criar uma unit. A segunda coluna mostra uma decisão concreta para o [seletor DAC](../../Source/Controls/DAC.Components.Controls.CheckBox.pas).

| Pergunta | Resposta para o exemplo |
|---|---|
| Que informação pertence ao controle? | O booleano `Checked`. O endereço do destinatário e a operação de envio ficam na aplicação. |
| Como ele começa? | `Checked=False`, `ReadOnly=False`, `TabStop=True`, `ThemeMode=dtmInherit`. O DFM pode sobrescrever esses valores. |
| Quem pode alterar o valor? | A aplicação pelo setter. As entradas do usuário obedecem a `Enabled`, `ReadOnly` e à permissão do vínculo. |
| Quais ações têm significado diferente? | Alterar o valor emite `OnChange`. O clique tem ainda o contrato de `OnClick`. Atribuir o mesmo valor não gera nova mudança. |
| O que será desenhado? | Fundo, borda, marca e foco em Skia. O Windows apresenta a legenda. O indicador e o texto aceitam a ação. |
| O que será exposto? | Um elemento `CheckBox`, nome “Enviar por e-mail”, padrão `Toggle`, estado correspondente ao valor confirmado. |
| Qual é a primeira prova? | Mudar uma vez, repetir a atribuição, observar uma mudança, desfazer e comprovar o bloqueio de entrada em leitura. |

Para um controle novo, escreva também a política para valor nulo, faixa, precisão, estados inválidos, cancelamento e propriedade dos objetos externos. Se uma decisão não se aplica, registre o motivo. Um checkbox binário, por exemplo, não ganha um terceiro estado só porque a API de automação o admite.

## 2. Escolha a base pelo comportamento que precisa manter

| Necessidade | Ponto de partida | Cuidado |
|---|---|---|
| Foco próprio, teclado, comandos e desenho integral | `TCustomControl` como em `TDACSelector` | Separar o controle que possui o foco dos filhos gráficos que recebem o mouse. |
| Mais uma apresentação de uma família | Descendente da classe que já resolve a interação | [Rádio](../../Source/Controls/DAC.Components.Controls.RadioButton.pas) e [interruptor](../../Source/Controls/DAC.Components.Controls.ToggleSwitch.pas) especializam o seletor. O tipo UIA acompanha a função. |
| Digitação, seleção, máscara ou IME | [Campo composto](../../Source/Controls/DAC.Components.Controls.Edit.pas) com editor nativo e [suporte compartilhado](../../Source/Controls/DAC.Components.Controls.FieldSupport.pas) | Reutilizar a lógica de entrada e a janela do editor. A borda não precisa controlar o caret. |
| Abas reais com páginas ou grade ligada a dados | [Tabs](../../Source/Controls/DAC.Components.Controls.Tabs.pas) ou [DBGrid](../../Source/Controls/DAC.Components.Controls.DBGrid.pas) | Preservar navegação, streaming, posição, seleção e eventos herdados. |
| Parte gráfica dentro de outra janela | Geometria no host, desenho por composição e fragmento acessível quando necessário | Uma região sem HWND não recebe `DacUIAAttach`. Use o provedor da janela que a contém. |
| Serviço sem superfície própria | `TComponent` e ligação à janela que realmente aparece | Exemplo no Demo, `TDACBackdrop` e a janela de confirmação. |

Uma variação que só troca cor ou tamanho geralmente cabe em tokens e propriedades. Reserve uma classe nova para um contrato distinto. Crie unidades de geometria ou de desenho separadas quando houver uma responsabilidade independente. Localize as dependências conforme o [mapa do manual](README.md).

## 3. Comece pela prova no Demo

Use a página da família em [Demo.Principal.dfm](../../demo/Demo.Principal.dfm). O exemplo instalado é este.

```pascal
object demoCheck: TDACCheckBox
  Left = 316
  Top = 83
  Width = 218
  Height = 32
  Caption = 'Enviar por e-mail'
end
```

O DFM omite `Checked` quando vale o padrão. Aplique a mesma regra no construtor e na declaração publicada. O especificador `default` orienta a persistência e não inicializa o campo. Publique só propriedades funcionais. Preserve as ordens de enums serializados, tipos, assinaturas e procedimentos de leitura existentes.

No [validador do Demo](../../demo/Demo.ValidacaoSkia.pas), prepare um caso que falhe pela razão certa antes de corrigir o comportamento. Para uma classe nova, primeiro forneça a declaração mínima compilável. Um erro de compilação ainda não exercita a regra de negócio.

O recorte didático abaixo cabe em uma rotina do próprio validador que já recebe `AForm: TForm1` e dispõe de `Require`. Antes de usá-lo, assegure que a instância está habilitada, fora de edição vinculada e sem manipuladores que enviem pedidos reais. Para contar eventos, use um observador de teste, preserve o manipulador anterior e restaure-o no `finally`.

```pascal
var
  C: TDACCheckBox;
  Initial, WasReadOnly: Boolean;
begin
  C := AForm.demoCheck;
  Initial := C.Checked;
  WasReadOnly := C.ReadOnly;
  try
    C.ReadOnly := False;
    C.Click;
    Require(C.Checked <> Initial, 'Click deve alternar');
    C.ReadOnly := True;
    C.Click;
    Require(C.Checked <> Initial, 'Leitura deve bloquear Click');
    C.Checked := Initial;
    Require(C.Checked = Initial, 'Restaurar o valor pela API');
  finally
    C.Checked := Initial;
    C.ReadOnly := WasReadOnly;
  end;
end;
```

Essa prova exercita o método público. Ainda faltam o ponto de clique, o caminho do teclado, o efeito visual e a ação COM. Cada um pode falhar de modo independente.

## 4. Monte a classe por etapas

A estrutura a seguir reconstrói as partes de `TDACSelector`. Use a [unit integral](../../Source/Controls/DAC.Components.Controls.CheckBox.pas) como referência para as declarações, o `uses`, os métodos auxiliares e os eventos. O controle público `TDACCheckBox` herda os mecanismos comuns.

1. **Estado**. Separe o valor confirmado (`FChecked`), as restrições (`FReadOnly`, `FBindingCanModify`), o estado transitório (`FMouseInside`, `FPressed`) e o modo de tema. Não grave hover, captura ou referências de pintura no DFM.
2. **Declaração**. Declare o setter privado e publique `property Checked: Boolean read FChecked write SetChecked default False`. Declare `OnChange` com `TNotifyEvent`. Reexponha foco, teclado, alinhamento, posição, texto e fontes conforme a família.
3. **Construção**. Após `inherited Create`, inicialize defaults e crie os recursos que o controle possui. `Width`, `Height` e `Caption` podem disparar mensagens antes de todos os campos existirem. Cada rotina chamada nessa fase precisa aceitar referências ainda nulas.
4. **Composição**. Crie `TSkPaintBox.Create(Self)`, defina `Parent := Self`, `SetSubComponent(True)` e ligue `OnDraw`. O seletor cria `TDACSystemTextOverlay` depois da superfície e encaminha o mouse das duas camadas. O texto continua clicável. O controle externo é a parada de Tab.
5. **Tema**. Vincule `TDACThemeManager.RegisterListener(Self, ThemeChanged)` quando os filhos estiverem prontos. Atualize a aparência e os recursos atingidos pela troca. A aplicação conserva seu estilo VCL.
6. **Janela**. Em `CreateWnd` chame `inherited` e conecte o provedor conforme o [capítulo 4](04-uia-provedor.md). Recalcule o layout quando a área cliente estiver disponível. A janela pode ser recriada várias vezes durante a vida da mesma instância.
7. **Destruição**. Interrompa timers, mensagens e callbacks que dependam da instância. Retire o observador de tema, trate componentes externos por `FreeNotification` e `Notification`, libere os recursos próprios em ordem inversa de dependência e chame `inherited`. No seletor, a sobreposição e a superfície deixam de usar o renderer antes de ele ser liberado.

`Owner` administra o tempo de vida do componente. `Parent` determina a hierarquia visual. Um formulário pode possuir um objeto ainda sem pai visual. Um painel pode ser pai visual e continuar desconectado da janela. Verifique os dois casos.

### Roteiro de montagem a partir de uma unit vazia

Use os trechos abaixo na ordem de desenvolvimento. Os links abrem a implementação completa na revisão de referência. Para uma classe inédita, mantenha o novo nome e introduza cada capacidade com seu caso no Demo. Se a necessidade for apenas outra apresentação do mesmo seletor, avalie primeiro especializar a base.

| Passo | Código de referência | Primeira prova observável |
|---|---|---|
| 1. Criar a unit e a classe | [Declaração, tipos, campos, mensagens e API](https://github.com/DiogoAiresCardoso/DAC-DelphiComponents/blob/cd6709c596bec7ebfdbcae8a0f10f75a11f70f72/Source/Controls/DAC.Components.Controls.CheckBox.pas#L1-L138) | Compare a lista de propriedades com a ficha inicial. A classe concreta expõe apenas o que o consumidor poderá usar. |
| 2. Construir e destruir | [Recursos e filhos](https://github.com/DiogoAiresCardoso/DAC-DelphiComponents/blob/cd6709c596bec7ebfdbcae8a0f10f75a11f70f72/Source/Controls/DAC.Components.Controls.CheckBox.pas#L139-L192) e [defaults da classe concreta](https://github.com/DiogoAiresCardoso/DAC-DelphiComponents/blob/cd6709c596bec7ebfdbcae8a0f10f75a11f70f72/Source/Controls/DAC.Components.Controls.CheckBox.pas#L664-L671) | Instancie e libere sem atribuir `Parent`. Repita com um painel ainda desconectado. |
| 3. Posicionar e aceitar o DFM | [Coordenadas e escala](https://github.com/DiogoAiresCardoso/DAC-DelphiComponents/blob/cd6709c596bec7ebfdbcae8a0f10f75a11f70f72/Source/Controls/DAC.Components.Controls.CheckBox.pas#L523-L556) e [atualização dos bounds](https://github.com/DiogoAiresCardoso/DAC-DelphiComponents/blob/cd6709c596bec7ebfdbcae8a0f10f75a11f70f72/Source/Controls/DAC.Components.Controls.CheckBox.pas#L637-L658) | Carregue a instância [do DFM da galeria](https://github.com/DiogoAiresCardoso/DAC-DelphiComponents/blob/cd6709c596bec7ebfdbcae8a0f10f75a11f70f72/demo/Demo.Principal.dfm#L905-L911). O indicador e a legenda devem caber na linha. |
| 4. Implementar a mudança do valor | [Setters, tema e Toggle](https://github.com/DiogoAiresCardoso/DAC-DelphiComponents/blob/cd6709c596bec7ebfdbcae8a0f10f75a11f70f72/Source/Controls/DAC.Components.Controls.CheckBox.pas#L557-L636) e [Click](https://github.com/DiogoAiresCardoso/DAC-DelphiComponents/blob/cd6709c596bec7ebfdbcae8a0f10f75a11f70f72/Source/Controls/DAC.Components.Controls.CheckBox.pas#L193-L200) | Atribua o mesmo valor duas vezes e observe um único evento na transição efetiva. |
| 5. Encaminhar a entrada | [Foco, teclado e mouse](https://github.com/DiogoAiresCardoso/DAC-DelphiComponents/blob/cd6709c596bec7ebfdbcae8a0f10f75a11f70f72/Source/Controls/DAC.Components.Controls.CheckBox.pas#L251-L345) e [eventos dos filhos](https://github.com/DiogoAiresCardoso/DAC-DelphiComponents/blob/cd6709c596bec7ebfdbcae8a0f10f75a11f70f72/Source/Controls/DAC.Components.Controls.CheckBox.pas#L498-L522) | Clique na legenda e depois na marca. Confira se cada gesto alterna uma vez. |
| 6. Completar a apresentação | [Preparação e composição](https://github.com/DiogoAiresCardoso/DAC-DelphiComponents/blob/cd6709c596bec7ebfdbcae8a0f10f75a11f70f72/Source/Controls/DAC.Components.Controls.CheckBox.pas#L346-L382) e [caixa, marca, foco e legenda](https://github.com/DiogoAiresCardoso/DAC-DelphiComponents/blob/cd6709c596bec7ebfdbcae8a0f10f75a11f70f72/Source/Controls/DAC.Components.Controls.CheckBox.pas#L440-L496) | Alterne o tema e o foco. Compare área pintada e área clicável. |
| 7. Expor a ação e o estado | [Descritor e criação do HWND](https://github.com/DiogoAiresCardoso/DAC-DelphiComponents/blob/cd6709c596bec7ebfdbcae8a0f10f75a11f70f72/Source/Controls/DAC.Components.Controls.CheckBox.pas#L216-L250) e [prova COM do toggle](https://github.com/DiogoAiresCardoso/DAC-DelphiComponents/blob/cd6709c596bec7ebfdbcae8a0f10f75a11f70f72/demo/Demo.ValidacaoUIA.pas#L442-L452) | Leia o estado, alterne pela interface de automação e restaure. |

O último passo é conectar a classe aos registros e aos projetos do [capítulo de entrega](07-entrega.md). Para uma nova unit, faça a primeira ligação com o Demo assim que a declaração mínima compilar. Isso permite acompanhar as etapas anteriores sem outro aplicativo.

## 5. Preserve o designer e o DFM

| Momento | Pode fazer | Adie até ter a condição necessária |
|---|---|---|
| Construtor, setters e `Resize` precoce | Guardar valores, usar `Width` e `Height`, verificar a existência de filhos | Consultar `Handle`, `ClientRect` ou `ClientWidth` se isso puder criar uma janela |
| `csLoading` ou `csReading` | Acumular modificações e aceitar referências incompletas | Aplicar regras que exigem todos os irmãos, forçar foco, ir ao banco ou chamar ação do usuário |
| `Loaded` | Chamar o herdado, conciliar valores e dependências, calcular a prévia | Presumir que `Loaded` garante um pai com HWND |
| Designer | Usar dimensões persistidas, ordem de criação e invalidação segura | Trazer filhos para frente, recriar janelas ou pedir desenho imediato sem uma árvore estável |
| Execução conectada | Atualizar o filho só se os limites mudaram | Criar um ciclo `Resize → SetBounds → Resize` |
| Desconexão e destruição | Cancelar a interação e descartar referências dependentes do HWND | Reter o HWND ou o modelo antigo em uma chamada pendente |

Um modelo conservador para atualizar o tamanho de um filho gráfico usa a seguinte guarda. Adapte o nome do método à classe.

```pascal
if (FPaintBox = nil) or (csDestroying in ComponentState) or
   (csLoading in ComponentState) then Exit;
W := Width;
H := Height;
if not (csDesigning in ComponentState) and
   (Parent <> nil) and HandleAllocated and Parent.HandleAllocated then
begin
  W := ClientWidth;
  H := ClientHeight;
end;
if (FPaintBox.Left <> 0) or (FPaintBox.Top <> 0) or
   (FPaintBox.Width <> W) or (FPaintBox.Height <> H) then
  FPaintBox.SetBounds(0, 0, W, H);
```

`W` e `H` são inteiros locais. A guarda pressupõe avaliação booleana curta do Delphi. Se a unit usar avaliação completa, divida as verificações antes de desreferenciar um objeto opcional.

**Falha conhecida.** Ao ler o DFM com as abas ainda soltas, `BringToFront` na prévia do [Memo](../../Source/Controls/DAC.Components.Controls.Memo.pas) exigia uma janela pai. A prévia passou a ser criada por último. Nas [abas](../../Source/Controls/DAC.Components.Controls.Tabs.pas), `DesignPageAt` compartilha a região desenhada, `CM_DESIGNHITTEST` consulta sem trocar a página e só o clique troca a seleção. `ActiveIndex` inclui páginas ocultas. `TabIndex` conta abas visíveis e conserva `stored False`. A janela temporária usada na primeira inserção desconectada atende a uma particularidade do controle comum da VCL. Evite generalizá-la para outros componentes.

## 6. Dê um caminho explícito a cada entrada

O seletor existente separa a mutação do valor da autorização da ação. Estes dois recortes estão na mesma unit.

```pascal
procedure TDACSelector.SetChecked(const AValue: Boolean);
begin
  if FChecked = AValue then Exit;
  FChecked := AValue;
  InvalidateSelector;
  if Assigned(FOnChange) then FOnChange(Self);
end;

procedure TDACSelector.Click;
begin
  if not Enabled or FReadOnly or not FBindingCanModify then Exit;
  Toggle;
  inherited Click;
end;
```

- **Mouse**. Durante a pressão, mostre o estado permitido e aceite foco quando couber. Ao soltar, valide o botão, a origem da pressão, a posição e a autorização atual. Para implementações novas, cancele ao perder captura, desabilitar ou receber `WM_CANCELMODE`. Exercite arrastar para fora e voltar. Evite acionar o comando tanto no filho quanto no pai.
- **Teclado**. Em `TDACSelector.KeyDown`, Espaço permitido chama `Toggle` e consome a tecla. O caminho de clique usa `Click`. Ambos alteram `Checked`. Não acrescente um `OnClick` ao teclado de uma classe existente sem avaliar esse contrato. Em [ButtonEdit](../../Source/Controls/DAC.Components.Controls.ButtonEdit.pas), `EditorKeyDown` passa a tecla adiante antes de executar F3 sem modificadores e respeita `CanModifyValue`.
- **Automação**. `DescribeSelector` encaminha a ação a `Click`. Selecionar um rádio já selecionado termina sem nova mudança. Revalide o estado na execução, pois o hospedeiro pode ter mudado desde a consulta.
- **Dados e eventos**. Um setter programático pode refletir a origem mesmo durante leitura. Em controles com dados, confirme a permissão antes de postar a edição. Para ações que abrem um modal ou destroem o remetente, encerre o caminho após o callback ou use uma verificação de vida independente da instância.

Ao final, confronte `CheckDesignerDFM`, `CheckDetachedTabs`, `CheckDesignerTabs` e `CheckStreaming` no Demo com as características da nova classe. Acrescente o próprio caso de criação sem pai, gravação e leitura de volta. Registre separadamente a verificação no designer real.
