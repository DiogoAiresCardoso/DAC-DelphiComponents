# Barra de título, designer e UI Automation na DAC

**14 de dezembro de 2026** · Branch `codex/barra-titulo-dac` · Base [`7f39318`](https://github.com/DiogoAiresCardoso/DAC-DelphiComponents/commit/7f393188a8a653c381d291516bc43eff96072cbd)

## Integração nas aplicações

A atualização requer recompilar a suíte e as aplicações consumidoras. Os formulários existentes conservam os contratos de uso e o streaming DFM. A barra e a automação têm ativações independentes. O Demo ativa ambas. As aplicações podem adotar cada uma separadamente.

- O [guia da barra](janelas-dac.md) mostra como instalar `TDACWindowManager`, escolher o modo, excluir formulários e devolver o desenho ao Windows. A instalação dispensa um novo componente na paleta e novos StyleHooks.
- O [guia de UI Automation](implementacao-uiautomation-dac.md) detalha a chamada a `DacUIAEnable(True)` antes de criar os formulários, a exclusão de famílias e o leitor local opcional da grade. O [estudo](uiautomation-dac.md) e o [plano](plano-uiautomation-dac.md) registram o diagnóstico inicial e os critérios de homologação.

## Histórico das mudanças

Cada link abre a descrição e os arquivos alterados no commit correspondente.

| Commit | Área | Mudança |
|---|---|---|
| [`b09e508`](https://github.com/DiogoAiresCardoso/DAC-DelphiComponents/commit/b09e508f36ed5459d20b7004774fdf2a2fb6a138) | Gerenciamento das janelas | Instala o serviço na thread principal, acompanha os formulários e os diálogos, gerencia o ciclo de vida de cada janela e permite restaurar o modo do sistema. A moldura compartilha a geometria entre desenho, cliques e acessibilidade MSAA. |
| [`3fd3a28`](https://github.com/DiogoAiresCardoso/DAC-DelphiComponents/commit/3fd3a2886b31229eb5d97ac11d6e3f1c6e83efca) | Identidade da barra | Aumenta a altura visível em 40% sobre a métrica do Windows, compensa o tamanho da janela normal e acomoda a maximização. O Demo integra a marca SVG e o botão de tema. O Skia desenha os símbolos, o Windows apresenta o texto e o Design System define as cores e os estados. |
| [`2bec693`](https://github.com/DiogoAiresCardoso/DAC-DelphiComponents/commit/2bec6938adb2460c63ec7d31de28a66845e7a5ba) | Designer, abas e Memo | Encaminha os cliques das abas horizontais e verticais pela área desenhada, inclusive sobre o texto. A aba ativa e as margens ficam disponíveis para seleção no designer. Distingue índice de página e índice visível, preserva a seleção ao conectar o formulário e evita chamar `BringToFront` na prévia do Memo durante a leitura do DFM. |
| [`3f2ace7`](https://github.com/DiogoAiresCardoso/DAC-DelphiComponents/commit/3f2ace796fac9ce97f12ca9efce3f3b4b38ba8b5) | Hover da barra | A DAC trata o movimento, a permanência e a saída do ponteiro nos botões do modo Skia. Conserva o arraste e `HTMAXBUTTON`. O Demo mede o encaminhamento à VCL, compara os pixels com a paleta e captura o menu de encaixe. |
| [`bb830ba`](https://github.com/DiogoAiresCardoso/DAC-DelphiComponents/commit/bb830ba5a7248426787313e89bdf1c9d99b8af71) | Estudo e plano de UI Automation | Compara a árvore observada com os tipos e os padrões previstos para cada componente. Define como conferir nomes, ações, estados, filhos, proteção de dados, reversão e compatibilidade. |
| [`284d19a`](https://github.com/DiogoAiresCardoso/DAC-DelphiComponents/commit/284d19a07b4299b7ebb33efe3767decfb0f14627) | Modelo, Windows e árvores | Separa a descrição dos elementos, a interoperabilidade COM e a integração com as janelas. Atende `WM_GETOBJECT` para a raiz UIA, desvincula o provedor na destruição e permite excluir famílias. As duas árvores compartilham a descrição de nós, expansão, seleção, rolagem e marcação. |
| [`94fcb1e`](https://github.com/DiogoAiresCardoso/DAC-DelphiComponents/commit/94fcb1ee64af54c0fae4b75cecdfd87055b42640) | Ações e edição | Diferencia `Invoke`, `Toggle`, `SelectionItem` e `RangeValue`. Considera carregamento, permissões de edição e progresso somente leitura. Mantém os editores nativos com rótulo, ajuda e validação. Associa as dicas aos botões e identifica o texto das notificações. |
| [`765d560`](https://github.com/DiogoAiresCardoso/DAC-DelphiComponents/commit/765d56008ace2f085d1dde9bef8539e35bad47d1) | Estrutura e indicadores | Identifica painéis, grupos, rótulos e eixos de rolagem. Separa os textos do cartão e da barra de estado. Expõe a remoção da etiqueta quando configurada e diferencia conteúdo de decoração no carregamento. |
| [`07401b7`](https://github.com/DiogoAiresCardoso/DAC-DelphiComponents/commit/07401b7ea1eada5088d6e2e060e5068ac9bca637) | Seletores e paginação | Expõe opções de lista, expansão, calendário com cabeçalhos e dias selecionáveis, passo de horário configurado e períodos rápidos. Reutiliza as ações de rodapé do calendário e os controles do paginador. |
| [`634dd75`](https://github.com/DiogoAiresCardoso/DAC-DelphiComponents/commit/634dd75a52c9487908fa121d3657fb0b91da7881) | Grade de dados | Distingue cabeçalhos, linhas, células, marcações e comandos. Reutiliza o conteúdo preparado e invalida ações antigas após mudança de revisão. O leitor opcional para `TClientDataSet` consulta páginas locais elegíveis com cursor independente. |
| [`9d68237`](https://github.com/DiogoAiresCardoso/DAC-DelphiComponents/commit/9d6823793242ab4e1be4bf7f3d6436f0e5afce44) | Gráficos e relatório | Reutiliza as marcas do motor para identificar textos e ações conforme a configuração da série e da legenda. Com UIA ativo, as setas percorrem as marcas e Espaço ou Enter as ativam. Expõe os intervalos da linha do tempo e o conteúdo estático da prévia. |
| [`64608a4`](https://github.com/DiogoAiresCardoso/DAC-DelphiComponents/commit/64608a42f9200daf4c3252e79d690ad64330d08b) | Cliente e build oficial | Integra a coleta COM e os casos de regressão ao `Demo.exe`. O script confere o processo, a conclusão e a saída de cada execução. O guia documenta a integração, o alcance da leitura de dados e as limitações por família. |

## Evidências do Demo oficial

As verificações desta entrega usaram o [projeto oficial](../../demo/Demo.dproj) em Delphi 10.2 Tokyo, Win32, com o estilo do sistema. Os registros completos e as imagens ficam no diretório local de compilação. Os resultados abaixo correspondem às execuções de 14 de dezembro.

| Verificação | Resultado observado |
|---|---|
| DFM com `csDesigning` | O Demo leu 188 componentes, conferiu a posição da prévia do Memo e alternou abas horizontais e verticais por mensagens. A bateria também cobriu páginas ocultas, remoção, reconexão e um painel sem janela pai. |
| Encaminhamento do hover | Na sequência de três botões, o número de mensagens de movimento, permanência e saída que chegaram à VCL passou de dez para zero. O movimento na área de arraste continuou chegando à VCL. |
| Hover com ponteiro real | Debug e Release passaram nos dois temas da galeria e do diálogo, na janela maximizada e na saída dos botões. As capturas confirmaram a abertura do menu de encaixe nos dois temas. A sobreposição original foi relatada em imagens e não se repetiu localmente antes da correção. |
| Regressão da galeria | Debug e Release concluíram com `PASS Demo`. A coleta de base e o desligamento da família de botões também passaram nas duas configurações. |
| UI Automation a 96 PPI | As seis execuções completas passaram em 32 de 32 casos cada. Foram quatro execuções com barra DAC, nos dois temas em Debug e Release, mais duas em Release no tema claro, com barra nativa e com a apresentação do sistema. |

O Demo e os pacotes Runtime e Design foram recompilados em Debug e Release. A biblioteca combinada Release foi gerada no destino oficial. A biblioteca combinada Debug estava em uso e a nova compilação ficou em `Build/Bpl/Win32/Debug/pending`. A instalação carregada permaneceu intacta.

### Como repetir

Com as bibliotecas de destino disponíveis para gravação, execute o [build oficial](../../tools/build-oficial.ps1) a partir da raiz do repositório. Para conferir o hover, aguarde o término do build e deixe a galeria visível enquanto o Demo move o ponteiro.

```powershell
.\tools\build-oficial.ps1 -Validar -ValidarUIA
.\Build\Exe\Win32\Release\Demo.exe -validar-skia -capturar -hover-janela
```

A contagem de 32 casos cobre os cenários exercitados na galeria. Permanecem pendentes a reabertura e a gravação no designer do Delphi, a avaliação com o Narrador, a entrada física completa, o IME e a validação em outros monitores e escalas. O [guia de implementação](implementacao-uiautomation-dac.md#implementação-e-limites) delimita os testes de dados, eventos e gráficos.
