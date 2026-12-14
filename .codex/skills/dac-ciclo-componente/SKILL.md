---
name: dac-ciclo-componente
description: "Criar, manter ou revisar um componente Delphi VCL da DAC. Definir o contrato público, preservar o DFM e investigar criação sem Parent, foco, navegação, edição, eventos ou destruição."
---

# Ciclo de vida de um componente DAC

Siga o [contrato e o roteiro de montagem](../../../docs/desenvolvimento/01-componente.md). Trabalhe no escopo pedido e use exclusivamente o [Demo oficial](../../../demo/Demo.dproj) para as provas da suíte.

## Antes de escrever código

- **Criação**. Identifique a ação, o valor confirmado, a origem dos dados, o estado inicial e quem pode modificá-lo. Verifique se uma variante da família existente resolve a necessidade. Escolha a base pela semântica exigida, incluindo editor, foco e páginas nativas. O seletor do manual é um exemplo.
- **Manutenção**. Parta da instância real no [DFM](../../../demo/Demo.Principal.dfm) e siga o caminho até a unit, a base, os descendentes e o evento consumidor. Identifique quem tem foco e quem recebe a mensagem. Registre o caso anterior, o efeito desejado e uma condição que deve permanecer inalterada. Preserve nomes, assinaturas, ordem dos enums persistidos, `default`, `stored` e sequência dos eventos.
- Para uma correção, acrescente ou ajuste a prova no [validador do Demo](../../../demo/Demo.ValidacaoSkia.pas) e reproduza o defeito antes da alteração quando possível. Para uma classe inédita, ligue a declaração mínima ao Demo e prove a regra ainda ausente. Se o pedido for de análise, apresente o diagnóstico sem editar os fontes.

## Construção e entrada

1. Diferencie `Owner` de `Parent`. Antecipe mensagens durante o construtor e a leitura de propriedades. Faça setters idempotentes. Em `Loaded`, reconcilie dependências sem presumir que a janela já existe.
2. Trate a edição parcial separadamente do valor confirmado. Centralize a autorização e a mutação. Preserve a diferença entre mudança programática, clique e comando de teclado. Respeite a tecla consumida, a leitura, o carregamento e as permissões do vínculo.
3. Teste alvo e legenda, foco por Tab, soltar fora, perda de captura e cancelamento quando aplicáveis. Em controles compostos, evite o mesmo comando no filho e no pai. Um callback pode destruir o remetente ou abrir um modal.
4. Reconecte recursos por HWND em `CreateWnd`. Antes de destruir, encerre timers e observadores, desfaça referências externas e libere os recursos na ordem de dependência. Confira recriação, troca de pai e ida e volta do DFM.

Use `CheckDesignerDFM`, `CheckDetachedTabs` e `CheckStreaming` como referências. Registre qual caso exercitou a mudança e quais contratos continuam pendentes de prova.
