---
name: dac-cintilacao
description: "Prevenir e diagnosticar cintilação, flicker, rastros, repintura duplicada e texto oscilante na criação e manutenção de componentes e janelas DAC com VCL e Skia."
---

# Estabilidade visual da DAC

Use o [roteiro de cintilação](../../../docs/desenvolvimento/03-cintilacao.md) e as [fronteiras de renderização](../../../docs/desenvolvimento/02-renderizacao.md). Verifique se a mudança afeta pixels, geometria, cache, tempo de apresentação ou sobreposição. Se não afetar, delimite essa conclusão.

## Prevenir na construção

- Para cada região, identifique quem invalida, limpa, desenha e apresenta. Inclua o pai, filhos com HWND, superfície gráfica, texto nativo, processamento herdado e área não cliente. Reconstitua os cantos sobre o fundo correto.
- Guarde limites visuais antigos e novos. Invalide a união no host correto, considerando foco, antialiasing, recorte e escala. Só aplique bounds diferentes. Ao trocar legenda ou fonte, revise a medida e o cache das duas camadas.
- Distinga repintar a janela de renovar o quadro de `TSkPaintBox`. Confira as guardas de [TDACButton.Redraw](../../../Source/Controls/DAC.Components.Controls.Button.pas). Em um DIB opaco, finalize formas e texto antes de apresentar. `BitBlt` com `SRCCOPY` exige composição prévia.
- Condicione `csOpaque` e o tratamento de `WM_ERASEBKGND` à cobertura real, inclusive na primeira exibição e durante resize. Verifique a causa antes de adicionar buffers. Evite desenho imediato em cascata, alterações de layout, `ProcessMessages` ou nova invalidação dentro do painter.

## Investigar uma transição

1. Fixe tamanho, tema, DPI, fonte, monitor e dados. Reproduza a ação no [Demo oficial](../../../demo/Demo.dproj). Diferencie flash de fundo, disputa de pintura, cache antigo, acúmulo de alpha e processamento lento.
2. Correlacione as mensagens e os responsáveis pela região com o primeiro quadro incorreto. Observe antes, durante e depois, inclusive após o tempo de hover. Quando necessário, acrescente instrumentação em memória ao próprio Demo. Meça preparação, desenho e apresentação separadamente.
3. Para a barra de título, use [CheckHoverRouting e CheckPointerHover](../../../demo/Demo.ValidacaoJanela.pas). A opção `-validar-skia -capturar -hover-janela` movimenta o ponteiro em sessão interativa. Confira também arraste, saída, modal e maximização. Esse caso cobre a moldura.
4. Repita a sequência após o ajuste. Registre amostras, limites da captura e o resultado observável. Uma imagem estática ou o sucesso do build isoladamente não demonstra ausência de flicker.
