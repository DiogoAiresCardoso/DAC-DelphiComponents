# Migração da renderização DAC

**12/12/2026 · Delphi 10.2 Tokyo · Win32 · Skia4Delphi 7.1.0**

O [diagnóstico inicial](motor-renderizacao-skia.md) registra a revisão anterior. A [referência do motor](../../.agents/PREMISSAS_MOTOR_RENDERIZACAO_SKIA.md) orienta a migração. O [Demo oficial](../../demo/README.md) é o único aplicativo de validação. O projeto de galeria pode mudar internamente. Os contratos a preservar são os da suíte usada nos formulários das aplicações.

## Caminho do desenho

1. O adaptador VCL recebe estado, tamanho e tema. Nos campos, [FieldSupport](../../Source/Controls/DAC.Components.Controls.FieldSupport.pas) mantém a resolução por atributo. Com foco e erro, a cor continua sendo a de erro, com alpha 255 no Edit e 215 no ComboBox e no Memo.
2. [BoxGeometry](../../Source/Core/DAC.Components.BoxGeometry.pas) calcula limites, raios adjacentes, lados, interior, conteúdo e inclusão de pontos. As coordenadas pertencem ao destino. O host decide a escala. Uma caixa consumida produz um interior vazio. O clique de controles com janela continua sujeito à região e às regras nativas do controle.
3. [Contour](../../Source/Skia/DAC.Components.Skia.Contour.pas), [BoxFill](../../Source/Skia/DAC.Components.Skia.BoxFill.pas) e [BoxBorder](../../Source/Skia/DAC.Components.Skia.BoxBorder.pas) trabalham com RTL e Skia. A borda assimétrica é a diferença dos dois contornos e evita acumular opacidade nos cantos. O traço centralizado explícito continua disponível. Largura zero no estilo de borda representa ausência.
4. [BoxComposer](../../Source/Skia/DAC.Components.Skia.BoxComposer.pas) integra a geometria às fachadas de fundo e borda. O host limpa a superfície e acrescenta cabeçalho, foco, conteúdo ou filhos nativos na ordem apropriada. O fundo tradicional usa o recuo do token e o raio original do traço. As fachadas existentes ainda dependem dos serviços de tema e fontes da suíte.
5. [Renderer](../../Source/Skia/DAC.Components.Skia.Renderer.pas) mantém uma pilha de destinos de texto e restaura o anterior inclusive em falhas. Cada instância limita o cache a 128 preenchimentos, 128 traços e 32 fontes. As chaves incluem cores, alpha, largura, família, tamanho e peso conforme o recurso. [IconPainter](../../Source/Skia/DAC.Components.Skia.IconPainter.pas) limita o cache a 64 variantes por tipo, cor e alpha. O próximo item após o limite limpa a coleção. Os limites são escolhas iniciais de implementação, sujeitos a medição com cargas reais.
6. O controle conserva o editor, o DPI e a apresentação. A geometria dos `TSkPaintBox` é local. Grade, árvores e gráficos mantêm seus buffers em pixels físicos. O gráfico usa DIB BGRA opaco com texto nativo. O canvas emprestado ao motor é liberado no fim do quadro.

## Independência de estilos VCL

O [serviço de janelas](janelas-dac.md) aplica o tema à barra de título dos formulários elegíveis. A ativação é opcional e centralizada no programa. O [estudo original](barra-titulo-formularios.md) documenta os critérios de compatibilidade.

O [Demo](../../demo/Demo.dpr) inicia com o estilo de sistema. O projeto e o recurso compilado não incorporam o arquivo de estilo. A alternância claro/escuro ocorre em `TDACThemeManager`. O formulário de confirmação abre outra árvore visual e recebe o modo atual no seu contêiner. Aplicações consumidoras continuam livres para escolher o próprio estilo.

