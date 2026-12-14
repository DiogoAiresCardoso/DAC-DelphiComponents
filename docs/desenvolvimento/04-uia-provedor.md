[Manual](README.md) · [Anterior](03-cintilacao.md) · 4 de 7 · [Próximo](05-uia-validacao.md)

# Como implementar UI Automation no componente

UI Automation (UIA) oferece ao cliente uma árvore de elementos. Cada elemento tem um **tipo** que descreve sua função, **propriedades** que descrevem sua situação e **padrões** que fornecem consultas ou operações. Uma mudança também pode produzir um **evento**. A imagem desenhada por Skia não determina esses quatro contratos.

Para `demoCheck`, o resultado esperado é um `CheckBox` chamado “Enviar por e-mail” com `Toggle` e estado igual a `Checked`. Se o cliente encontra apenas um painel, o desenho pode estar perfeito e a implementação ainda precisa de integração.

## 1. Decida quem fornece cada elemento

| Situação | Caminho |
|---|---|
| Windows já fornece a semântica correta | Preserve o provedor nativo. Exemplo, `TDACTabs` com `Tab` e `TabItem`. |
| O editor nativo está dentro de um campo composto | Descreva o grupo e as ações adicionais. Ligue o rótulo ao editor usando `DacUIANativeLabel`. Preserve os padrões nativos de edição. |
| O controle desenhado possui HWND | Registre a função de descrição da raiz em `CreateWnd`. |
| Uma parte desenhada tem nome, estado ou ação própria, sem HWND | Acrescente um fragmento ao modelo do host com `M.Add`. |
| Um filho já possui janela e provedor próprios | Confira como aparece no cliente antes de criar um fragmento equivalente. Evite anunciar duas vezes a mesma ação. |
| Um serviço altera a apresentação de outra janela | Verifique a janela ou o controle que de fato recebe foco. No caso do backdrop, teste o diálogo real. |

Para escolher o padrão, pergunte o que muda após o comando. Um botão que executa uma ação usa [Button com Invoke](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportbuttoncontroltype). Uma [caixa de seleção](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportcheckboxcontroltype) alterna o estado por `Toggle`. Um [rádio](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-supportradiobuttoncontroltype) aceita `SelectionItem.Select`. No modelo atual da DAC, o interruptor é um `Button` com `Toggle`. O agrupamento e a exclusividade dos rádios precisam respeitar o contrato da aplicação.

## 2. Conheça as quatro peças existentes

| Peça | O que resolve | O que tocar em uma classe nova |
|---|---|---|
| [Accessibility.Model](../../Source/Core/DAC.Components.Accessibility.Model.pas) | `TDACAccessibilityModel`, `TDACAccessibleItem`, operações, tipos e padrões | Reutilizar os tipos disponíveis e documentar qualquer extensão. |
| [UIA.Interop](../../Source/Windowing/DAC.Components.UIA.Interop.pas) | Interfaces COM, identificadores, códigos de erro e carregamento de UIAutomationCore | Alterar somente quando faltar um contrato do SDK. |
| [UIA.Host](../../Source/Windowing/DAC.Components.UIA.Host.pas) | Associação ao HWND, atualização, proxies de fragmentos, comandos e eventos | Integrar pela API pública da unit. Evitar outro tratamento de `WM_GETOBJECT` no componente. |
| Descritor da família | Converte o estado confirmado e a geometria em elementos e ações | Implementar ou especializar a descrição junto do controle, como [DescribeSelector](../../Source/Controls/DAC.Components.Controls.CheckBox.pas). |

**Fluxo da primeira leitura.** `DacUIAAttach` associa uma subclasse Win32 ao HWND elegível. Ao receber `WM_GETOBJECT` com `UiaRootObjectId`, `UiaProc` verifica o ciclo de vida e carrega as funções do Windows. `THost.Update` prepara o modelo e o provedor. A raiz é devolvida por `ReturnProvider`. Os demais pedidos seguem por `DefSubclassProc`. Em `WM_NCDESTROY`, o host remove a associação, invalida as referências e desvincula o provedor. Veja o [contrato de provedor do Windows](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-serversideprovider).

## 3. Habilite antes de criar formulários

Nas aplicações consumidoras, inclua `DAC.Components.UIA.Host` no `uses`. Para o exemplo de exclusão, inclua também `DAC.Components.Controls.Button`. Em um programa VCL, o ponto da chamada é este.

```pascal
Application.Initialize;
DacUIAEnable(True);
Application.CreateForm(TForm1, Form1);
Application.Run;
```

Esse é o trecho de uma aplicação consumidora. A [inicialização real do Demo](../../demo/Demo.dpr) já trata a ativação, o tema, as opções de diagnóstico e o gerenciador de janelas. A barra de título e UIA podem ser escolhidos independentemente.

Para excluir uma família, use `DacUIAFamily(TDACButton, False)` após habilitar e antes da criação. A verificação usa `InheritsFrom` e inclui os botões internos. Para a linha de base, inicie o processo com a integração desligada. As opções afetam a associação de novas janelas. Reinicie para comparar configurações sem misturar HWNDs já associados.

