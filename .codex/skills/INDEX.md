# Recursos do Codex deste repositório

Esta é a pasta única para skills, memórias e conhecimento estruturado do
Codex neste checkout.

## Motor de renderização da DAC

O [AGENTS.md](../../AGENTS.md) orienta o uso conjunto das duas skills em toda tarefa deste projeto.

- [dac-motor-skia](dac-motor-skia/SKILL.md) aplica as [premissas de renderização](../../.agents/PREMISSAS_MOTOR_RENDERIZACAO_SKIA.md) à arquitetura e à migração incremental.
- [dac-auditoria-skia](dac-auditoria-skia/SKILL.md) compara o caminho de pintura com as premissas e orienta os testes exclusivos no [Demo oficial](../../demo/Demo.dproj).

## Criação e manutenção dos componentes DAC

O [AGENTS.md](../../AGENTS.md) determina o uso permanente das duas skills do motor em toda tarefa. Para criar ou manter componentes, leia e aplique também todas as skills desta tabela. Os capítulos do [manual](../../docs/desenvolvimento/README.md) aprofundam as decisões de cada etapa.

| Skill | Referência de trabalho |
|---|---|
| [dac-ciclo-componente](dac-ciclo-componente/SKILL.md) | [Contrato, DFM, eventos e ciclo de vida](../../docs/desenvolvimento/01-componente.md) |
| [delphi-vcl-stylehook-design-system](delphi-components/SKILL.md) | [Integração VCL, desenho e texto](../../docs/desenvolvimento/02-renderizacao.md) |
| [dac-cintilacao](dac-cintilacao/SKILL.md) | [Prevenção e diagnóstico de flicker](../../docs/desenvolvimento/03-cintilacao.md) |
| [dac-uia-provedor](dac-uia-provedor/SKILL.md) | [Provedores e comandos](../../docs/desenvolvimento/04-uia-provedor.md) e [matriz das famílias](../../docs/desenvolvimento/06-referencia.md) |
| [dac-uia-validacao](dac-uia-validacao/SKILL.md) | [Provas do cliente COM no Demo](../../docs/desenvolvimento/05-uia-validacao.md) |
| [dac-entrega-componentes](dac-entrega-componentes/SKILL.md) | [Registro, build, aceite e reversão](../../docs/desenvolvimento/07-entrega.md) |

## Estrutura

- Cada pasta de skill mantém seu `SKILL.md` e os respectivos recursos. As skills DAC estão listadas acima. A pasta `maxxrural-delphi/` mantém as orientações específicas do MaxxRural.
- `memory/`: memórias operacionais, contratos por papel e arquivos `.okf`
  reutilizáveis.
- `knowledge/`: estudos, auditorias e demandas estruturadas em `.okf`.

## Catálogo de conhecimento

- `knowledge/dbgrid-design-system-reference.okf`: abstração tecnológica neutra
  da prancha MaxxRural de DbGrid, incluindo princípios, anatomia, densidades,
  variantes, estados, tokens, alinhamentos, comportamentos, lacunas e critérios
  de aceite.

Novos arquivos de memória ou `.okf` devem ser adicionados em `memory/` ou
`knowledge/`, conforme o papel do registro. Não recrie diretórios legados de
memória ou conhecimento fora desta pasta central.
