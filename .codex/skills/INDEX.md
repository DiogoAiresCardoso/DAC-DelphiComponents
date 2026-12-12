# Recursos do Codex deste repositório

Esta é a pasta única para skills, memórias e conhecimento estruturado do
Codex neste checkout.

## Motor de renderização da DAC

O [AGENTS.md](../../AGENTS.md) orienta o uso conjunto das duas skills em toda tarefa deste projeto.

- [dac-motor-skia](dac-motor-skia/SKILL.md) aplica as [premissas de renderização](../../.agents/PREMISSAS_MOTOR_RENDERIZACAO_SKIA.md) à arquitetura e à migração incremental.
- [dac-auditoria-skia](dac-auditoria-skia/SKILL.md) compara o caminho de pintura com as premissas e orienta os testes exclusivos no [Demo oficial](../../demo/Demo.dproj).

## Estrutura

- `delphi-components/` e `maxxrural-delphi/`: skills autocontidas; cada pasta
  mantém seu `SKILL.md` e os respectivos recursos.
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
