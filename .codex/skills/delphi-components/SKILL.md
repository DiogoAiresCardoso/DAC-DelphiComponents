---
name: delphi-vcl-stylehook-design-system
description: "Integrar componentes DAC à VCL, ao designer e ao Design System. Usar em controles compostos, texto nativo, entrada, tema, DPI, paleta e compatibilidade de barras de rolagem com StyleHook."
---

# Integração Delphi VCL da DAC

Siga o fluxo obrigatório do [AGENTS.md](../../../AGENTS.md), as [premissas de renderização](../../../.agents/PREMISSAS_MOTOR_RENDERIZACAO_SKIA.md) e o [manual de desenvolvimento](../../../docs/desenvolvimento/README.md). Use exclusivamente o [Demo oficial](../../../demo/Demo.dproj) para validar a suíte.

## Descobrir a base real

- Confirme a versão do Delphi, o binding de `System.Skia` e `Vcl.Skia`, os caminhos de compilação e os registros efetivos. O [script oficial](../../../tools/build-oficial.ps1) define as configurações suportadas pelo build da galeria.
- Siga o percurso do evento até o controle e seus filhos. Preserve os contratos públicos `TDAC*`, o DFM, as árvores, as referências externas, a navegação e os eventos. Mantenha o comportamento no runtime e as dependências de IDE no design-time.
- O modelo MaxUI de 15 famílias e os recursos de exemplo desta pasta são históricos. Não use o scaffold, a galeria ou os testes do modelo para montar ou validar a DAC.

## Integrar com o designer e a entrada

- Um controle pode ter `Owner` sem `Parent` ou estar em um painel desconectado. Em construtor, setters, `Resize` e streaming, use dimensões persistidas enquanto a hierarquia não permitir consultar a área cliente. Evite `HandleNeeded`, `BringToFront` e chamadas que criam HWND prematuramente. Confira o [roteiro de DFM](../../../docs/desenvolvimento/01-componente.md).
- Em componentes compostos, separe foco, teclado e destino do mouse. Um filho gráfico não deve engolir o clique nem duplicá-lo. Em abas, preserve a consulta de área no designer sem mudar a seleção por mera consulta.
- Preserve o editor nativo, a máscara, o caret, a seleção, IME, atalhos, clipboard e desfazer. Verifique digitação parcial, leitura, mensagens de erro, ajuda, adornos e permissão do vínculo. Reavalie a semântica acessível do filho ao recriar seu HWND.

## Tema, texto e apresentação

- Use o [Design System DAC](../../../Source/DesignSystem/DAC.Components.DesignSystem.ComponentStyle.pas) para resolver a superfície e os estados. Mantenha o foco perceptível e distinto do hover. Reavalie tema claro e escuro, validação, conteúdo, leitura e indisponibilidade em conjunto.
- Siga a [composição documentada](../../../docs/desenvolvimento/02-renderizacao.md). O Skia desenha formas e ícones. O Windows mede e exibe texto. Mantenha a cor dos rótulos internos sob controle da DAC. Revise `StyleElements`, `ParentFont` e `ParentColor` apenas nas regiões pertinentes. Preserve o estilo global do consumidor e o estilo do sistema no Demo.
- Compartilhe medidas entre layout, desenho, clique e automação. Aplique a transformação de DPI uma vez. Verifique os limites do foco, a largura efetiva dos glifos e a camada de texto após mudança de fonte.
- Mantenha o desenho normal independente de StyleHook. Os [registros de compatibilidade](../../../Source/Hooks/DAC.Components.Hooks.Register.pas) atendem às barras de DBGrid e ScrollContainer. Justifique qualquer nova exceção pela região e insuficiência do caminho normal. Restrinja-a à classe DAC, pareie registro e retirada e demonstre a exclusividade da pintura no Demo.
