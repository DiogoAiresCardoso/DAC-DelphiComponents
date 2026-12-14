[Manual](README.md) · [Anterior](06-referencia.md) · 7 de 7

# Da unit à paleta e à entrega

O componente fica pronto para avaliação quando a equipe consegue instalá-lo, abrir um formulário, editar suas propriedades, executar a ação por cada entrada suportada e repetir a verificação no Demo. Use este capítulo como roteiro de integração e revisão.

## 1. Integre a classe aos projetos certos

Considere um novo controle cuja unit segue a convenção `DAC.Components.Controls.<Nome>.pas`. Substitua `<Nome>` pela família escolhida. Siga os exemplos de `TDACCheckBox` para localizar as entradas. A sequência abaixo diferencia unidades de execução, registro e projeto consumidor.

| Arquivo | O que verificar ou incluir |
|---|---|
| [Unit do controle](../../Source/Controls/DAC.Components.Controls.CheckBox.pas) | Declare a classe pública, os estados, os eventos, as ligações com tema, desenho e automação. Importe as dependências de adaptação em `implementation` quando a interface permitir. |
| [Registro das classes](../../Source/Controls/DAC.Components.Controls.Register.pas) | Importe a unit e inclua `RegisterClass` em `RegisterDACComponentClasses` para a leitura por nome. A inicialização dessa unit chama o procedimento. |
| [Registro da paleta](../../Source/DesignTime/DAC.Components.Design.Register.pas) | No `uses` e em `RegisterComponents('DAC Skia', [...])`, acrescente apenas a classe destinada ao usuário do IDE. Mantenha auxiliares e classes abstratas fora da paleta. |
| [Pacote combinado](../../Package/DACSkiaComponents.dpk) e [projeto](../../Package/DACSkiaComponents.dproj) | Inclua as novas units em `contains` e confira as referências `DCCReference` e caminhos do projeto. |
| [Runtime](../../Package/DACSkiaComponentsRuntime.dpk) | Inclua as units de execução e as dependências pertinentes. Preserve a separação das APIs de design. |
| [Design](../../Package/DACSkiaComponentsDesign.dpk) | Verifique a dependência do Runtime e a unit de registro. A nova classe de execução chega pelo Runtime. |
| [Programa](../../demo/Demo.dpr) e [projeto do Demo](../../demo/Demo.dproj) | Confira `uses`, dependências opcionais, caminhos e DLL. Uma unit de teste nova pertence ao próprio projeto do Demo. |
| [Formulário](../../demo/Demo.Principal.pas) e [DFM](../../demo/Demo.Principal.dfm) | Use uma instância nomeada na página da família, combine controles da paleta e faça o formulário apenas orquestrar o cenário. |
| [Regressão](../../demo/Demo.ValidacaoSkia.pas) e [UIA](../../demo/Demo.ValidacaoUIA.pas) | Atualize inventário, testes da nova classe, referências de página e totais. Verifique o consumidor do resultado em [build-oficial.ps1](../../tools/build-oficial.ps1). |
| [Catálogo](../../README.md) e [referência de casos](06-referencia.md) | Registre a API, o exemplo de uso, limites e o tipo de automação comprovado. |

**Três registros diferentes.** A lista de `RegisterComponents` decide o que o desenvolvedor encontra na paleta. `RegisterClass` resolve o nome usado no streaming. `DacUIAAttach` associa o descritor à janela em execução. Uma classe pode aparecer no IDE e continuar sem semântica acessível, ou funcionar em código e falhar ao abrir um DFM.

Na revisão de referência, `Registered` em `Demo.ValidacaoSkia` contém 34 nomes, entre eles `TDACSelector` e `TDACSystemText`. O primeiro é dispensado do requisito de aparecer como instância da galeria. `TDACNativeMemo` é verificado separadamente. O total de casos de paleta é 32. Ao acrescentar uma classe auxiliar, decida se precisa ser registrada para streaming, ter uma prova de funcionamento interna ou aparecer como classe pública.

## 2. Termine o exemplo no Demo

Na caixa de seleção do [capítulo 1](01-componente.md), confira a cadeia completa.

