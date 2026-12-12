# DAC Delphi Components

## Instruções permanentes do projeto

**Testar exclusivamente no Demo oficial.** Use [demo/Demo.dproj](demo/Demo.dproj) e seu único executável `Demo.exe`. Incorpore todas as verificações ao próprio Demo. Não crie, compile nem execute outros aplicativos, projetos de teste, cópias instrumentadas, demos auxiliares ou consumidores externos para validar esta suíte. Os pacotes oficiais podem ser compilados como bibliotecas. Esta regra vale também quando uma skill, exemplo ou roteiro anterior indicar outra bancada.

Em toda tarefa neste repositório, leia e aplique as duas skills locais, mesmo sem menção explícita. Se o catálogo ainda não as listar, abra os arquivos pelos links.

1. [`$dac-motor-skia`](.codex/skills/dac-motor-skia/SKILL.md) orienta a arquitetura e a preparação do trabalho.
2. [`$dac-auditoria-skia`](.codex/skills/dac-auditoria-skia/SKILL.md) identifica o comportamento atual, define as verificações antes de uma mudança e avalia o resultado.

A [referência do motor Skia](.agents/PREMISSAS_MOTOR_RENDERIZACAO_SKIA.md) é a fonte normativa deste projeto para renderização. Consulte as premissas do §2, os critérios do §20 e as seções pertinentes à tarefa. Distinga obrigações, sugestões de nomes e extensões condicionais. A adoção é incremental, inclusive nos componentes existentes.

Aplique as verificações ao escopo pedido. Em trabalhos sem impacto gráfico ou de compatibilidade, basta identificar essa condição. Em análises, preserve os fontes. Uma divergência encontrada não autoriza uma migração automática.

## Independência dos estilos globais

- O Demo usa o estilo do sistema. Mantenha o projeto e seus recursos livres de estilos VCL incorporados. O botão de tema alterna apenas o modo do Design System DAC. A biblioteca preserva o estilo escolhido pela aplicação consumidora.
- O Skia desenha as formas e os ícones. O Windows mede e exibe os textos da interface. O Design System DAC resolve as cores e os estados. Proteja as cores dos rótulos internos contra o estilo VCL e a reaplicação de tema nos contêineres.
- Mantenha o desenho normal independente de StyleHook. Os dois registros de compatibilidade tratam as barras de DBGrid e ScrollContainer. Para acrescentar outro, identifique a região, demonstre por que o caminho normal é insuficiente e verifique a exclusividade da pintura no Demo.

## Relação com a suíte

- Para componentes VCL, complemente com [`$delphi-vcl-stylehook-design-system`](.codex/skills/delphi-components/SKILL.md). Em conflitos sobre o motor, prevalecem as premissas acima. Os exemplos `MaxUI` e o catálogo de 15 famílias são referências do modelo inicial. O inventário real vem de `Source/`, `Package/`, demos e testes, incluindo as árvores já existentes.
- Preserve os contratos públicos `TDAC*`, o streaming DFM e o editor nativo. Não crie um segundo motor paralelo nem imponha uma nova hierarquia para compartilhar desenho.
- O [diagnóstico de adoção](docs/arquitetura/motor-renderizacao-skia.md) registra a situação na data indicada. Reconfirme os caminhos e evidências no checkout atual antes de usá-los para decidir uma alteração.
