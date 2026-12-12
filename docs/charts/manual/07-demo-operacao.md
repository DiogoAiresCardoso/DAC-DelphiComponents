# 07 — Gráficos no Demo oficial

[Índice do manual](../README.md) · [Compilação e operação da galeria](../../../demo/README.md)

Abra [Demo.dproj](../../../demo/Demo.dproj). A página **Visão geral** combina barras e linha para comparar pedidos e meta. A rosca representa entregas. A página **Gráficos** mostra as quatro séries separadas e uma linha do tempo. Role para ver a legenda e o marcador.

As séries estão no [DFM](../../../demo/Demo.Principal.dfm), em `Options.JSON`. O evento de troca de tema atualiza a superfície e os eixos em [ApplyTheme](../../../demo/Demo.Principal.pas). O projeto copia `sk4d.dll` Win32 junto ao executável.

## Verificação

Execute o [build oficial](../../../tools/build-oficial.ps1) com `-Capturar`. A unidade [Demo.ValidacaoSkia](../../../demo/Demo.ValidacaoSkia.pas) percorre as páginas nos dois temas, verifica `GeometryJSON`, `Engine.Marks` e a linha do tempo e chama as quatro implementações de `IDACChartPainter` em memória. O script grava o registro de execução e as capturas em `Build/Provenance/Demo/Win32/<configuração>`.

Compare `tsOverview-1.png` e `tsOverview-2.png` para inspecionar o contraste no painel. Confira os eixos e as séries em `tsCharts-1.png` e `tsCharts-2.png`. As capturas mostram a parte visível da página. A comparação com ECharts e a homologação em múltiplos DPIs exigem verificações adicionais no mesmo Demo.

## Diagnóstico

| Sintoma | Conferência |
| --- | --- |
| DLL ausente | Confira `SKIADIR` e a arquitetura da DLL ao lado de `Demo.exe`. |
| Série vazia | Confira os dados, a conversão decimal e as marcas visíveis antes de medir o tempo. |
| Fonte de dados sem adaptador | Consulte [configuração de dados](03-configuracao-dados.md). A galeria usa séries no DFM. |
| Fundo branco no tema escuro | Confira o valor de `backgroundColor` após `ApplyTheme` e a cor resolvida pelo contêiner. |

Os [relatórios históricos](../evidence/) registram cenários anteriores à unificação da galeria.