1. O IDE encontra `TDACCheckBox` em **DAC Skia**. O DFM usa `demoCheck` e a legenda “Enviar por e-mail”. O formulário a possui e o painel da página a exibe.
2. A VCL carrega o valor e as dimensões. O seletor prepara a superfície, a legenda e a posição. O descritor se conecta quando o HWND é criado.
3. Abra **Datas e seleção**. Use Tab para alcançar a caixa. Mova o ponteiro sobre a marca e sobre o texto. Confira foco, saída do ponteiro, clique, Espaço e repetição da mesma atribuição. Registre separadamente `OnChange` e `OnClick`.
4. Mude de página e volte. Alterne o tema. O valor da escolha deve sobreviver, o texto deve continuar legível e a troca de cor não pode executar uma ação de negócio.
5. Verifique o resultado da [receita do caso 1.2](05-uia-validacao.md). Compare a classe e o nome, `Toggle`, a ausência de `Invoke`, a mudança, a restauração e o contador de notificações.
6. Teste um bloqueio de edição e a reativação. Use uma condição de leitura separada de `Enabled=False`. Confirme que a tela, o valor e o provedor continuam de acordo.

### Acrescente a prova específica da família

| Família | Risco que o roteiro genérico não cobre |
|---|---|
| Botão | Tecla pressionada e solta, cancelamento ao sair, ação durante carregamento, fechamento ou liberação do controle dentro do callback. |
| Edit, Memo e busca | Cursor, seleção, colagem, desfazer, rolagem, IME, estado de erro, ajuda, prefixo, sufixo, foco e F3 consumido pelo formulário. A ação de busca deve ocorrer uma vez. |
| Valor numérico | Texto parcial e inválido durante digitação, formato regional, sinal, limites, casas decimais e leitura sem perda monetária. Em [NumericEdit](../../Source/Controls/DAC.Components.Controls.NumericEdit.pas), confira `nvmExactBcd` e `TryGetEditedValueBcd` quando a aplicação usar precisão decimal. |
| Data e horário | Dia, mês ou ano incompleto, limpar, entrada manual, Escape, popup e retorno de foco. Em [DateTimePicker](../../Source/Controls/DAC.Components.Controls.DateTimePicker.pas), use `TryGetEditedDateTime` para verificar a edição antes de aceitar o valor. |
| Abas e contêineres | Criar sem pai e com painel desconectado, percorrer texto e margens do cabeçalho, trocar de página, ocultar, remover e reconectar. Preservar o conteúdo editado. |
| Listas e grades | Cursor estável em leitura, página parcial, filtro, ordenação, coluna recortada, seleção, rolagem, atualização durante uma ação e tentativa de usar referência antiga. |
| Árvores | Expansão, recolhimento, marcação independente, folha, nó fora de vista e reconstrução com chaves repetidas ou removidas. |
| Mensagens e modais | Reentrada, abertura, fechamento, veto, cancelamento, restauração de foco e liberação do fundo. |
| Gráficos e relatórios | Série vazia, texto longo, navegação por marcas, ação com e sem evento, mudança de página, zoom fracionário e recuperação depois de uma falha de desenho. |

## 3. Compile e execute

Para a compilação a partir dos fontes, confira os diretórios `Source/Core`, `Source/Windowing`, `Source/DesignSystem`, `Source/Skia`, `Source/Controls` e os caminhos usados pela família, como `Source/Hooks`. O provedor de automação é uma dependência de compilação de vários controles mesmo quando está desativado em execução. O leitor opcional do DBGrid mantém a integração específica de `TClientDataSet` separada do pacote base.

Para uma rodada completa, a partir da raiz do repositório, use uma sessão de Windows interativa e mantenha a galeria visível.

```powershell
.\tools\build-oficial.ps1 -Validar -ValidarUIA -Capturar
```

O script compila o pacote combinado, Runtime, Design e Demo em Win32 Debug e Release, em sequência por configuração. `-Capturar` solicita capturas da galeria. A verificação de permanência do ponteiro na moldura usa o comando separado do [capítulo 3](03-cintilacao.md). O script verifica a saída da regressão e os cenários de UIA. Confira as linhas finais dos registros e o primeiro erro real do compilador ou do Demo.

| Caminho sob `Build` | Finalidade |
|---|---|
| `Bpl/Win32/<configuração>` | Bibliotecas oficiais geradas. |
| `Dcp/Win32/<configuração>` e `Dcu/Win32/<configuração>` | Os pacotes combinado, Runtime e Design compartilham a saída por plataforma e configuração. Compile em sequência. O Runtime recompila as units comuns após o combinado. |
| `Dcu/Win32/<configuração>/Demo` | DCUs do Demo, separados para evitar que a compilação do executável sobrescreva as units dos pacotes. |
| `Exe/Win32/<configuração>/Demo.exe` | Executável oficial para a configuração. |
| `Provenance` | Registros de build. As verificações do Demo ficam em `Demo/Win32/<configuração>` dentro dessa pasta. |

Se o IDE mantiver uma BPL bloqueada, identifique qual arquivo está em uso e registre a versão efetivamente carregada. Uma biblioteca compilada em outro destino continua aguardando instalação. Antes de substituir a versão carregada, preserve o trabalho aberto no IDE e libere a biblioteca de forma coordenada. Não confunda sucesso da compilação, instalação no IDE e execução da versão correta.

