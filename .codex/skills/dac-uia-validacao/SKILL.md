---
name: dac-uia-validacao
description: "Verificar UI Automation no Demo oficial DAC. Incluir casos no cliente COM, testar ações e eventos, investigar erros por HRESULT e distinguir aprovação completa, coleta de base e reversão."
---

# Prova de UI Automation na DAC

Use apenas o [Demo oficial](../../../demo/Demo.dproj). O [cliente COM](../../../demo/Demo.ValidacaoUIA.Cliente.pas) e a [bateria](../../../demo/Demo.ValidacaoUIA.pas) pertencem ao próprio executável. Use o [procedimento do manual](../../../docs/desenvolvimento/05-uia-validacao.md) para reproduzir, alterar ou interpretar os casos.

## Antes e depois da mudança

- Localize o caso na [matriz](../../../docs/desenvolvimento/06-referencia.md) e confira instância, página, classe e ID no DFM atual. Se a alteração não afeta a semântica, explique por que a cobertura existente serve. Inclua ou ajuste o caso antes de concluir uma mudança que afete o contrato.
- Verifique tipo, nome, padrão esperado e padrão indevido. Para ações, prove o efeito real, uma recusa e a restauração. Para conteúdo estático, prove a leitura e a ausência de comandos indevidos. Verifique foco, ponto e navegação quando aplicáveis.
- Execute as chamadas UIA na thread MTA do cliente. Restrinja `Synchronize` ao acesso VCL. Aguarde efeitos assíncronos com prazo. Para eventos, compare emissão e entrega após mudança real e atribuição repetida. Remova a assinatura e restaure o estado em `finally`. Teste referências antigas após descarte ou troca de registro.
- Para classe nova, alinhe `Targets`, `Classes`, `Cases`, `Pages` e `Types` com `CheckCase`. Revise totais e marcadores em `Execute`, `Finish` e `Invoke-DacUIA`. Se crescer a galeria, reveja `Capture`, contagem de abas e navegação. Uma nova variante pode ampliar o caso da classe atual.

## Aceite

Use `.\tools\build-oficial.ps1 -Validar -ValidarUIA` quando a mudança exigir a matriz completa. Para uma passagem Release, acrescente `-Config Release`. O [script](../../../tools/build-oficial.ps1) executa a regressão e a automação em processos sequenciais. Evite misturar `-validar-skia` e `-validar-uia` em uma chamada.

Confira código de saída, PID da primeira linha, modo, tema, DPI e última linha do log da execução. `BASE UIA` e `PASS UIA REVERSAO` verificam cenários próprios. `UIA PARTIAL` não aprova a bateria. Exija zero falhas e `PASS UIA N/N` com a contagem vigente na rodada completa. Informe caso, primeira falha e efeito observado sem registrar valores sensíveis. Diferencie COM, entrada física e avaliação humana no Narrador.
