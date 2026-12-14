---
name: dac-uia-provedor
description: "Implementar ou revisar provedores de UI Automation nos componentes DAC. Escolher tipos e padrões UIA, combinar editores Windows e fragmentos virtuais e manter identidade, comandos e notificações."
---

# Semântica dos componentes DAC

Defina desde o início como localizar, consultar e operar o elemento. Na manutenção, compare a árvore e os efeitos existentes com a [matriz por família](../../../docs/desenvolvimento/06-referencia.md) e o código atual. Avalie também alterações aparentemente visuais que mudem limites, visibilidade, foco ou nomes. Preserve o comportamento público e valide exclusivamente no [Demo oficial](../../../demo/Demo.dproj).

## Escolher o provedor

- Se a janela nativa já satisfaz o contrato, preserve o provedor. Nas abas, verifique `Tab.Selection` e `TabItem.SelectionItem`. Nos campos, descreva o grupo e use `DacUIANativeLabel` quando o host e o editor já tiverem HWND. Refaça a ligação na recriação e ao mudar o rótulo.
- Para uma janela DAC desenhada, associe o descritor da família em `CreateWnd` após `inherited`. Veja `DacUIAAttach(Self, DescribeSelector)` em [TDACCheckBox](../../../Source/Controls/DAC.Components.Controls.CheckBox.pas). Reutilize [UIA.Host](../../../Source/Windowing/DAC.Components.UIA.Host.pas) e [UIA.Interop](../../../Source/Windowing/DAC.Components.UIA.Interop.pas). Mantenha a configuração da aplicação antes da criação dos formulários. Preserve a ativação opcional e a exclusão por família.
- Para uma parte interativa sem HWND, use `M.Add` no [modelo](../../../Source/Core/DAC.Components.Accessibility.Model.pas) da janela que a contém. Informe retângulo cliente em pixels, pai e chave única. O modelo soma a origem. Confira o recorte e a ordem dos filhos por ponto. Evite duplicar um filho nativo ou inventar uma janela para um serviço.

## Ligar a operação ao estado

1. Escolha tipo e padrões pela ação. Distinga botão de comando, alternância, seleção, faixa e leitura. Consulte o [mapa de padrões e exemplos](../../../docs/desenvolvimento/04-uia-provedor.md). Separe o ID estável do nome legível. Nunca exponha senhas em valores, ajuda, erros ou logs.
2. Combine a autorização recebida dos ancestrais com as restrições locais. Resolva o estado antes de adicionar filhos. Descrever elementos não altera dados, cursor, foco ou layout.
3. Encaminhe `Act` à operação existente. Revalide permissão, alvo e revisão. Uma ação `Invoke` pode ser despachada depois de uma mudança de página. Mude chave ou identidade se o registro mudar e descarte referências antigas.
4. Sinalize mudanças efetivas por `DacUIAChanged` fora da pintura. Confira `THost.Diff`, ciclo do HWND e comportamento após destruição. Defina com a [validação UIA](../dac-uia-validacao/SKILL.md) a prova de efeito, recusa e notificação aplicável.
