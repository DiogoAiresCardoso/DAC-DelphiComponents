# Galeria oficial de componentes DAC

Abra [DemoComponentes.groupproj](DemoComponentes.groupproj) no Delphi 10.2 Tokyo e selecione [Demo](Demo.dproj), Win32. O aplicativo começa em **Visão geral**. Use **Ver pedidos** para abrir a grade ou escolha uma família na lateral. O botão no cabeçalho alterna o tema.

## Onde editar

- [Demo.Principal.dfm](Demo.Principal.dfm) contém a galeria. O cabeçalho usa `TDACContainer`, a navegação usa `TDACTabs` com páginas nativas `TTabSheet` e cada página usa `TDACScrollContainer`. A barra inferior exibe a ação executada. A interface está disponível no designer.
- [Demo.Principal.pas](Demo.Principal.pas) liga os eventos, os filtros de período, as ações da grade e o tema. Os gráficos recebem a cor da superfície e os tokens da DAC.
- [Demo.Dados.pas](Demo.Dados.pas) monta 82 pedidos fictícios e dois exemplos da mesma hierarquia. Os dados ficam em memória com `TClientDataSet`, `TDataSource` e MIDAS incorporado.
- [Demo.Confirmacao.dfm](Demo.Confirmacao.dfm) pertence ao mesmo executável. A janela usa `TDACContainer`, `TDACModalDialog` e `TDACButton`. A página **Mensagens** abre a janela com `TDACBackdrop`.
- [Demo.ValidacaoSkia.pas](Demo.ValidacaoSkia.pas) concentra as verificações opcionais. O uso normal da galeria dispensa os parâmetros de validação.

## Barra de título

O [Demo.dpr](Demo.dpr) instala o serviço uma vez e escolhe o modo com botões DAC. Execute `Demo.exe -janela-nativa` para usar os botões do Windows com as cores da DAC quando disponíveis. Execute `Demo.exe -janela-sistema` para desligar o serviço. A seleção do tema da galeria funciona nos três casos.

O tema claro usa a marca DAC em verde sobre branco. O escuro usa a marca branca sobre uma faixa verde. Na galeria, a lua ou o sol na barra alternam o tema. O atalho é **Ctrl+Shift+T**. O cabeçalho interno permanece disponível nos modos de inicialização com barra nativa ou do sistema. Nos diálogos, a marca acompanha o tema e os comandos respeitam as opções da janela.

Em **Mensagens**, abra a confirmação, observe a barra da janela e cancele ou envie o pedido. Em **Datas e seleção**, abra o calendário. O calendário e a máscara da confirmação permanecem sem título. O [guia de integração](../docs/arquitetura/janelas-dac.md) descreve as exceções e a reversão.

Com `-validar-skia -capturar`, [Demo.ValidacaoJanela.pas](Demo.ValidacaoJanela.pas) salva a galeria completa, a barra, os botões e o diálogo em ambos os temas, além das amostras nativa e maximizada. As imagens `titulo-claro.png` e `titulo-escuro.png` mostram a barra real em largura reduzida. A validação restaura as dimensões originais após cada captura. As 22 capturas da área cliente continuam disponíveis. Os parâmetros de comparação `-janela-nativa` e `-janela-sistema` executam a validação da galeria sem forçar a troca para a barra DAC.

## O que experimentar

| Página | Interação |
| --- | --- |
| Visão geral | Compare os cartões e gráficos e abra os pedidos. |
| Botões | Experimente variantes, tamanhos, ícones e estados de carregamento. |
| Campos | Consulte o código pelo botão, edite o valor monetário e o peso e confira o memo. |
| Datas e seleção | Selecione um período e veja os dois campos vinculados. Alterne opções e ajuste o desconto. |
| Contêineres e abas | Edite o perfil e navegue entre as abas. |
| Indicadores | Mova o controle deslizante, feche e restaure a etiqueta e pause as animações. |
| Mensagens | Exiba a dica e confirme ou cancele o pedido no diálogo. |
| Grade de dados | Mude o tamanho da página e acione **Ver** na linha. A barra inferior identifica o pedido. |
| Árvores | Compare os itens manuais com os vinculados ao conjunto de dados. |
| Gráficos | Compare barras, linha, área e rosca. Role para ver a linha do tempo. |
| Relatórios | Mude de página e ajuste o percentual da prévia demonstrativa. |

## Compilar e validar

A partir da raiz do repositório, em PowerShell com Delphi Tokyo e Skia4Delphi instalados, execute o [script oficial](../tools/build-oficial.ps1).

```powershell
.\tools\build-oficial.ps1 -Validar
```

Por padrão são geradas as configurações Debug e Release Win32. Use `-Config Release` para escolher uma delas e `-Capturar` para salvar também as capturas das 11 páginas nos dois temas. Durante a captura mantenha a janela visível e desobstruída. O script usa `SKIADIR` ou a pasta vizinha `Skia4Delphi`. Os parâmetros `-SkiaRoot`, `-BdsRoot` e `-SkiaLibrary` permitem indicar a instalação. Neste ambiente o Library Path do Tokyo usa os DCPs Skia da pasta `Win32\Debug` em ambas as configurações.

O projeto copia `sk4d.dll` para a pasta do executável. O script guarda bibliotecas em `Build/Bpl` e `Build/Dcp` e logs em `Build/Provenance`. Os três pacotes gravam os DCUs diretamente em `Build/Dcu/Win32/<configuração>`. O Demo mantém seus DCUs na subpasta `Demo` para preservar os arquivos dos pacotes. Para instalar na IDE, escolha o pacote combinado ou a dupla Runtime e Design, conforme o [guia de instalação](../docs/components/instalacao.md).

Para repetir apenas a verificação de um build existente, use o próprio Demo. O script guarda as evidências em `Build/Provenance/Demo/Win32/<configuração>`. A execução direta abaixo grava os arquivos junto ao executável. O processo encerra com código 0 quando a última linha de `ValidacaoSkia.log` é `PASS Demo`.

```powershell
.\Build\Exe\Win32\Release\Demo.exe -validar-skia -capturar
```

## Cobertura

O Demo usa o estilo nativo do Windows. O botão de tema alterna a paleta DAC. A verificação integrada rejeita estilos VCL incorporados, confere a cor dos textos do ComboBox e da paginação nos dois temas, verifica a mensagem de erro e confirma que o diálogo acompanha o tema da galeria. A [revisão dos hooks](../docs/arquitetura/migracao-skia.md#revisão-dos-27-registros) explica os dois registros preservados nos pacotes.

A validação percorre os componentes registrados, a navegação, os dois temas, os eventos de exemplo, a persistência do botão, o desenho raster em memória e os pontos de extensão. O log registra o tempo de navegação com processamento das mensagens de janela. A medição inclui o custo de exibir a página e varia com a máquina.

As simulações de teclado e mouse e as capturas são evidências de execução. A homologação física ainda inclui IME, troca entre monitores, teclado real, leitor de tela e edição de formulários antigos no designer. Consulte o [estado por família](../docs/arquitetura/migracao-skia.md).
