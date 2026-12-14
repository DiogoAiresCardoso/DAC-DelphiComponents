[Manual](README.md) · [Anterior](04-uia-provedor.md) · 5 de 7 · [Próximo](06-referencia.md)

# Como provar que UI Automation funciona

A pergunta de aceite para `demoCheck` é concreta. O cliente consegue localizar a caixa correta, obter `Toggle`, mudar o valor uma vez, observar a mudança, restaurar o estado e rejeitar `Invoke`? O fato de o elemento existir na árvore comprova apenas a primeira parte.

## 1. Execute a bateria oficial

Use PowerShell na raiz do repositório, em uma sessão interativa com a galeria visível. Aguarde cada execução terminar. O [build oficial](../../tools/build-oficial.ps1) prepara as pastas, compila os pacotes e o [Demo](../../demo/Demo.dproj) e valida as saídas.

```powershell
.\tools\build-oficial.ps1 -Validar -ValidarUIA
```

Para uma passagem só em Release, use `-Config Release`. `-Validar` executa a regressão da galeria. `-ValidarUIA` chama o mesmo Demo em processos sequenciais com opções diferentes. Na inicialização, `-validar-uia` tem precedência sobre `-validar-skia`. Execute os modos separadamente.

| Fase | Argumentos do Demo, além de `-validar-uia` | Resultado exigido | Registro preservado pelo script |
|---|---|---|---|
| Referência sem DAC UIA | `-uia-base` | `BASE UIA` | `ValidacaoUIA-base.log` |
| Exclusão da família de botões | `-uia-sem-botoes` | `PASS UIA REVERSAO` | `ValidacaoUIA-reversao.log` |
| Barra nativa, Release | `-uia-completo -janela-nativa` | `PASS UIA 32/32` | `ValidacaoUIA-nativa.log` |
| Sem gerenciador da barra, Release | `-uia-completo -janela-sistema` | `PASS UIA 32/32` | `ValidacaoUIA-sistema.log` |
| Tema escuro | `-uia-completo -uia-escuro` | `PASS UIA 32/32` | `ValidacaoUIA-escuro.log` |
| Tema claro | `-uia-completo` | `PASS UIA 32/32` | `ValidacaoUIA.log` |

- Na base, o botão de referência é observado como `Pane` 50033 e as abas conservam `Tab` 50018. A reversão verifica o botão como painel e o checkbox ainda como `CheckBox` 50002. Nesses modos, a contagem de casos completos pode ser zero.
- `-validar-uia` sozinho funciona como diagnóstico. `UIA PARTIAL` com código de saída zero não aprova a bateria completa. Não misture base, reversão e modo completo.
- O executável reescreve `ValidacaoUIA.log` nas execuções fora da base. **É o script que guarda as cópias por cenário.** Com `-evidencias-locais`, o diretório de trabalho recebe os arquivos. Sem essa opção, ficam ao lado do executável.
- Os registros do script ficam em `Build\Provenance\Demo\Win32\Debug` e `Build\Provenance\Demo\Win32\Release`. `ValidacaoSkia.log` deve terminar em `PASS Demo` quando a regressão foi solicitada.

## 2. Confira um processo e o caso do checkbox

Após o build, esta receita executa somente o Demo Release em tema claro e substitui o log claro anterior. O PowerShell inicia e confere o processo. Toda a interação com UIA é feita dentro do Demo.

```powershell
$exe = (Resolve-Path '.\Build\Exe\Win32\Release\Demo.exe').Path
$pasta = (Resolve-Path '.\Build\Provenance\Demo\Win32\Release').Path
$processo = Start-Process -FilePath $exe -WorkingDirectory $pasta -PassThru `
  -WindowStyle Normal -ArgumentList '-validar-uia -uia-completo -evidencias-locais'
