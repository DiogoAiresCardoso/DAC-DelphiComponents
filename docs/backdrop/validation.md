# Validação do TDACBackdrop — 12/11/2026

Código e registro seguem a nomenclatura DAC. Nenhum package instalado na IDE
foi substituído. Alterações anteriores da paginação foram preservadas.

| Verificação executada | Resultado |
|---|---|
| `tools/test-backdrop.ps1` / Delphi Win32 32.0 (10.2 Tokyo) | 153 verificações passaram. |
| Clipping nativo, coordenadas negativas, cliente e janela inteira | Passou. |
| Movimento, ocultação/reapresentação, área zero e recriação de HWND | Passou por eventos, sem timer no componente. |
| Escalas VCL sintéticas 96, 120, 144 e 192 PPI | Passou; comparou retângulos nativos, sem aplicar escala novamente. |
| Três níveis reais de `ShowModal` | Passou; resultados, cadeia HWND e manutenção dos níveis anteriores. |
| Enter, Escape, `WM_CLOSE` e `SC_CLOSE` | Passou pelos caminhos nativos de diálogo. Não equivale a injeção física de Alt+F4. |
| `OnCloseQuery` recusando a primeira tentativa | Passou. |
| Exceção em `OnShow` e restauração de propriedades | Passou, preservando a exceção original. |
| `CreateMessageDialog` | Passou, retornando `mrYes`. |
| Encerramento pendente, sessões de componentes diferentes e destruição do componente | Passou. |
| Destruição do alvo e sessão sobrevivente | Passou, invalidando a sessão. |
| Última referência liberada numa worker | Passou, rejeitando operações de UI fora da thread e limpando pela fila da UI. |
| 60 aberturas/fechamentos e recursos GDI/USER | Passou; nenhuma sessão/HWND órfão e contagens dentro da tolerância. |
| Streaming DFM, posição preservada, centralização inicial e ausência de ativação da máscara | Passou. |
| Estilos Windows10 e Windows10 Dark | Passou; pintura da máscara manteve a cor solicitada e não alterou o estilo global. |
| Filho MDI parcialmente fora do viewport | Passou, resolvendo a hospedeira e recortando pelo cliente MDI nativo. |
| Packages runtime, design e combinado | Compilaram via `dcc32`, com dependências Skia locais. |
| Demonstração independente | Compilou e executou `--smoke`. |
| `DACComponentsSmoke.Current` | Passou. |
| `DACComponentsInteraction.Current` | Passou; inclui 72 transições de caption e verificações de ícones/DFM existentes. |
| `DACComponentsDesignLifecycle.Current` | Passou. |
| `DACDemoStartup.Current` | Passou com a nova aba Backdrop da galeria. |
| `git diff --check`, XML do projeto e parser PowerShell do script | Passaram. |

O script principal reproduz os testes e a compilação da demonstração e gera
os executáveis, DCUs e logs em `Build/Backdrop`. As regressões existentes
foram compiladas com `dcc32 -B`, fontes da suíte/Skia e diretórios de saída
isolados em `Build/Backdrop/Regression`.

## Limites desta execução

- O teste pelo MSBuild chegou às tarefas da Embarcadero e foi bloqueado por
  acesso ao Registro dentro do sandbox (`MSB4061`, `SecurityException`). A
  compilação real do mesmo programa foi feita diretamente com `dcc32` pelo
  script fornecido; não se declara validação concluída pelo MSBuild/IDE.
- O compilador `dcc64` não está instalado neste toolchain. Win64 não foi compilado.
- As ferramentas de inspeção visual não inicializaram: `failed to write kernel
  assets ... os error 3`. Não foi possível realizar a homologação física da
  demonstração por automação de desktop.
- Permanecem para homologação visual Alt+Tab, troca para outro aplicativo,
  popup de combo/calendário/menu em uso real, arraste, maximização/minimização
  física e trânsito entre monitores com escalas distintas.
- Escalas sintéticas e verificações de owner/styles não provam composição
  visual perfeita em todo driver, monitor ou configuração de VCL Styles.
- Os scripts Python da skill não foram executados: o `python.exe` disponível
  no PATH é um alias WindowsApps inacessível neste ambiente. A validação de
  código foi feita com o compilador Delphi real e testes nativos.
