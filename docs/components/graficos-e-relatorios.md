# Gráficos e visualização de relatórios

[Catálogo da DAC](../../README.md#catálogo-de-componentes) · [Instalação](instalacao.md)

## TDACChart

![Gráficos de barras, rosca, linha e área](../gallery/graficos.png)

**Unit** `DAC.Components.Controls.Charts`

1. Adicione o gráfico e defina a área com `Align` ou `Anchors`. Use `LoadJSON` para configurar opções e dados em uma operação ou use `Options` para construir a mesma configuração por código.
2. Para barras e linhas, defina categorias e valores na ordem de exibição. Uma série de linha com `areaStyle` preenche a área. Uma série `pie` com raio interno produz uma rosca.
3. Ao ligar `DataSource`, configure os nomes das dimensões e o mapeamento das séries conforme o [manual de fontes de dados](../charts/dac-chart-data-sources.md). Trate `OnDataError` para falhas de leitura e `OnPointClick` quando o gráfico tiver navegação por ponto.

```pascal
grafico.LoadJSON(
  '{"xAxis":{"type":"category","data":["Jan","Fev","Mar"]},' +
  '"yAxis":{"type":"value"},' +
  '"series":[{"name":"Vendas","type":"bar","data":[12,19,15]}]}'
);
```

Para alterar várias opções pela API tipada, use `BeginUpdate` e `EndUpdate` com `try/finally`. `SaveJSON` permite inspecionar a configuração resultante. [Manual técnico](../charts/README.md) · [API tipada](../charts/manual/11-api-tipada.md) · [Demo de gráficos](../../demo-charts/README.md)

## TDACStatusTimelineChart

![Linha do tempo com intervalos de operação e indisponibilidade](../gallery/linha-do-tempo.png)

**Unit** `DAC.Components.Controls.StatusTimelineChart`

1. Configure `WindowStart` e `WindowFinish` para o intervalo visível, com fim maior que início. Use uma base de horários consistente para a janela e os segmentos.
2. Adicione os intervalos com `AddSegment` ou com a coleção `Segments` do Object Inspector. Escolha entre `stsOnline`, `stsUnstable`, `stsOffline` e `stsIndeterminate`.
3. Use `CurrentState` para o estado do marcador e `ShowCurrentMarker` para exibi-lo. `ShowAxis` e `ShowLegend` controlam o contexto. Use `Clear` ao trocar de conjunto de intervalos.

```pascal
// Inclua System.SysUtils. Declare Inicio: TDateTime.
Inicio := Date + EncodeTime(8, 0, 0, 0);
linhaTempo.Clear;
linhaTempo.WindowStart := Inicio;
linhaTempo.WindowFinish := Inicio + EncodeTime(4, 0, 0, 0);
linhaTempo.AddSegment(Inicio, Inicio + EncodeTime(1, 0, 0, 0), stsOnline);
linhaTempo.AddSegment(Inicio + EncodeTime(1, 0, 0, 0),
  Inicio + EncodeTime(2, 0, 0, 0), stsOffline);
linhaTempo.ShowLegend := True;
```

Forneça intervalos com início e fim válidos. Trechos fora da janela são recortados na apresentação. [Implementação da normalização](../../Source/Controls/DAC.Components.Controls.StatusTimelineChart.pas)

## TDACReportViewer

![Superfície de demonstração com página de exemplo e indicadores](../gallery/report-viewer.png)

**Unit** `DAC.Components.Controls.ReportViewer`

1. Coloque o controle na área de prévia e escolha `Align` ou `Anchors`.
2. Atribua `PageCount` e depois `PageIndex`. A numeração começa em 1 e o índice fica limitado ao total.
3. Atribua `ZoomPercent` entre 10 e 400 para atualizar a indicação do zoom. Para testar a navegação, ligue seus próprios botões às atribuições de índice.

```pascal
relatorio.PageCount := 5;
relatorio.PageIndex := 2;
relatorio.ZoomPercent := 125;
```

A implementação atual desenha uma página de exemplo fixa. Os valores de página e zoom atualizam os indicadores. Para arquivos PDF, impressão e páginas reais, use o motor de relatórios da aplicação. [Implementação da superfície](../../Source/Controls/DAC.Components.Controls.ReportViewer.pas)