if (-not $processo.WaitForExit(120000)) {
  throw "Demo ainda aberto. Verifique a janela do PID $($processo.Id)."
}
$arquivo = Join-Path $pasta 'ValidacaoUIA.log'
$linhas = Get-Content -LiteralPath $arquivo -ErrorAction Stop
if (($processo.ExitCode -ne 0) -or
    ($linhas[0] -ne "Demo UIA Win32 pid=$($processo.Id)") -or
    ($linhas[-1] -ne 'PASS UIA 32/32')) {
  throw "Verifique o PID e a primeira falha em $arquivo"
}
$linhas | Select-String -Pattern '^case=1\.2 |^target=demoCheck |^toggle events=|^PASS TDACCheckBox |^ms=|^PASS UIA '
```

Exemplo real do registro em 14 de dezembro de 2026, Win32 Release, barra DAC, tema claro, 96 PPI. Os trechos do caso e do fim da execução estão reunidos abaixo. O tempo e a direção da alternância podem variar.

```text
case=1.2 class=TDACCheckBox
target=demoCheck type=50002 expected=50002
patterns= 10015
toggle events=1 raised=1 on=1 off=0
PASS TDACCheckBox ms=177
ms=4719 passed=32 failed=0
PASS UIA 32/32
```

A primeira linha do arquivo contém o PID e precisa corresponder ao processo iniciado. Em seguida, confira janela, escala, configuração e tema. `target` identifica a instância do DFM. `type` deve bater com `expected`. A lista `patterns` descreve os padrões pesquisados na raiz. Pode ficar vazia em um grupo cujo editor e ações estejam nos filhos. Veja a [referência classe a classe](06-referencia.md).

Para `demoCheck`, 10015 é `Toggle`. O teste também exige ausência de `Invoke` 10000. `raised` conta emissões do provedor para a propriedade 30086 durante a observação. `events` conta entregas recebidas pelo cliente. `on` e `off` indicam a direção. O resumo exige zero falhas. Um caso individual aprovado não substitui o marcador final.

## 3. Entenda o que o cliente realmente faz

O [cliente COM](../../demo/Demo.ValidacaoUIA.Cliente.pas) contém os contratos usados pela [bateria](../../demo/Demo.ValidacaoUIA.pas). O cliente evita consultar a própria interface a partir da thread da janela. Consulte a [orientação de threading da Microsoft](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-threading).

1. `ValidateUIA` inicia `TGalleryClient` e mantém o processamento de mensagens da VCL. `Execute` inicializa COM em MTA e tenta criar `CUIAutomation8`, com alternativa `CUIAutomation`. Libera a interface antes de `CoUninitialize`.
2. `Capture` ativa cada página no contexto da VCL e percorre as visões Raw, Control e Content pelo cliente. Raw inclui a estrutura bruta, Control filtra controles e Content representa o conteúdo exposto. A contagem registra o cenário. Uma árvore vazia exige investigação.
3. `RunCases` sincroniza o acesso ao formulário, seleciona a página e exige que o nome do DFM tenha a classe prevista. `Target` obtém a janela já alocada e chama `FromHandle` no cliente.
4. `CheckCase` compara tipo e, em geral, `AutomationId`. As abas nativas e o serviço de backdrop têm tratamento próprio. `Child` percorre os filhos diretos na visão Raw. Para um neto, navegue por cada pai ou use uma busca com escopo definido.
5. `Require` registra a condição que falhou. O tratamento de exceções preserva o HRESULT ou a classe da exceção sem gravar valores dos campos. `Finish` define a saída e encerra o Demo.

### Prove o efeito por dois caminhos

Para um checkbox, o caso instalado alterna e restaura pelo padrão. `CheckNotification` observa separadamente uma mudança originada pela VCL. O teste assina a propriedade no ancestral Raw, muda `Checked` uma vez e repete a mesma atribuição. Aguarda a entrega com prazo e exige uma emissão e uma entrega. Retira a assinatura em `finally` e restaura o valor.

Na investigação original, assinar diretamente no elemento dentro do mesmo processo produziu duas entregas para uma emissão. A opção pelo ancestral e as limitações constam no [guia de implementação](../arquitetura/implementacao-uiautomation-dac.md). Ao investigar duplicidade, compare os dois contadores antes de alterar a lógica do componente.

O recorte a seguir é uma **extensão sugerida** para `TGalleryClient.CheckCase`. Acrescenta uma confirmação na propriedade VCL, independente da leitura do provedor. Pressupõe `E` localizado para o caso binário, `T: IUIAutomationTogglePattern`, `Old: Integer` e `OK: Boolean`. A leitura VCL acontece dentro de `Synchronize`.

```pascal
Require(E.Pattern(10000) = nil, 'unexpected Invoke');
T := E.Pattern(10015) as IUIAutomationTogglePattern;
Old := T.State;
Require(Old in [0, 1], 'binary initial state');
try
  T.Toggle;
  Synchronize(procedure
    begin
      OK := FForm.demoCheck.Checked = (Old = 0);
    end);
  Require(OK and (T.State = 1 - Old), 'toggle mismatch');
finally
  Synchronize(procedure
    begin
      FForm.demoCheck.Checked := Old = 1;
    end);
