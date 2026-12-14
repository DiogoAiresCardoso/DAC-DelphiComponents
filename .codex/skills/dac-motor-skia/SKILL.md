---
name: dac-motor-skia
description: "Aplicar a arquitetura do motor Skia de DAC-DelphiComponents ao analisar, projetar, criar ou migrar componentes Delphi VCL, desde o estado e a geometria até os painters, composição e apresentação."
---

# Motor de renderização da DAC

Teste exclusivamente no [Demo oficial](../../../demo/Demo.dproj). Integre as verificações ao próprio Demo. Não gere outros aplicativos de validação. Os pacotes oficiais continuam sendo alvos de compilação.

Use as [premissas do projeto](../../../.agents/PREMISSAS_MOTOR_RENDERIZACAO_SKIA.md), em especial §§2 e 20. Aplique só os contratos afetados. Se a tarefa não toca desenho, interação ou compatibilidade, conserve esses limites sem ampliar o escopo.

Na criação e manutenção de componentes, aplique também as skills obrigatórias do [AGENTS.md](../../../AGENTS.md). Consulte [renderização e texto](../../../docs/desenvolvimento/02-renderizacao.md) para escolher a superfície, os tokens e a fronteira de DPI. O Windows mede e apresenta o texto da interface.

## Antes de propor código

- Identifique o componente, os descendentes e quem hospeda cada região. Consulte §§14–16 e confirme `.dproj`, `.dpk`, `uses`, registros e a versão local de `System.Skia` e `Vcl.Skia`. O nome de uma unit ou o registro de um hook não demonstra seu uso.
- Rastreie o caminho com [`$dac-auditoria-skia`](../dac-auditoria-skia/SKILL.md) e preserve o comportamento observado com testes antes de migrar (§§17–19). Em uma comparação, entregue evidências e propostas separadas. Em implementação, delimite a fatia, seus consumidores e como reverter.
- Reaproveite `Source/DesignSystem`, `Source/Core` e `Source/Skia` quando os contratos servirem. Para cada unit tocada defina uma responsabilidade, entradas, saídas, dependências e verificação. Os nomes do §3 são ilustrativos. Conserve namespaces, encoding e API pública.

## Preparar uma vez e compartilhar

1. O controle captura propriedades e estado. O resolvedor aplica tokens e precedência **por atributo**, preservando combinações de foco, validação, leitura, disponibilidade e carregamento (§10). Verifique `TDACFieldStateResolver` e `TDACFieldChromeResolver` antes de repetir regras.
2. Separe configuração pública dos parâmetros prontos. Valide números finitos, dimensões, opacidade e combinações. Publique um plano estável por quadro. Uma reconstrução sob demanda é válida quando não muda o controle (§§4–5).
3. Resolva caixa, contornos externo e interno, conteúdo, limites visuais e alvos de interação na mesma geometria (§6). Normalize raios adjacentes proporcionalmente, derive os internos por lado e represente interior vazio sem inverter retângulos. Invalide a união dos limites visuais anteriores e novos no host.
4. Declare unidade, origem, recorte e transformação em cada fronteira (§12). Prefira unidades lógicas a 96 DPI. Preserve pixels físicos coerentes em buffers existentes. Confira a transformação já aplicada pelo `TSkPaintBox`, o DPI da janela, a origem do filho e a conversão inversa do mouse. Aplique escala uma vez.

## Desenhar e apresentar

- Monte as dependências fora do `Paint`. O núcleo aceita RTL e Skia, canvas `ISkCanvas` emprestado durante a chamada, geometria final, aparência resolvida e recursos preparados. Mantenha VCL, HWND, StyleServices, acesso a dados e instalação de fontes no lado de preparação ou adaptação. Não retenha o canvas.
- Use units distintas para fundo e borda. Ambas consomem a mesma geometria e nenhuma chama a outra. O compositor ordena operações conforme a família e explicita a posição de filhos nativos. Desenho não agenda atualização, altera layout ou estado, dispara eventos, cria janelas, consulta relógio ou faz I/O.
- O **fundo** (§7) preserva o destino quando o preenchimento está ausente, a área é vazia ou a opacidade é zero. O host limpa e recompõe a superfície. Defina se a cor cobre a área sob a borda e como lidar com transparência. Comece com sólido e nenhum. Adicione gradiente só com uso real, stops validados e política para eixo degenerado.
- Na **borda** (§8), largura zero indica ausência daquele lado. Separe hairline explícita. Considere inicialmente borda interna sólida, uniforme ou por lado, cor única e raios por canto. Trate espessura excessiva e alpha parcial sem sobrepor cantos. O foco recebe geometria e operação próprias.
- Para **conteúdo e recursos** (§§9, 11 e 13), meça e apresente texto pelo mesmo mecanismo ou demonstre equivalência. Preserve o editor, caret, seleção, IME e semântica. Prepare SVG, fontes e imagens fora da pintura frequente. Documente proprietário, validade, chave, limite e invalidação dos caches justificados por medição. Restaure clip e matriz em `finally` e isole paints e SVGs mutáveis. Separe alpha da cor, opacidade local e de grupo.
- Na **integração VCL** (§§14–16), converta cores na fronteira e documente o formato de pixels. O host administra buffer e apresentação. Caminho normal e hook localizado, quando ativo, devem consumir os mesmos serviços, com um responsável por região. Preserve o designer sem `Parent`, defaults, `stored`, `Loaded`, eventos, automação e packages. Migre o próximo consumidor após provar equivalência na fatia atual.