O Skia desenha as formas. A camada de texto e os editores usam o Windows. O Design System DAC determina cores e estados. [FieldSupport](../../Source/Controls/DAC.Components.Controls.FieldSupport.pas) prepara rótulos de legenda, valor, ajuda, erro e contador. Eles não aceitam a cor da fonte do estilo global. O [tema das páginas](../../Source/DesignSystem/DAC.Components.DesignSystem.ComponentStyle.pas) preserva os rótulos de subcomponentes. A mesma regra cobre a opção fechada do ComboBox e o seletor da paginação. As assinaturas públicas de medição com `ISkFont` continuam disponíveis para compatibilidade. As telas da paleta não as usam para o texto visível.

### Revisão dos 27 registros

O [registro dos pacotes](../../Source/Hooks/DAC.Components.Hooks.Register.pas) mantém dois pares de registro e remoção. O hook de `TDACDBGrid` e o de `TDACScrollContainer` continuam disponíveis para consumidores que habilitam a rota de estilo da VCL. O caminho padrão de ambos pinta a rolagem diretamente. A autoridade por janela impede que as duas rotas desenhem a mesma região. A biblioteca não ativa estilos globais.

Os outros 25 registros apenas solicitavam repintura. Os controles cuidam dessa atualização diretamente. A [classe genérica](../../Source/Hooks/DAC.Components.Hooks.SkiaControls.pas) continua nos pacotes para preservar referências existentes. Seus registros automáticos foram retirados. Chart, SummaryCard, as bases de campos e de Skia e o popup de calendário agora desativam explicitamente os elementos de estilo.

### Evidências do Demo

- Antes da alteração, o valor “Normal” no tema escuro não tinha pixels próximos à cor definida pelo campo. Ainda com o estilo antigo ativo, a proteção dos rótulos corrigiu as cores de “Normal”, “Expressa” e do tamanho da página nos dois temas. A validação final repetiu os casos com o estilo de sistema.
- O [teste integrado](../../demo/Demo.ValidacaoSkia.pas) verifica o estilo ativo, a ausência de recurso de estilo, as cores dos pixels da opção fechada, os rótulos internos, a mensagem de erro e a janela de confirmação. O DFM do exemplo de e-mail reserva os 70 px necessários para a mensagem. Essa correção de altura se limita ao Demo.
- Debug e Release registraram `VCL style=Windows`, 100 rótulos examinados por tema e `hooks=0 horizontal=1 vertical=1` na grade. Os dois adaptadores de compatibilidade foram compilados. A execução por uma aplicação externa com esses adaptadores ativos permanece fora da validação.

## Etapas por família

A coluna de cobertura descreve o que a galeria exercita. A última coluna orienta a continuação da homologação no mesmo executável.