end;
Require(T.State = Old, 'restore');
```

Evite chamar `T.State`, `Invoke` ou outro método COM de UIA dentro do bloco sincronizado. Ele deve apenas acessar a VCL ou copiar dados simples. Faça a assinatura e a retirada de eventos na mesma thread do cliente. Um manipulador de evento atualiza contadores seguros e retorna prontamente.

### Inclua falhas que um teste superficial perderia

| Contrato | Prova de funcionamento | Contraprova |
|---|---|---|
| Botão | Localize pelo HWND, confirme nome, ponto, foco e efeito externo do comando. | Em carregamento, impeça a ação. Após o botão se destruir, a referência antiga deve falhar. |
| Editor | Consulte grupo e filho. Compare os nomes e preserve a edição. | Tente ler senha por propriedade e por padrão. Qualquer valor revelado reprova o caso. |
| Rádio | Selecione duas vezes e confirme o estado do alvo e dos irmãos conforme a regra da aplicação. | `Toggle` indevido ou mudança inesperada do irmão indica divergência. |
| Slider | Escreva um valor permitido e leia o resultado. | Rejeite fração em passo inteiro e valor fora da faixa. Confirme que o valor anterior ficou intacto. |
| Dados | Leia célula e posição da origem antes e depois. Execute uma ação com efeito verificável. | Mude a página e tente usar a ação antiga. O novo registro deve permanecer intocado. |
| Elemento virtual | Consulte retângulo, pai, vizinhos e alvo pelo ponto. | Depois de rolar, confirme que o ponto antigo já não executa a ação anterior. |

A tabela orienta casos adicionais. Consulte a [matriz das provas existentes](06-referencia.md) para distinguir o que já é exigido. Para `Invoke`, espere a mudança observável com prazo e verifique a quantidade de execuções. Um atraso fixo isolado pode esconder falhas ou produzir resultados instáveis.

## 4. Como incluir o próximo caso

Exemplo de manutenção para a **33ª classe**, se a paleta crescer. Uma variante da mesma classe normalmente pede mais asserções no caso existente.

1. Faça a integração do [capítulo 7](07-entrega.md). Use uma instância nomeada e visível do novo controle no DFM oficial. Escolha um estado inicial determinístico e a página correta.
2. Em `Demo.ValidacaoUIA.pas`, atualize em conjunto `Targets`, `Classes`, `Cases`, `Pages` e `Types`. Os vetores dos casos partem de 1. Os números de páginas partem de 0. `Types` fica dentro de `CheckCase`. Mantenha a posição alinhada em todos os vetores.
3. Acrescente a lógica da nova posição em `CheckCase`. Tipos e IDs corretos sozinhos podem deixar um caso passar sem testar a ação. Confira também estados, ações proibidas, retorno, eventos relevantes, mudança de pai e restauração. Se precisar de outra interface do cliente, declare o contrato correto em `Demo.ValidacaoUIA.Cliente.pas`.
4. Atualize os limites dos vetores, a comparação `FPassed = 32` em `Execute`, a condição `FPassed <> 32` em `Finish` e o marcador completo. Ajuste também `Invoke-DacUIA` no script, a receita deste manual, o índice da galeria e o resumo do validador Skia. Prefira derivar os totais do catálogo quando fizer essa alteração no código.
5. Se acrescentar uma página, revise `Capture` com seu intervalo `0..10`, a asserção de 11 abas em `CheckCase`, os índices de navegação, as demonstrações e as verificações do formulário. Uma classe nova pode caber em uma página existente.
6. Faça uma contraprova temporária na própria rotina do Demo. Mude apenas uma expectativa do novo caso e exija uma falha com o alvo correto, saída não zero e ausência do marcador de sucesso. Restaure a expectativa, recompile e execute a matriz completa. Não publique a falha provocada.

## 5. Localize falhas rapidamente

| Sintoma | Inspeção prioritária |
|---|---|
| Arquivo anterior ainda termina em PASS | Compare PID, diretório de trabalho, configuração e código de saída. Garanta que o processo novo terminou. |
| `no window`, `missing page` ou `wrong DFM binding` | Confira página ativa, janela alocada, dono do componente, `Name` e classe carregada do DFM. |
| `Pane` no lugar de `Button` | Veja `-uia-base`, `-uia-sem-botoes`, ordem de ativação, `CreateWnd`, exclusões, carga de UIAutomationCore e associação após recriar o HWND. |
| Tipo certo, padrão ausente | Inspecione `Patterns`, `GetPatternProvider`, ações condicionais e o nível da árvore. O editor pode ser um filho. |
| `E.Id` incorreto ou alvo errado em `FromPoint` | Compare IDs de irmãos, origem cliente, limites em tela, recorte do pai, ordem dos fragmentos e DPI. |
| `80040200` | Elemento desabilitado. Confira autorização herdada, visibilidade e estado de carregamento. |
| `80040201` | Elemento indisponível. Após descarte ou revisão nova, é a resposta esperada para uma referência antiga. Busque o novo alvo para continuar. |
| `80131509` ou `80070057` | Investigue operação inválida, leitura, faixa, passo, argumentos ou uma folha sem expansão. |
| `raised=0` ou `events=0` | Confira assinatura antes da alteração, modelo inicial, ouvintes, sinalização, comparação entre estados e tempo de espera. |
| Modal congela | Procure chamada COM na thread VCL ou espera bloqueante da janela pelo cliente. Confirme o efeito do comando enfileirado e o cancelamento do diálogo. |

Para fechar o diagnóstico, registre revisão, classe, ID de caso, modo, tema, DPI, resultado esperado, resultado observado e a primeira falha. O Demo comprova os cenários integrados. O uso humano com tecnologia assistiva, IME, teclado físico e outras escalas merece registro separado.
