# Como criar um componente DAC do zero

Comece por uma ação que alguém precise executar. Neste manual, a pessoa quer marcar **Enviar por e-mail**, ver a mudança imediatamente e conseguir fazer a mesma escolha pelo teclado ou por tecnologia assistiva. Acompanhamos a construção de uma caixa de seleção a partir de `TCustomControl` até o caso `1.2` do Demo. O [código completo do seletor](../../Source/Controls/DAC.Components.Controls.CheckBox.pas) e a instância `demoCheck` do [formulário oficial](../../demo/Demo.Principal.dfm) permitem conferir cada decisão.

O exemplo reconstrói uma classe que já existe. Ao desenvolver outra classe, troque o contrato antes de escrever o código. Não cadastre duas vezes o seletor. Os trechos identificados como recortes pertencem às respectivas units. Os modelos de trabalho são sugestões para uma implementação nova.

## Percurso de construção

| Etapa | O que fazer | Como saber que pode avançar |
|---|---|---|
| [1. Contrato e ciclo de vida](01-componente.md) | Escolher a base, escrever os primeiros testes, criar filhos, receber o DFM, tratar comandos e liberar recursos. | O componente pode existir sem pai, ser ligado a um formulário e executar a ação uma vez. |
| [2. Renderização e texto](02-renderizacao.md) | Resolver tema, estados, geometria, DPI, composição, texto do Windows e recursos. | A mesma área serve para desenhar, clicar e localizar o elemento. O texto continua legível nos dois temas. |
| [3. Cintilação e repintura](03-cintilacao.md) | Atribuir cada região a um responsável, invalidar corretamente e investigar quadros intermediários. | Uma sequência reproduzível permite distinguir limpeza indevida, geometria antiga, trabalho lento e pintura duplicada. |
| [4. Implementação de UI Automation](04-uia-provedor.md) | Escolher o tipo e os padrões, integrar o provedor, descrever filhos e emitir mudanças. | O cliente consulta o estado correto, opera o controle e recebe as mudanças pertinentes. |
| [5. Teste de UI Automation](05-uia-validacao.md) | Executar a bateria, ler logs, provar um caso novo e investigar falhas. | A execução identifica o processo correto, confirma o efeito e verifica também uma operação proibida. |
| [6. Referência das 32 classes](06-referencia.md) | Comparar famílias, instâncias, casos, tipos e evidências do Demo. | A semântica corresponde ao uso. Os limites da prova estão explícitos. |
| [7. Registro, distribuição e aceite](07-entrega.md) | Integrar a classe aos pacotes, ao designer e ao Demo. Validar, documentar e planejar reversão. | O histórico permite reproduzir a entrega e separar resultados observados de pendências. |

A referência de implementação é a revisão [`cd6709c`](https://github.com/DiogoAiresCardoso/DAC-DelphiComponents/tree/cd6709c596bec7ebfdbcae8a0f10f75a11f70f72). Os links relativos acompanham os fontes da branch. As [premissas do motor](../../.agents/PREMISSAS_MOTOR_RENDERIZACAO_SKIA.md) e as [regras do projeto](../../AGENTS.md) orientam novas implementações. A contagem de classes e os resultados citados pertencem a essa revisão.

## O que fica em cada camada

```mermaid
flowchart TD
    Entrada["Mouse, teclado, vínculo ou comando UIA"] --> Controle["Controle VCL e regras de uso"]
    DFM["DFM e propriedades"] --> Controle
    Controle --> Estado["Estado confirmado"]
    Estado --> Plano["Aparência e geometria preparadas"]
    Tema["Design System, fonte e DPI"] --> Plano
    Plano --> Formas["Formas e ícones em Skia"]
    Plano --> Texto["Texto e editor no Windows"]
    Plano --> Alvos["Regiões de clique e limites acessíveis"]
    Formas --> Tela["Composição e apresentação pelo host"]
    Texto --> Tela
    Estado --> Modelo["Modelo de acessibilidade"]
    Alvos --> Modelo
    Modelo --> Provedor["Provedor UIA da janela"]
    Provedor --> Cliente["Cliente COM do Demo"]
    Cliente --> Entrada
```

O **host** é o controle ou a janela que possui a superfície e decide quando apresentá-la. Um **painter** recebe parâmetros prontos e desenha uma parte. O **provedor** responde às consultas de UI Automation. O **cliente** é quem consulta e opera esse provedor. Na DAC, o cliente de teste vive no próprio Demo.

| Diretório | Responsabilidade | Exemplo para abrir |
|---|---|---|
| `Source/Core` | Estruturas, geometria e modelo semântico | [Geometria da caixa](../../Source/Core/DAC.Components.BoxGeometry.pas) |
| `Source/DesignSystem` | Paletas, métricas, fontes e estados | [Estilo de componente](../../Source/DesignSystem/DAC.Components.DesignSystem.ComponentStyle.pas) |
| `Source/Skia` | Operações de desenho e superfícies | [Compositor](../../Source/Skia/DAC.Components.Skia.BoxComposer.pas) |
| `Source/Controls` | Comportamento VCL, layout, eventos e descrição semântica | [Seletores](../../Source/Controls/DAC.Components.Controls.CheckBox.pas) |
| `Source/Windowing` | Integração Win32 e COM | [Host de automação](../../Source/Windowing/DAC.Components.UIA.Host.pas) |
| `Source/Hooks` | Compatibilidade localizada de rolagem | [Registros](../../Source/Hooks/DAC.Components.Hooks.Register.pas) |
| `Source/DesignTime` e `Package` | Paleta e distribuição | [Registro de design](../../Source/DesignTime/DAC.Components.Design.Register.pas) |
| `demo` | Galeria, casos e evidências | [Inicialização](../../demo/Demo.dpr) |

## Preparar a bancada

1. Siga o [guia de instalação](../components/instalacao.md). A referência usa Delphi 10.2 Tokyo, Win32 e Skia4Delphi. Confira no [script oficial](../../tools/build-oficial.ps1) os parâmetros `BdsRoot`, `SkiaRoot` e `SkiaLibrary`, as DCUs compatíveis e a DLL `sk4d.dll` da arquitetura correta.
2. Trabalhe na raiz do repositório. Para conhecer a linha de base em uma sessão interativa, use o comando abaixo. Ele compila os pacotes e o Demo, abre a galeria em sequência e grava os registros locais. Garanta que os arquivos de destino estejam disponíveis para gravação.
3. Para uma nova funcionalidade, acrescente o primeiro caso ao [Demo oficial](../../demo/Demo.dproj). Capture o resultado anterior, faça a menor mudança que atenda ao contrato e repita o caso. Use **somente o Demo.exe** em cada configuração. Bibliotecas oficiais podem ser compiladas. Todos os procedimentos de verificação da suíte pertencem à galeria.

```powershell
.\tools\build-oficial.ps1 -Config Release -Validar -ValidarUIA
```

Para reproduzir verificações com um Demo já compilado, consulte o [roteiro do cliente](05-uia-validacao.md). Para iniciar uma revisão, copie a [ficha de entrega](07-entrega.md#ficha-de-entrega).
