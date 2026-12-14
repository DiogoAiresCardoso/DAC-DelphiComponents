# UI Automation na paleta DAC

O Demo habilita a integração para as 32 classes da paleta. As aplicações consumidoras continuam com o comportamento anterior até optarem pela integração. A ativação automática fora da galeria depende da homologação descrita no [plano](plano-uiautomation-dac.md). O [estudo](uiautomation-dac.md) registra o levantamento anterior à implementação.

## Atualização

1. Recompile a suíte em Delphi 10.2 Tokyo Win32. Use o pacote combinado ou o par Runtime e Design. Se usar o par, atualize Runtime antes de Design. Evite misturar DCUs e BPLs de revisões diferentes.
2. Recompile as aplicações consumidoras. As alterações internas preservam as classes da paleta, propriedades publicadas, eventos e streaming DFM. A atualização exige recompilação por causa da disposição interna das classes.
3. Para ativar, inclua `DAC.Components.UIA.Host` no projeto e chame `DacUIAEnable(True)` após `Application.Initialize`, antes de criar os formulários. Para voltar ao padrão, remova a chamada ou passe `False` e reinicie. As opções valem para novas janelas.
4. Para desativar uma família, chame por exemplo `DacUIAFamily(TDACButton, False)` depois da ativação e antes da criação. A exclusão atinge as subclasses e os botões internos de outros controles. O Demo verifica essa reversão com `-uia-sem-botoes`.
5. Para páginas locais de `TClientDataSet`, inclua também [DAC.Components.Controls.DBGrid.ClientDataSetUIA](../../Source/Controls/DAC.Components.Controls.DBGrid.ClientDataSetUIA.pas) no projeto da aplicação, como em [Demo.dpr](../../demo/Demo.dpr). Essa unidade opcional mantém a dependência de DataSnap fora das bibliotecas base.

## Como localizar e operar os controles

Um cliente que procurava apenas painéis por posição deve passar a procurar o tipo e o `AutomationId` dentro do formulário ou painel correto. Para instâncias nomeadas o ID da raiz vem de `Name` no DFM. O nome acessível vem do título, rótulo ou função da ação. Localize o campo de edição nativo dentro do grupo. Refaça a busca após recarregar dados, mudar de página ou trocar a função de um botão interno.

| Cenário na galeria | Caminho e operação |
|---|---|
| Salvar e ações divididas | `btnKindPrimary`, `SplitMain` e `SplitMenu` expõem `Button.Invoke`. A execução enfileirada permite que o cliente continue durante uma janela modal. |
| Preferências | `demoCheck` usa `CheckBox.Toggle`, `demoToggle` usa `Button.Toggle` e `demoRadio` usa `RadioButton.SelectionItem`. Selecionar novamente mantém o estado. Os irmãos mantêm a regra de seleção da aplicação. |
| Valores | `demoSlider` e `demoProgress` usam `RangeValue`. O controle de progresso é de leitura. O slider recusa frações e valores fora da faixa. |
| Campos | `Password`, `Price`, `CustomerCode` e `Notes` contêm o editor nativo. O complemento de nome conserva o provedor do Windows. A busca é um botão separado. O campo monetário mantém a conversão do editor, inclusive BCD. |
| Grupos e páginas | `GalleryTabs` mantém `Tab.Selection` e `TabItem.SelectionItem` do Windows. Contêineres DAC usam `Pane` ou `Group`, com rótulos identificados. O contêiner rolável oferece `Scroll` nos eixos disponíveis. |
| Indicadores | Cartão, valor, rodapé e mensagens da barra de estado têm alvos textuais. A remoção de uma etiqueta exige que o evento de fechamento exista. O indicador de carregamento decorativo fica fora da visão de conteúdo. |
| Mensagens | Toast e diálogo embutido usam grupo com mensagem. A dica aberta usa `ToolTip`. O botão associado oferece `HelpText`. O serviço de backdrop não recebe uma janela fictícia. O teste invoca `OpenModal` e cancela na janela de confirmação real. |
| Escolhas | `Delivery` oferece expansão e seleção da lista. Nas datas, o editor e o botão continuam separados. O popup de calendário oferece grade, cabeçalhos, dias selecionáveis e comandos. O horário usa o passo configurado. O período rápido expande e recolhe. O paginador conserva os botões e o combo de tamanho. |
| Árvores | `ManualTree` e `BoundTree` oferecem `TreeItem` por nó projetado. Expansão, seleção, rolagem e marcação usam as rotinas do controle. A caixa de marcação é um alvo distinto. |
| Pedidos | `demoDBGrid` oferece `Grid`, `Table`, linhas, células, cabeçalhos e botões de ação. A leitura da célula é separada da seleção booleana. O comando `ScrollIntoView` pode mover o registro atual. |
| Visualização | Os seis gráficos oferecem os elementos preparados pelo motor. O tipo de interação depende da configuração e dos eventos. A linha do tempo informa intervalos e estados. A prévia expõe o conteúdo estático e o indicador de página e zoom como texto. Os comandos externos continuam separados. |