## 4. Conecte a classe e escreva o descritor

Na seção `implementation` da unit do controle, importe `DAC.Components.Accessibility.Model` e `DAC.Components.UIA.Host`. Declare a rotina antes da primeira referência. Este é um **recorte didático para uma caixa binária**, baseado na implementação da DAC. O descritor original trata também rádio e interruptor. Em uma base compartilhada, preserve todas as variantes.

```pascal
procedure DescribeBinaryCheck(Control: TObject; M: TDACAccessibilityModel);
var
  C: TDACSelector;
begin
  C := TDACSelector(Control);
  M.Root.Kind := acCheckBox;
  M.Root.Name := C.Caption;
  M.Root.ReadOnly := C.FReadOnly or not C.FBindingCanModify;
  M.Root.Enabled := M.Root.Enabled and not M.Root.ReadOnly;
  M.Root.State := Ord(C.FChecked);
  M.Root.Patterns := [apToggle];
  M.Root.Act :=
    procedure(Op: TDACOperation; const Key: string; X, Y: Double;
      const Text: string)
    begin
      if Op = opToggle then C.Click;
    end;
end;
```

O acesso aos campos privados funciona dentro da própria unit do seletor. Na classe compartilhada real, a ligação usa `DescribeSelector`.

```pascal
procedure TDACSelector.CreateWnd;
begin
  inherited;
  DacUIAAttach(Self, DescribeSelector);
  UpdatePaintBoxBounds;
  InvalidateSelector;
end;
```

Para a nova classe, substitua o descritor pela rotina correspondente. A ligação pertence a `CreateWnd`, pois uma instância pode perder e recriar o HWND. O host ignora a instalação quando UIA está desligado, a janela ainda não existe, a chamada vem de outra thread, a classe foi excluída ou o controle está em design ou destruição.

Ao confirmar mudança de valor, texto, disponibilidade, seleção ou estrutura, chame `DacUIAChanged(Self)` pelo caminho de atualização da família. No seletor, `InvalidateSelector` faz essa ligação. A rotina de descrição deve poder rodar várias vezes sem produzir clique, mudança de foco, criação de HWND, consulta remota ou avanço do registro.

### O que preencher na raiz

| Campo | Regra de preenchimento |
|---|---|
| `Kind` | Use as constantes `ac...` do modelo. O valor inicial `acPane` é genérico. O modo especial `Kind=0` é reservado à complementação nativa. |
| `ID`, `Name`, `Help`, `Status` | O host parte de `Control.Name` para o ID e de `Hint` para ajuda. O nome é legível, a ajuda explica o uso e o estado informa a situação. Evite um ID baseado apenas no texto traduzido. |
| `Enabled`, `ReadOnly` | O host já examinou a janela e os ancestrais. Combine a autorização local com a recebida. No seletor, leitura desabilita a ação. Em editores pode continuar permitido focar e copiar. |
| `Focused`, `Focusable` | Represente o foco real e o destino de teclado. O foco de um editor interno pertence à janela desse editor. |
| `Required`, `Invalid` | Reflita a regra de validação. `GetPropertyValue` publica a validade como o inverso de `Invalid`. |
| `State`, `Selected`, `Number`, `Value` | Use apenas a representação apropriada ao padrão. Um rádio usa `Selected`, um checkbox usa `State` e um slider usa `Number`. |
| `IsControl`, `IsContent`, `Offscreen` | Verifique se o elemento é navegável, tem conteúdo e está em área visível. Um spinner decorativo não representa percentual de progresso. |
| `Patterns`, `Act` | Anuncie somente operações completas. Um padrão de consulta pode ser somente leitura. Para ação, ligue o comando real e teste sua recusa. |

Evite colocar senhas ou dados sensíveis em `Name`, `Help`, `Status`, `ID`, textos de filhos, erros e registros de diagnóstico. No [Edit](../../Source/Controls/DAC.Components.Controls.Edit.pas), o grupo evita incluir o erro textual de uma senha. O cliente verifica ainda a flag de proteção e duas formas de consultar o valor nativo.

## 5. Projete um filho sem criar uma janela

A [etiqueta removível](../../Source/Controls/DAC.Components.Controls.Badges.pas) é um exemplo pequeno e completo. Quando há botão de remoção e evento ligado, a raiz vira grupo. A ação recebe nome e limites próprios. O trecho pertence à rotina `DescribeBadge`.

```pascal
if C.FShowClose and Assigned(C.FOnCloseClick) then
begin
  M.Root.Kind := acGroup;
  B := M.Add('close', 'Remover ' + C.Caption, acButton, C.CloseRect);
  B.Patterns := [apInvoke];
  B.Act := procedure(Op: TDACOperation; const Key: string;
    X, Y: Double; const Text: string)
    begin
      if C.FShowClose and Assigned(C.FOnCloseClick) then C.FOnCloseClick(C);
    end;
end;
```

