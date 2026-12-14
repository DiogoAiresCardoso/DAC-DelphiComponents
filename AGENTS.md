# DAC Delphi Components

## Instruções permanentes do projeto

**Testar exclusivamente no Demo oficial.** Use [demo/Demo.dproj](demo/Demo.dproj) e seu único executável `Demo.exe`. Incorpore todas as verificações ao próprio Demo. Não crie, compile nem execute outros aplicativos, projetos de teste, cópias instrumentadas, demos auxiliares ou consumidores externos para validar esta suíte. Os pacotes oficiais podem ser compilados como bibliotecas. Esta regra vale também quando uma skill, exemplo ou roteiro anterior indicar outra bancada.

Em toda tarefa neste repositório, leia e aplique as duas skills de motor e auditoria. As skills obrigatórias deste arquivo valem mesmo sem menção explícita. Quando o catálogo não as listar, abra os respectivos `SKILL.md` pelos links locais.

1. [`$dac-motor-skia`](.codex/skills/dac-motor-skia/SKILL.md) orienta a arquitetura e a preparação do trabalho.
2. [`$dac-auditoria-skia`](.codex/skills/dac-auditoria-skia/SKILL.md) identifica o comportamento atual, define as verificações antes de uma mudança e avalia o resultado.

A [referência do motor Skia](.agents/PREMISSAS_MOTOR_RENDERIZACAO_SKIA.md) é a fonte normativa deste projeto para renderização. Consulte as premissas do §2, os critérios do §20 e as seções pertinentes à tarefa. Distinga obrigações, sugestões de nomes e extensões condicionais. A adoção é incremental, inclusive nos componentes existentes.

Aplique as verificações ao escopo pedido. Em trabalhos sem impacto gráfico ou de compatibilidade, basta identificar essa condição. Em análises, preserve os fontes. Uma divergência encontrada não autoriza uma migração automática.

## Criação e manutenção de componentes

**Sempre leia e aplique também as seis skills abaixo** ao criar, corrigir, estender, refatorar ou revisar componentes DAC. A regra inclui mudanças indiretas em bases, tokens, desenho, janelas, acessibilidade, registros ou pacotes que afetem os controles. Vale para todas as famílias, inclusive as árvores. Comece pelo contrato e defina as provas antes de alterar o código.

| Skill obrigatória | Decisão no trabalho |
|---|---|
| [`$dac-ciclo-componente`](.codex/skills/dac-ciclo-componente/SKILL.md) | Identificar a classe, os consumidores, o comportamento a preservar e o primeiro caso no Demo. |
| [`$delphi-vcl-stylehook-design-system`](.codex/skills/delphi-components/SKILL.md) | Integrar o controle à VCL, ao designer, ao tema e ao texto nativo. |
| [`$dac-cintilacao`](.codex/skills/dac-cintilacao/SKILL.md) | Verificar a responsabilidade por região, a invalidação e a estabilidade durante as transições. |
| [`$dac-uia-provedor`](.codex/skills/dac-uia-provedor/SKILL.md) | Definir ou preservar identidade, tipo, padrões, ações, limites, estados e notificações acessíveis. |
| [`$dac-uia-validacao`](.codex/skills/dac-uia-validacao/SKILL.md) | Confrontar o contrato com o cliente COM do Demo e verificar efeitos, recusas e referências antigas. |
| [`$dac-entrega-componentes`](.codex/skills/dac-entrega-componentes/SKILL.md) | Conferir registro, pacotes, galeria, cobertura, compatibilidade e reversão. |

Use o [manual de desenvolvimento](docs/desenvolvimento/README.md) como referência de execução. Consulte os capítulos relacionados à mudança. Na criação, cubra o percurso da primeira regra ao aceite. Na manutenção, avalie o impacto em cada área, preserve o que continua válido e verifique o contrato afetado. Registre o que foi observado e o que ficou pendente. Mantenha o [índice das skills](.codex/skills/INDEX.md) e as instruções correspondentes alinhados quando o fluxo mudar.

## Independência dos estilos globais

- O Demo usa o estilo do sistema. Mantenha o projeto e seus recursos livres de estilos VCL incorporados. O botão de tema alterna apenas o modo do Design System DAC. A biblioteca preserva o estilo escolhido pela aplicação consumidora.
- O Skia desenha as formas e os ícones. O Windows mede e exibe os textos da interface. O Design System DAC resolve as cores e os estados. Proteja as cores dos rótulos internos contra o estilo VCL e a reaplicação de tema nos contêineres.
- Mantenha o desenho normal independente de StyleHook. Os dois registros de compatibilidade tratam as barras de DBGrid e ScrollContainer. Para acrescentar outro, identifique a região, demonstre por que o caminho normal é insuficiente e verifique a exclusividade da pintura no Demo.

## Relação com a suíte

- Os exemplos `MaxUI` e o catálogo de 15 famílias são referências históricas. Confirme o inventário vigente em [Design.Register](Source/DesignTime/DAC.Components.Design.Register.pas), [Controls.Register](Source/Controls/DAC.Components.Controls.Register.pas), `Package/` e no [Demo](demo/Demo.Principal.dfm). Diferencie classes de paleta, auxiliares do streaming e casos de automação.
- Preserve os contratos públicos `TDAC*`, o streaming DFM e o editor nativo. Não crie um segundo motor paralelo nem imponha uma nova hierarquia para compartilhar desenho.
- O [diagnóstico de adoção](docs/arquitetura/motor-renderizacao-skia.md) registra a situação na data indicada. Reconfirme os caminhos e evidências no checkout atual antes de usá-los para decidir uma alteração.