| Família | Implementação e cobertura atual | Próxima verificação |
| --- | --- | --- |
| 1. Botões | Posição do ícone e legenda vêm do mesmo cálculo. SVG preparado no controle. Clique, Enter, Espaço, desabilitado, carregamento e DFM. | Comparação visual por DPI e teclado físico. |
| 2. Contêineres | Container, GridContainer e ScrollContainer usam a geometria compartilhada, com cabeçalho recortado. Janela reduzida e rolagem vertical. | Rolagem física diagonal e troca de estilo com filhos sobrepostos. |
| 3. Campos | Edit, ComboBox e Memo usam moldura comum. Estados de foco, erro, leitura e carregamento conservam suas diferenças. | IME, caret, seleção e transição da roda entre Memo e pai. |
| 4. Ações e números | ButtonEdit e NumericEdit reutilizam o caminho de Edit. Pesquisa pelo botão e leitura BCD. | Valores negativos, máscaras e precisão máxima. |
| 5. Datas | DateTimePicker e QuickPeriodPicker mantêm popups nativos e atualização em par. Fevereiro bissexto e cancelamento. | Remoção de referências com popup aberto e troca de monitor. |
| 6. Seletores | CheckBox, RadioButton e ToggleSwitch mantêm o contrato de Selector. O Slider usa o mesmo trilho para posição e entrada. | Arraste físico e acessibilidade dos estados. |
| 7. Navegação | Tabs preserva TPageControl e TTabSheet. As abas aninhadas conservam o valor editado. Pagination muda o tamanho e alcança a última página. | Legendas longas e navegação completa por teclado. |
| 8. Cartões, etiquetas e status | SummaryCard e Tabs invalidam texto no controle. Badge fecha e restaura. StatusBar identifica a ação da linha. | Fontes independentes e textos extremos em largura mínima. |
| 9. Progresso e carga | Progress acompanha limites do Slider. Loading controla o temporizador pela visibilidade efetiva e limita a fase. Pausa e retomada. | Medir repinturas com janela minimizada. |
| 10. Mensagens | Toast, ModalDialog e Tooltip usam a moldura interna e texto nativo. A dica acompanha o alvo e desaparece ao removê-lo. | Texto longo e posicionamento nas bordas da tela. |
| 11. Backdrop | A sessão existente apresenta a confirmação DAC e termina ao cancelar. | MDI, fechamento adiado, janelas aninhadas e retorno físico do foco. |
| 12. Árvores | TreeView e DBTreeView compartilham o desenho da moldura. Expansão, recolhimento, validade e posição do conjunto de dados. | Chaves inválidas, filtros e correspondência de clique por DPI. |
| 13. DBGrid | Linhas visíveis, textos, ações e etiquetas são preparados antes do desenho das células. O cursor é restaurado em `finally`. A galeria verifica reentrada, falha de estado, ação simulada e as duas barras. | Ordenação, layout salvo, colunas fixadas e comparação das cores em todos os estados. |
| 14. Gráficos | Chart restaura o canvas e o recorte. O host cuida da captura. StatusTimelineChart prepara os segmentos fora do desenho. Exercício das quatro implementações de IDACChartPainter em memória. | Gradientes, sombras, animação e sobreposição de rótulos em DPI físico. |
| 15. Relatórios | ReportViewer restaura o recorte e mantém a prévia demonstrativa e os limites de página e zoom. | Conteúdo longo e ampliação em janela pequena. |

## Resultado e limites

O Demo passou em Debug e Release Win32. As 11 páginas nos dois temas geraram 22 capturas por configuração. Após o aquecimento, cada um dos três ciclos de navegação por configuração começou e terminou na mesma página. As contagens de objetos GDI e USER voltaram aos valores iniciais em todos os ciclos. Essa medição cobre apenas a navegação exercitada.

A verificação de pixels do próprio Demo reproduziu inicialmente 16 pixels para uma caixa vazia e 144 para uma caixa 4 × 4 com borda de largura 8, incluindo 128 externos. Após a correção foram 0 na caixa vazia, 16 na pequena e 0 externos. Há verificações de transparência, alpha composto, lados distintos, normalização dos cantos, frações, recorte após exceção e reentrada de texto.

A grade usa o perfil `svpMaxxRuralMD` no caminho nativo. O caso de rolagem inspeciona a autoridade, o destino, a apresentação e a quantidade de pinturas de cada eixo. Uma expectativa antiga comparava as cores com o perfil legado. A equivalência de todas essas cores continua fora da cobertura.

Os builds geram pacotes combinados e separados e o mesmo Demo em Debug e Release. A recompilação dos consumidores permanece necessária porque a estrutura privada das classes mudou. A validação não instala pacotes na IDE nem abre aplicações consumidoras. Permanecem pendentes a abertura de DFMs legados reais no designer, a medição separada das fases em todas as famílias, a avaliação de cintilação e a revisão das dependências VCL de todas as fachadas. A presença dos 32 componentes na galeria é uma medida de cobertura funcional.

## Reversão

Preserve os fontes e os DFMs do consumidor. Para recuar uma família, reverta em conjunto seu adaptador, os usos de novos métodos e as verificações associadas. Retire as units novas dos pacotes somente se não houver mais consumidores. Recompile as bibliotecas e o Demo a partir da mesma revisão e repita a verificação integrada. Evite combinar DCUs e BPLs de revisões diferentes.
