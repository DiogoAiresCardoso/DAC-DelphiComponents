---
name: dac-auditoria-skia
description: "Comparar o código da DAC às premissas Skia e verificar migrações de componentes VCL. Usar para mapear quem pinta, investigar divergências de pixels, DPI ou flicker e validar DFM, recursos, interação e desempenho."
---

# Auditoria do motor Skia da DAC

Leia as [premissas](../../../.agents/PREMISSAS_MOTOR_RENDERIZACAO_SKIA.md) e use os limites de [`$dac-motor-skia`](../dac-motor-skia/SKILL.md). Para uma tarefa sem impacto em renderização ou compatibilidade, verifique apenas o escopo e o resultado pedido. Não execute suítes VCL por rotina em mudanças de texto.

Nas mudanças de componentes, aplique o conjunto obrigatório do [AGENTS.md](../../../AGENTS.md). Confronte a [transição visual](../../../docs/desenvolvimento/03-cintilacao.md) e o [contrato de automação](../../../docs/desenvolvimento/05-uia-validacao.md) com o cenário afetado. Mantenha o estilo do sistema no Demo e avalie os modos claro e escuro da DAC.

## Reconstruir o caminho atual

1. Identifique revisão e mudanças locais. Use `Source/`, `Package/`, o Demo oficial e o binding escolhido. Exclua o starter e saídas de compilação dos totais da biblioteca.
2. Siga uma interação desde a alteração de estado até a tela. Registre para cada região quem invalida, limpa, desenha e apresenta, incluindo `WM_ERASEBKGND`, `Paint` ou `OnDraw`, `WM_NCPAINT`, hooks, herdados, filhos nativos e overlays. Verifique a condição de ativação. Distinga `AlphaBlend` de cópia opaca e identifique o dono da memória.
3. Procure chamadas diretas a `StrokeRoundRect` e `FillRoundRect`, preparação duplicada, uso de tema nos painters, retenção de canvas, agendamento, I/O e mutações durante o desenho. Confira os chamadores, `uses` indiretos e caminhos de exceção. Classifique cada uso pela finalidade antes de propor extração.
4. Para cada premissa aplicável registre situação, evidência com arquivo e método ou teste, efeito, ação e como verificá-la. Separe atendimento parcial, divergência reproduzida, risco estático e item sem evidência. Em auditoria geral responda ao §21 e justifique a primeira fatia. O [diagnóstico inicial](../../../docs/arquitetura/motor-renderizacao-skia.md) é uma referência histórica.

## Validar o contrato afetado

Antes de alterar código, caracterize o legado e escreva o teste da nova regra. Faça a menor mudança, refatore e repita a mesma verificação. Escolha casos dos §§7.4, 8.6, 17 e 18 conforme o risco.

- Teste invariantes independentes de geometria e pixels reais em destino conhecido. Inclua caixa vazia e pequena, raio extremo, larguras zero, fracionárias e assimétricas, interior vazio, alpha parcial e destino preservado. Verifique clip e matriz após exceção e a sequência gradiente → sólido → borda → texto quando suportada.
- Compare estados combinados, temas e fontes. Exercite escalas 96, 120, 144 e 192 PPI quando suportadas, transição de monitor, resize, estilo do sistema e correspondência entre desenho e hit test.
- Teste criação sem pai, DFM antigo, ida e volta dos valores persistidos, eventos, destruição e saldo de recursos. Para entrada, confira teclado, mouse, foco, edição e semântica exposta. Separe mensagens simuladas de interação física e de inspeção por automação.
- Registre ambiente, build, backend, fonte, dimensões, amostra e tolerâncias. Compare tempos de preparação, rasterização e apresentação, invalidações, memória e casos frios/aquecidos. Para flicker, correlacione captura temporal e sequência de pinturas. Preserve referências visuais para revisão.

## Demo oficial como único ambiente de teste

Realize todas as verificações no [Demo oficial](../../../demo/Demo.dproj). Não crie, compile nem execute outros aplicativos, projetos de teste, cópias ou demos auxiliares. A compilação de pacotes oficiais é permitida.

Para verificar a geometria, use o desenho em memória no próprio Demo. Exija 0 pixels na caixa vazia e 16 pixels internos e 0 externos na caixa 4 × 4 com borda de largura 8. Verifique também transparência e largura zero. Preserve o traço fino intencional da primitiva de baixo nível.

Registre ambiente, resultados e cenários pendentes. Não deduza compatibilidade binária ou ausência de cintilação da compilação.