## 4. Revise o resultado por camada

| Camada | Critério e evidência |
|---|---|
| Persistência | Leia um DFM representativo, altere propriedades, grave e carregue de volta. Compare defaults, `stored`, classes e efeitos de eventos. Em uma correção, inclua o DFM anterior. |
| Designer | `CheckDesignerDFM` usa o recurso real do Demo com `csDesigning`. Verifique também abertura, seleção das abas, edição e gravação do formulário oficial no Delphi quando houver uma sessão de homologação. Mantenha só alterações intencionais no DFM. |
| Geometria | Em `CheckPixels`, caixa vazia deixa zero pixels alterados. Na caixa 4 × 4 com borda 8, são 16 internos e zero externos. Inclua largura zero, alpha, limites fracionários e raios extremos. |
| Aparência | Confira claro e escuro, foco, hover, pressionado, erro, leitura e indisponibilidade. Em `CheckSelectorCaption`, o Demo mede a tinta da camada de texto separada do símbolo. A referência local usa a largura da legenda na fonte a 14 px menos 3 px de tolerância e exige pelo menos 10 px de altura de tinta. Reavalie a referência em outra escala. |
| Cintilação | Registre o cenário temporal, os responsáveis pela região, as imagens e os limites de observação. Compare a primeira abertura e repetições. Uma captura final não garante estabilidade. |
| Entrada e dados | Registre o resultado do teclado e mouse reais separadamente de mensagens simuladas e do método público. Verifique autorização, seleção e integridade do dado após cancelamento. |
| Acessibilidade | Prove tipo, nome, ID, estado, ação, recusa e eventos aplicáveis. Inclua referências após recriação e a reversão. Registre a avaliação humana com Narrador no Demo separadamente. |
| Escala e recursos | Confira 96, 120, 144 e 192 PPI quando suportados. Distinga cálculos em memória de troca real de monitor. Meça tempo e recursos GDI/USER após ciclos de criação, resize e destruição. |
| Compatibilidade | Verifique o contrato público, consumidores, registro e ordem de recompilação. Registre explicitamente qualquer mudança incompatível antes da distribuição. |

A revisão da suíte usa o Demo com estilo do sistema. O botão de tema muda o Design System DAC. A biblioteca preserva a escolha da aplicação hospedeira. Caso um caminho com estilo VCL externo não possa ser verificado no Demo, informe a lacuna. Mantenha a galeria sem estilos incorporados e sem ativação global de estilo.

## 5. Distribua e permita reversão

Escolha uma instalação por IDE conforme o [guia de instalação](../components/instalacao.md). Em pacotes separados, compile Runtime antes de Design. Distribua unidades e bibliotecas da mesma revisão e recompile os consumidores Delphi. Preservar a interface de código e o DFM não garante a mesma disposição binária das classes.

Para automatizar uma aplicação, siga o [guia de integração](../arquitetura/implementacao-uiautomation-dac.md). Em caso de regressão, reinicie com a família desabilitada ou a integração desligada antes de criar janelas. Para a moldura, use o [modo de sistema](../arquitetura/janelas-dac.md). Se o problema for de streaming, desenho ou comportamento independente desses recursos, restaure o conjunto compatível de fontes, DCUs e pacotes e recompile os consumidores afetados.

No repositório, inclua fontes, projetos, casos do Demo e guias necessários. Confira o conteúdo selecionado e separe alterações locais alheias. Preserve os resultados rastreáveis em texto e mantenha os binários, capturas transitórias e logs gerados fora dos commits.

## Ficha de entrega

Copie esta ficha para a revisão. Use **verificado**, **falhou**, **pendente** ou **não aplicável**, com motivo e evidência. Registre qualquer decisão que mude o contrato.

```text
Classe, família, requisito e revisão
Base VCL escolhida e justificativa
API pública, defaults, eventos, valor parcial e autorização
Responsável por cada região, origem, unidade, recorte e superfície
Tema, tokens, texto, editor, escala e invalidação de cache
Cenário de cintilação, medições e primeira divergência
Tipo UIA, ID, nome, padrões, filhos, comandos e eventos
Casos negativos, bloqueio de escrita, destruição e reversão
Página do Demo, instância DFM, ID do caso e efeito esperado
Builds, parâmetros, ambiente, PID, saída e resumo dos logs
Designer simulado e IDE real
Mouse e teclado simulados e físicos, IME e Narrador
Escalas em memória e monitores reais
Recursos, compatibilidade, distribuição e retorno à versão anterior
Pendências e alcance exato da aprovação
```

[Voltar ao início do manual](README.md)
