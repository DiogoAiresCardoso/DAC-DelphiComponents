# Instalação e primeiros passos

[Catálogo da DAC](../../README.md#catálogo-de-componentes)

O projeto da galeria usa Delphi 10.2 Tokyo e VCL Win32. Use uma versão do Skia4Delphi compatível com o seu Delphi. O compilador precisa localizar `System.Skia` e `Vcl.Skia`, e o executável precisa de `sk4d.dll` da mesma arquitetura.

## Abrir a galeria

1. Instale o Skia4Delphi no RAD Studio. Se estiver usando um checkout dos fontes Skia, configure `SKIADIR` para apontar para sua raiz antes de abrir a IDE. O projeto da galeria copia a DLL Win32 de `%SKIADIR%\Binary\Shared\Win32\sk4d.dll` para o diretório de saída.
2. No RAD Studio, abra [o grupo da galeria](../../demo/DemoComponentes.groupproj). Após instalar o pacote DAC, selecione `Demo`, plataforma **Windows 32-bit**, e execute.
3. Use a navegação por famílias e o seletor de tema da galeria para conferir os controles. Os arquivos [Demo.Principal.pas](../../demo/Demo.Principal.pas) e [Demo.Principal.dfm](../../demo/Demo.Principal.dfm) contêm os exemplos completos.

## Instalar na paleta do Delphi

1. Abra o [projeto do pacote combinado](../../Package/DACSkiaComponents.dproj), compile e instale na IDE. A aba **DAC Skia** reúne os controles de designer.
2. Para trabalhar com os pacotes separados, compile primeiro o [runtime](../../Package/DACSkiaComponentsRuntime.dpk) e depois compile e instale o [design-time](../../Package/DACSkiaComponentsDesign.dpk). Adicione a pasta do `.dcp` do runtime ao caminho do compilador e deixe o `.bpl` acessível à IDE. Escolha uma forma de instalação por IDE.
3. No formulário VCL, solte um controle da paleta, ajuste `Name`, `Align` ou `Anchors` e configure o evento no Object Inspector. Use o pacote runtime equivalente caso o executável seja compilado com runtime packages.

## Barra de título opcional

Para adotar a [barra de título da DAC](../arquitetura/janelas-dac.md), instale `TDACWindowManager` no programa. Os formulários mantêm seus DFMs e eventos. A instalação dos pacotes na IDE deixa o serviço desligado.

## Dependências de UI Automation

Ao compilar os fontes, mantenha `Source/Windowing` no caminho de busca mesmo com a barra de título e a automação desligadas. Vários controles usam a unit `DAC.Components.UIA.Host` durante a compilação. A [ativação no programa](../arquitetura/implementacao-uiautomation-dac.md) é opcional. Consulte o [manual de desenvolvimento](../desenvolvimento/README.md) para criar, registrar e verificar uma classe nova.

## Criar por código

Inclua no `uses` a unit indicada na ficha do controle. Em um projeto compilado a partir dos fontes, inclua no caminho de busca as pastas `Source/Core`, `Source/Windowing`, `Source/DesignSystem`, `Source/Skia`, `Source/Controls` e `Source/Hooks`, além das dependências Skia. Para DFM carregado sem pacote registrado, inclua `DAC.Components.Controls.Register` no executável para registrar as classes da suíte.

No exemplo, o formulário é o dono do botão e, por isso, o libera ao ser destruído. `Parent` indica onde o botão aparece. Para uma caixa dentro de uma aba, por exemplo, o formulário continua sendo o dono e a `TTabSheet` passa a ser o `Parent`.

```pascal
uses
  System.Classes, Vcl.Forms, DAC.Components.Controls.Button;

procedure CriarBotao(AForm: TForm; AOnClick: TNotifyEvent);
var
  Botao: TDACButton;
begin
  Botao := TDACButton.Create(AForm);
  Botao.Parent := AForm;
  Botao.SetBounds(16, 16, 144, 36);
  Botao.Caption := 'Atualizar';
  Botao.Kind := mbkPrimary;
  Botao.OnClick := AOnClick;
end;
```

Os exemplos dos guias usam nomes de controles de formulário. Crie os controles no designer com esses nomes, ou declare e crie as instâncias em runtime.

## Tema, foco e atualização

- Nos controles com `ThemeMode`, use `dtmInherit` para herdar a resolução de tema, `dtmLight` ou `dtmDark` para uma instância específica. Para trocar o tema da aplicação, chame `TDACThemeManager.SetApplicationMode(dtmLight)` na thread da VCL. A API de tema fica em `DAC.Components.DesignSystem.Theme`.
- Defina `TabOrder` na ordem da tarefa e confira foco, teclado e layout com a escala DPI usada pelos seus usuários. Use `Hint` e `ShowHint` em botões que exibem apenas ícone.
- Atribua valores e referências a controles na thread de interface. Transporte o resultado de consultas em segundo plano de volta para essa thread antes de atualizar os componentes.