## Implementação e limites

- O [modelo](../../Source/Core/DAC.Components.Accessibility.Model.pas) descreve dados, limites em pixels e ações. O [host](../../Source/Windowing/DAC.Components.UIA.Host.pas) responde localmente a `WM_GETOBJECT` com `UiaRootObjectId`. Outros pedidos seguem pela janela original. O provedor é criado sob demanda, com a VCL na thread principal. A [interoperabilidade](../../Source/Windowing/DAC.Components.UIA.Interop.pas) carrega as funções do sistema de forma dinâmica. Consulte as [opções do provedor da Microsoft](https://learn.microsoft.com/en-us/windows/win32/api/uiautomationcore/ne-uiautomationcore-provideroptions).
- A descrição semântica não cria janelas de edição nem altera a hierarquia de classes. A integração preserva os dois StyleHooks de compatibilidade. O texto do passo de hora deriva de `TimeStepMinutes`. Os cabeçalhos semanais passam a seguir a mesma ordem iniciada na segunda-feira usada pelo desenho e pelo clique dos dias.
- O DBGrid reutiliza o quadro preparado. O adaptador de página lê um cursor independente fora da pintura e das consultas COM. Para o Demo, dez registros são consultáveis mesmo quando oito cabem na área visível. Uma mudança de revisão invalida a ação anterior. O leitor local se restringe a páginas de até 512 registros, sem provedor remoto, relação mestre, filtro ativo ou carregamento parcial. Campos calculados, blobs e formatação personalizada impedem a cópia da página. Nas demais fontes, o alcance fica restrito ao buffer preparado e às colunas materializadas.
- O cliente integrado assina o evento no ancestral do checkbox. Nesse cenário exige exatamente uma emissão e uma entrega. A assinatura diretamente no elemento no mesmo processo apresentou duas entregas idênticas para uma emissão. O comportamento de clientes externos ainda requer homologação.
- A automação cobre os cenários executados no Demo. Permanecem pendentes a validação humana no Narrador, a reabertura e gravação no designer do Delphi, teclado e mouse físicos, IME, monitores e escalas adicionais. Também precisam de cobertura ampliada os grupos ambíguos de rádios, fontes com edição e permissões, filtros, ordenação e redimensionamento da grade e combinações de interação de gráficos. A aprovação de distribuição continua pendente.

## Verificações do Demo

A bateria identifica as classes e as instâncias pelo [formulário oficial](../../demo/Demo.Principal.dfm). Os números de caso vêm do plano. Os testes que precisam de um segundo rádio ou de um botão descartável criam o próprio componente DAC na página ativa do mesmo formulário e o liberam ao fim do caso.

- **Comandos e seleção** — Confere foco, posição, efeito de Salvar, estado de carregamento, referências após destruição no clique, alternância, evento do checkbox, isolamento de dois rádios e seleção nativa das abas.
- **Entradas e valores** — Compara o nome do grupo e do editor. Verifica proteção da senha inclusive pela consulta ao padrão de valor, pesquisa de cliente, rejeição de fração pelo slider e proteção do progresso.
- **Estrutura e retorno ao usuário** — Verifica textos nos painéis, cartão e barra, controle dos três indicadores, ação de remoção disponível, associação da dica, abertura da janela modal e cancelamento por comando.
- **Listas e datas** — Confere seleção pela lista e pela coleção retornada por COM, expansão do período, escolha de dia, incremento de hora e cancelamento. O paginador é acionado no cenário da grade.
- **Dados** — Expande, recolhe e seleciona um ramo das duas árvores. Na grade, verifica a coleção de cabeçalhos, lê as 60 células, compara o registro corrente antes e depois, executa a ação de um pedido, traz a décima linha para a tela, abre a última página e exige rejeição da ação antiga.
- **Gráficos e relatório** — Percorre as marcas dos seis gráficos, verifica que a linha temporal expõe texto sem seleção e aciona os comandos de página e zoom da prévia.

Os testes medem somente o que os respectivos casos exercitam. Os identificadores de execução e as contagens ficam nos logs locais. Não versione binários ou logs gerados.

## Execução em 13 de dezembro de 2026

A validação local usou a árvore de trabalho da branch `codex/barra-titulo-dac`, baseada em `3fd3a28`, com as alterações desta implementação. Os pacotes e o Demo foram recompilados para Win32. A regressão da galeria, a coleta de base e a reversão dos botões terminaram com sucesso nas duas configurações.

| Build | Janela | Tema | PPI | Casos aprovados | Tempo interno |
|---|---|---|---|---|---|
| Debug | DAC | Claro | 96 | 32/32 | 5.735 ms |
| Debug | DAC | Escuro | 96 | 32/32 | 5.551 ms |
| Release | DAC | Claro | 96 | 32/32 | 5.642 ms |
| Release | DAC | Escuro | 96 | 32/32 | 5.807 ms |
| Release | Nativa | Claro | 96 | 32/32 | 6.503 ms |
| Release | Sistema | Claro | 96 | 32/32 | 6.088 ms |

Nas seis rodadas, o cliente recebeu uma notificação pela assinatura no ancestral. A grade publicou dez linhas por seis colunas na primeira página e duas linhas na última. O tempo cobre a bateria integrada após iniciar o Demo. Essas medições não estabelecem uma meta de desempenho para aplicações consumidoras.

## Reprodução

Use uma sessão interativa do Windows. O script mantém o único executável oficial de cada configuração e executa os cenários em sequência.

```powershell
.\tools\build-oficial.ps1 -Validar -ValidarUIA
```

| Opções de Demo.exe | Resultado esperado |
|---|---|
| `-validar-skia` | `PASS Demo` |
| `-validar-uia -uia-base` | `BASE UIA` com os provedores DAC desligados |
| `-validar-uia -uia-sem-botoes` | `PASS UIA REVERSAO` com a família desligada e a caixa ativa |
| `-validar-uia` | Diagnóstico incremental com resultados por classe |
| `-validar-uia -uia-completo` | `PASS UIA 32/32` com saída zero para os casos integrados |
| `-uia-escuro`, `-janela-nativa` ou `-janela-sistema` | Variações usadas com a execução completa |

O [cliente de validação](../../demo/Demo.ValidacaoUIA.pas) usa COM em uma thread MTA do próprio Demo. Percorre as 11 páginas em Raw, Control e Content. Os relatórios ficam em `Build/Provenance/Demo/Win32/<configuração>`. A coleta registra IDs de casos, classe, tipo, padrões, duração e contagens. Exclui valores dos editores, dados de negócio e mensagens arbitrárias de exceções.