1. `B` é um `TDACAccessibleItem`. `M.Add` exige uma chave única no modelo inteiro. O elemento raiz usa chave vazia. Para netos, passe o índice do pai como quinto argumento. Crie pais antes dos filhos.
2. `C.CloseRect` está no espaço cliente do host. O modelo adiciona `Origin` uma única vez, calcula `Offscreen` com `Clip` e herda a autorização do pai naquele instante. Configure o pai antes de adicionar os filhos.
3. O ID padrão de um filho combina o ID da raiz e a chave. Para uma raiz chamada `Badge3`, a chave `close` produz `Badge3.close`. `Name` pode mudar com a legenda sem precisar trocar esse ID.
4. `TProvider.AtPoint` percorre os itens de trás para frente. Se um retângulo de texto ocupar a área inteira, valide se ele encobre um botão no teste por ponto. Use os limites reais e recortes da ação.
5. `THost.Update` conserva o serial quando chave, tipo e `Identity` continuam iguais. Se o mesmo lugar passar a representar outro registro, mude a identidade ou a chave. Um cliente que retém a ação velha precisa receber indisponibilidade em vez de agir no registro novo.
6. Para uma ação em lista, capture uma chave estável e uma revisão. Localize novamente o item ao executar. Evite fechar sobre um contador de laço mutável, uma célula transitória ou o próprio modelo antigo. Veja [DescribeTree](../../Source/Controls/DAC.Components.Controls.TreeView.Accessibility.pas).

Para um editor com HWND, siga outro caminho. `DacUIANativeLabel(Self, FEdit, FLabelText)` precisa do host associado e do editor com janela. Repita a vinculação no ciclo de criação do filho e quando o rótulo mudar. O provedor complementar acrescenta nome e ID ao proxy do editor. A digitação, a seleção e a leitura continuam no Windows.

## 6. Mapeie o contrato para o cliente

Os identificadores abaixo são os consultados por `TProvider.GetPatternProvider` nesta revisão. São diferentes dos números de tipo e de propriedade.

| Sinalizador DAC | Padrão e ID | Dados e efeito a verificar |
|---|---|---|
| `apInvoke` | Invoke 10000 | Uma execução da ação, inclusive quando ela abre um modal. |
| `apSelection` | Selection 10001 | Coleção selecionada e política de seleção do contêiner. |
| `apValue` | Value 10002 | Valor textual autorizado, leitura e escrita quando aplicáveis. |
| `apRange` | RangeValue 10003 | `Minimum`, `Maximum`, `Number`, `Step`, leitura e rejeição de valor inválido. |
| `apScroll` | Scroll 10004 | Percentual e dimensão visível por eixo. Respeitar eixos indisponíveis. |
| `apExpand` | ExpandCollapse 10005 | Aberto, fechado ou folha. Reabrir ou fechar idempotentemente. |
| `apGrid`, `apGridItem` | Grid 10006, GridItem 10007 | Dimensões, posição de linha e coluna e relação com a grade. |
| `apSelect` | SelectionItem 10010 | `Selected`, item e seleção no contêiner. |
| `apTable`, `apTableItem` | Table 10012, TableItem 10013 | Cabeçalhos da tabela e relação da célula com a coluna. |
| `apToggle` | Toggle 10015 | `State` e alternância única. |
| `apTransform` | Transform 10016 | Verificar capacidades individuais de transformação antes de anunciar suporte. |
| `apScrollItem` | ScrollItem 10017 | Levar o alvo à região visível com `ScrollIntoView`. |

A disponibilidade de uma interface no host não implica suporte em todas as classes. Para estender o host, confira a interface do SDK, GUID, ordem dos métodos, tipos COM, tratamento de HRESULT, propriedade de strings e arrays e a projeção no cliente. Faça a extensão mínima no modelo, no mapeamento de padrões, na execução e nos eventos. Acrescente casos de êxito, recusa, restauração e destruição.

## 7. Execute com segurança e notifique mudanças reais

- `TProvider.Item` verifica vida, chave e serial. `TProvider.Act` confere a janela, a disponibilidade, o padrão pedido, a presença da ação e os limites. Ele recusa valores não finitos e, nos intervalos com passo unitário, frações.
- `Invoke` é enfileirado por chave e serial. `THost.DispatchCommand` atualiza os dados, verifica novamente o alvo e chama a ação. O retorno do COM pode preceder o efeito visível. O teste deve esperar o efeito com prazo, inclusive quando o clique libera o botão.
- `Toggle` e outras operações diretas usam o callback e invalidam o host ao terminar. `DacUIAChanged` marca o modelo observado para atualização. Antes da primeira consulta ainda pode não haver modelo. Uma atualização agendada pode reunir várias alterações.
- `THost.Diff` compara a descrição anterior à atual quando há ouvintes. Exemplos incluem nome 30005, disponibilidade 30010, estado do toggle 30086, expansão 30070 e seleção 30079. Mudanças de estrutura e foco seguem eventos próprios. Uma atribuição idêntica não deve produzir uma segunda transição. Consulte a [visão geral de eventos da Microsoft](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-eventsoverview).
- Para mudança de página, destruição, recriação ou troca de função, teste também a referência guardada antes da mudança. Só depois busque o novo elemento. O [capítulo de validação](05-uia-validacao.md) mostra como separar falha de identidade, notificação e efeito.
