# Premissas para um motor de renderização especializado em Skia

**Versão:** 1.0 — 12/12/2026  
**Contexto:** biblioteca de componentes Delphi, com integração VCL, possível uso de StyleHook e migração incremental para Skia.  
**Status:** arquitetura de referência proposta para orientar a análise do repositório. Os nomes de units, classes, records e contratos deste documento são sugestões, salvo as APIs identificadas como existentes nas fontes. Não representam um inventário do código atual nem uma implementação compilada.

## Índice

1. [Objetivo e limites](#1-objetivo-e-limites)
2. [Premissas obrigatórias](#2-premissas-obrigatórias)
3. [Organização por responsabilidades](#3-organização-por-responsabilidades)
4. [Fluxo de preparação e pintura](#4-fluxo-de-preparação-e-pintura)
5. [Contratos e parâmetros](#5-contratos-e-parâmetros)
6. [Geometria compartilhada](#6-geometria-compartilhada)
7. [Desenhador de background](#7-desenhador-de-background)
8. [Desenhador de bordas](#8-desenhador-de-bordas)
9. [Texto, imagens e efeitos](#9-texto-imagens-e-efeitos)
10. [Estado e resolução de aparência](#10-estado-e-resolução-de-aparência)
11. [Composição, clipping e opacidade](#11-composição-clipping-e-opacidade)
12. [DPI e espaços de coordenadas](#12-dpi-e-espaços-de-coordenadas)
13. [Recursos, cache e propriedade](#13-recursos-cache-e-propriedade)
14. [Integração VCL e StyleHook](#14-integração-vcl-e-stylehook)
15. [Inputs e acessibilidade](#15-inputs-e-acessibilidade)
16. [Compatibilidade Delphi](#16-compatibilidade-delphi)
17. [Testes e critérios de qualidade](#17-testes-e-critérios-de-qualidade)
18. [Desempenho e diagnóstico de flicker](#18-desempenho-e-diagnóstico-de-flicker)
19. [Escopo inicial e evolução](#19-escopo-inicial-e-evolução)
20. [Critérios de aceite da arquitetura](#20-critérios-de-aceite-da-arquitetura)
21. [O que a análise do repositório precisa decidir](#21-o-que-a-análise-do-repositório-precisa-decidir)
22. [Fontes primárias](#22-fontes-primárias)

## 1. Objetivo e limites

Construir um motor no qual cada unidade tenha uma responsabilidade identificável e verificável. O conhecimento especializado fica concentrado no lugar correto: o desenhador de bordas domina bordas; o de background domina preenchimentos; o resolvedor de geometria garante que as partes se encaixem; o adaptador VCL conhece a janela e sua apresentação.

**Definição do motor:** conjunto de operações especializadas que recebem geometria, aparência e recursos previamente preparados e desenham em um `ISkCanvas` fornecido pelo chamador.

O motor será especializado em Skia. Usar seus tipos e recursos no núcleo gráfico é adequado. Não é necessário inventar um canvas genérico para uma futura troca de tecnologia sem demanda real. A independência desejada é em relação a componentes, mensagens Windows, regras de negócio e estilos globais.

A integração real depende da versão instalada. O projeto Skia4Delphi documenta acesso ao canvas Skia e integração com bitmaps; a VCL também documenta `Vcl.Skia.SkiaDraw`. Isso oferece pontos de adaptação, mas não estabelece automaticamente qual caminho de apresentação o repositório utiliza. [1][2]

### Resultados esperados

- Corrigir uma borda em um único lugar e beneficiar os componentes que utilizam esse contrato.
- Reutilizar fundo, borda, texto e ícones sem copiar pintura entre Edit, ComboBox, DateEdit, Button e outros controles.
- Evoluir aparência sem alterar validação, persistência, navegação ou eventos indevidamente.
- Executar testes de geometria e renderização fora de um formulário de produção.
- Conseguir explicar quem prepara, desenha e apresenta cada região.
- Medir qualidade visual e desempenho com cenários reproduzíveis.

Especialização não significa suportar todos os efeitos gráficos na primeira versão. A primeira implementação deve resolver bem os casos demonstrados pelo repositório, com pontos de extensão definidos.

## 2. Premissas obrigatórias

| Premissa | Regra verificável |
|---|---|
| Uma responsabilidade por unit | A responsabilidade principal cabe em uma frase específica; funções auxiliares permanecem dentro dela. |
| Composição | Componentes combinam serviços de desenho; não reproduzem seus algoritmos. |
| Dependências em uma direção | Adaptadores conhecem o motor; o núcleo de desenho não depende de `TControl`, `TForm`, `HWND` ou `TStyleHook`. |
| Dados preparados | Painters recebem aparência e geometria resolvidas, sem consultar propriedades de controles. |
| Geometria coerente | Fundo, borda, conteúdo e efeitos derivam de um modelo geométrico consistente. |
| Coordenadas explícitas | Cada contrato declara unidade, origem e transformação. A escala é aplicada uma vez. |
| Destino explícito | O chamador fornece canvas válido e informa a política de superfície/composição. |
| Pintura sem mudanças de comportamento | Renderizar não altera layout, estado, foco, texto, propriedades publicadas ou eventos. |
| Isolamento gráfico | Clip, matriz e recursos mutáveis não vazam de uma operação para a seguinte. |
| Compatibilidade | DFM, contratos públicos, edição, eventos, packages e automação entram na análise. |
| TDD incremental | A área migrada recebe testes de contrato e de regressão antes da mudança correspondente. |
| Desempenho demonstrado | Otimizações são orientadas por medições; ganhos não são presumidos pela adoção de Skia. |

### O que significa uma responsabilidade

`SkiaBorderRenderer.pas` pode conter o desenhador de bordas e tipos privados usados exclusivamente por ele. Não precisa existir um arquivo por método, por lado da borda ou por campo de configuração.

Tipos públicos compartilhados podem ficar em uma unit de contratos do domínio correspondente, conforme a convenção existente. Evitar uma unit universal `Types`, `Utils` ou `Manager` que acumule assuntos sem relação. Uma função matemática pequena e coesa não precisa receber classe, interface, factory e registro em contêiner.

Interfaces são apropriadas quando oferecem contrato estável, composição, substituição ou isolamento de dependência. Records são apropriados para valores e parâmetros. A escolha deve considerar também o custo de chamadas e o ciclo de vida, sem criar abstrações somente para seguir um padrão.

## 3. Organização por responsabilidades

Os nomes abaixo são ilustrativos. O Astra deve ajustar prefixos, namespaces e correspondência entre classe e arquivo às convenções reais, preservando nomes descritivos. Cada linha representa uma responsabilidade, não uma obrigação de criar imediatamente todas essas units.

### Núcleo de renderização

| Unit proposta | Responsabilidade única | Entradas e saídas principais |
|---|---|---|
| `SkiaRenderContext.pas` | Definir o contrato temporário do destino de desenho | Canvas emprestado, convenção de coordenadas e metadados indispensáveis do destino. |
| `SkiaBoxGeometry.pas` | Resolver contornos e áreas de uma caixa | Bounds, raios e métricas → contornos, área interna e extensão visual. |
| `SkiaBorderGeometry.pas` | Resolver a região ocupada pela borda | Caixa e especificação da borda → contornos externo/interno e regiões necessárias. |
| `SkiaBackgroundRenderer.pas` | Desenhar o preenchimento de fundo | Forma de preenchimento e brush resolvido → pixels do background. |
| `SkiaBorderRenderer.pas` | Desenhar a borda | Geometria de borda e aparência resolvida → pixels da borda. |
| `SkiaTextLayout.pas` | Preparar o texto e suas métricas | Conteúdo, fonte, largura e regras → layout de texto reutilizável. |
| `SkiaTextRenderer.pas` | Desenhar texto previamente preparado | Layout e origem → pixels do texto. |
| `SkiaImageRenderer.pas` | Desenhar imagem preparada | Recurso, origem, destino e amostragem → pixels da imagem. |
| `SkiaVectorRenderer.pas` | Desenhar recurso vetorial preparado | Recurso vetorial, viewport e aparência → pixels do vetor. |
| `SkiaFocusRingRenderer.pas` | Desenhar indicador visual de foco | Geometria e aparência do indicador → pixels do foco. |
| `SkiaShadowRenderer.pas` | Desenhar sombra de uma forma | Forma, deslocamento e parâmetros de sombra → pixels da sombra. |
| `SkiaInputComposer.pas` | Ordenar as partes visuais de um input | Plano de pintura pronto → chamada dos painters na ordem definida. |

`SkiaBorderGeometry` só merece unit própria se o algoritmo e o contrato justificarem essa separação. Em um início pequeno, a geometria da borda pode pertencer à responsabilidade coesa de geometria da caixa. A análise deve justificar a divisão e evitar dois resolvedores calculando a mesma informação independentemente.

O compositor de inputs é uma composição de família. Botões e containers podem precisar de outras composições, reutilizando as mesmas primitivas. Isso não exige construir um novo framework completo de árvore de cena.

### Preparação, integração e recursos

| Unit proposta | Responsabilidade única | Limite |
|---|---|---|
| `ComponentVisualState.pas` | Representar estados de interação e apresentação | Não desenha nem acessa o banco de dados. |
| `ComponentStyleResolver.pas` | Resolver aparência a partir de tokens, estados e overrides | Não mede o componente nem chama o canvas. |
| `InputLayoutCalculator.pas` | Calcular posições de label, editor, helper, ícones e ações | Não pinta nem dispara eventos. |
| `SkiaImageAssetCache.pas` | Reutilizar imagens prontas | Não decide aparência ou leiaute. |
| `SkiaTextLayoutCache.pas` | Reutilizar layouts de texto | Não altera o conteúdo do controle. |
| `VclSkiaColorConverter.pas` | Converter cores da fronteira VCL | Não transfere semântica de `TColor` diretamente para ARGB. |
| `VclSkiaSurfaceOwner.pas` | Administrar superfície/buffer e sua vida útil | Não desenha borda ou texto. |
| `VclSkiaPaintAdapter.pas` | Integrar o ciclo normal de pintura com o motor | Conhece a região e a apresentação do host. |
| `VclSkiaStyleHookAdapter.pas` | Integrar caminhos de StyleHook com o mesmo motor | Trata as particularidades da região cliente ou não cliente. |
| `VclInputAccessibilityAdapter.pas` | Expor semântica de interação e acessibilidade | Consome estado e geometria; não analisa pixels para adivinhar significado. |

Caches especializados só devem ser criados quando existir recurso reutilizável e benefício demonstrável. Um repositório que já possua serviços equivalentes deve reaproveitá-los se seus contratos forem adequados.

### Direção das dependências

O núcleo gráfico pode depender da RTL e do binding Skia validado. Os adaptadores dependem do núcleo e da VCL/Windows necessários. O resolvedor de aparência pode receber uma paleta proveniente de um adaptador de estilos; painters não consultam `StyleServices` diretamente.

Background e borda não chamam um ao outro. Ambos recebem geometrias produzidas pela mesma preparação. O compositor chama os dois. Serviços de geometria não dependem de serviços de pintura.

Fornecer as dependências do compositor por construção ou pela infraestrutura de composição já existente. A montagem acontece fora da pintura. Não resolver serviços globais nem construir toda a cadeia de painters dentro de cada `Paint`. Essa regra não obriga a criar uma interface para cada operação pequena; o contrato deve justificar a abstração.

## 4. Fluxo de preparação e pintura

```mermaid
flowchart TD
    A["Estado e propriedades"] --> B["Aparência resolvida"]
    B --> C["Layout e geometria"]
    C --> D["Plano de pintura"]
    D --> E["Composição Skia"]
    E --> F["Apresentação VCL"]
    C --> G["Áreas de interação"]
    A --> H["Semântica acessível"]
    C --> H
```

### Etapas e responsabilidades

1. O componente ou controlador recebe mudança de propriedade, tamanho, tema, DPI ou interação.
2. O estado é atualizado. Alterações são agrupadas quando adequado, inclusive durante carregamento e atualização em lote.
3. O resolvedor de estilo produz cores, brushes, espessuras, fontes e efeitos correspondentes.
4. Layout e geometria calculam as regiões afetadas. Texto é medido pelo mesmo mecanismo que será usado no desenho.
5. A preparação produz um plano coerente de pintura e suas dependências de recursos.
6. O adaptador agenda a invalidação da área necessária.
7. Na pintura, o adaptador prepara o destino e a transformação; o compositor executa os painters.
8. O host apresenta o resultado conforme sua política de buffer e transparência.

O primeiro desenho ou uma alteração de tamanho pode exigir reconstruir dados preparados. O requisito é separar responsabilidades e evitar alterações reentrantes do controle durante `Paint`; não impor artificialmente que nenhuma preparação possa ocorrer de forma preguiçosa.

## 5. Contratos e parâmetros

### 5.1 Duas representações

**Especificação declarativa:** o que o consumidor configura, como largura de borda, raio, cor e posição do ícone.

**Parâmetros preparados:** o que o painter necessita para executar, como região exata da borda, brush resolvido e imagem decodificada.

Não entregar simultaneamente um path calculado e outra combinação de bounds/raio/largura para que o painter recalcule uma forma possivelmente diferente. A fonte da geometria deve ser única.

### 5.2 Assinaturas conceituais

Os tipos abaixo são contratos propostos, não declarações fornecidas pelo Skia4Delphi. O Astra deve confirmar a sintaxe e os recursos da versão real antes de implementar.

```pascal
procedure TSkiaBackgroundRenderer.Render(
  const AContext: TSkiaRenderContext;
  const AParameters: TSkiaBackgroundPaintParameters);

procedure TSkiaBorderRenderer.Render(
  const AContext: TSkiaRenderContext;
  const AParameters: TSkiaBorderPaintParameters);
```

`AParameters` contém apenas dados pertinentes àquela operação. Não recebe `TControl`, callback para buscar estado global, contêiner de DI nem um objeto universal com todo o sistema.

### 5.3 Contexto mínimo

| Informação | Contrato |
|---|---|
| Canvas | `ISkCanvas` válido, emprestado para a chamada; não armazenar para desenhar depois. |
| Coordenadas | Convenção lógica definida no capítulo 12; transformação do host já estabelecida. |
| Escala efetiva | Informação para decisões que realmente dependem de pixels; não é autorização para escalar novamente. |
| Região disponível | Clip efetivo e limites do destino, com espaço de coordenadas declarado. |
| Características do destino | Apenas as necessárias: por exemplo, composição/alpha ou capacidades utilizadas. |

Tempo, animação, estado e recursos devem ser fornecidos nos parâmetros apropriados. O contexto não deve crescer até virar um localizador de todos os serviços.

### 5.4 Validação e imutabilidade

- Validar especificações na preparação; manter guardas baratos para dimensões vazias na pintura.
- Bounds de área nula resultam em operação vazia, sem alocar superfície inválida.
- Rejeitar NaN, infinito, comprimentos negativos e combinações incompatíveis na fronteira definida.
- Estabelecer comportamento para dados inválidos: diagnóstico em desenvolvimento e resposta controlada em execução, sem engolir exceções indiscriminadamente.
- Opacidade varia de 0 a 1; a política de rejeição ou normalização deve ser única e testada.
- `const` em Delphi não torna profundamente imutáveis os objetos, interfaces ou arrays referenciados. O contrato deve proibir sua alteração durante o frame.
- Publicar um novo conjunto coerente de dados preparados quando houver mudança; não modificar no meio do desenho um path compartilhado com outro painter.

## 6. Geometria compartilhada

### 6.1 Áreas distintas

| Área | Significado |
|---|---|
| Caixa de referência | Área definida pelo contrato de layout do componente. |
| Contorno externo | Limite externo da forma/borda conforme o alinhamento escolhido. |
| Contorno interno | Limite interno da borda; pode ficar vazio em controles muito pequenos. |
| Área de conteúdo | Região disponível após borda e espaçamento interno. |
| Limites visuais | Extensão total ocupada por desenho, foco e efeitos. |
| Área de interação | Região usada para ações; pode incluir expansão intencional e documentada. |

Separar essas áreas evita usar o mesmo `Rect` para conteúdo, contorno, sombra e clique sem considerar seus significados.

### 6.2 Raios

Representar os quatro cantos. Quando necessário, cada canto possui raio horizontal e vertical. O conjunto precisa ser normalizado para caber na caixa, respeitando as somas de raios adjacentes. Não basta limitar cada canto isoladamente à metade da largura ou altura.

O Skia documenta raios por canto e redução proporcional quando as curvas se sobrepõem. A implementação deve confirmar a representação equivalente no binding utilizado e testar o comportamento nos limites. [5]

O contorno interno deve derivar das espessuras e do contorno externo. Bordas assimétricas exigem tratamento dos raios internos e normalização novamente quando necessário. Se não existir área interna válida, a geometria deve representá-la explicitamente, sem retângulos invertidos.

### 6.3 Alinhamento da borda

Recomendação inicial: **borda interna**, com a caixa indicando seu limite externo. Bordas centralizadas e externas são extensões condicionadas a demanda.

Se esses alinhamentos forem incluídos, definir como eles alteram contorno, conteúdo e extensão visual. Não assumir que mudar `StrokeWidth` resolve automaticamente o alinhamento solicitado.

### 6.4 Interação e efeitos

A área clicável usa o mesmo sistema de coordenadas e deriva do layout preparado. Uma ação pequena pode receber área de toque maior, desde que isso seja intencional e não se sobreponha indevidamente às ações vizinhas.

Sombra e foco externos ampliam os limites visuais. A invalidação precisa considerar a união entre a região visual antiga e a nova; caso contrário, uma mudança pode deixar resíduos.

O controle não ganha permissão para desenhar fora da região disponível da janela por possuir uma sombra externa. O host precisa reservar margem ou oferecer uma camada apropriada. Esse limite deve constar do contrato de apresentação.

## 7. Desenhador de background

**Responsabilidade:** preencher a forma recebida com a modalidade de background especificada.

### 7.1 Parâmetros de configuração

| Parâmetro | Semântica | Escopo sugerido |
|---|---|---|
| Modalidade | Nenhum e sólido inicialmente; gradiente linear e outras variantes quando necessárias | Gradientes condicionados aos casos reais. |
| Cor | Cor lógica com alpha, no formato estabelecido | Inicial. |
| Opacidade local | Intensidade do preenchimento, sem redefinir a opacidade do grupo | Inicial. |
| Área de preenchimento | Forma externa ou interna definida pela política do componente | Inicial. |
| Stops de gradiente | Posições e cores ordenadas | Quando houver gradiente. |
| Origem e destino do gradiente | Coordenadas lógicas ou normalizadas, explicitamente declaradas | Quando houver gradiente. |
| Repetição do gradiente | Modo de extensão fora do intervalo | Conforme os casos reais. |
| Centro e raio | Geometria do gradiente radial | Extensão. |
| Imagem | Referência a recurso já preparado | Extensão. |
| Origem, ajuste e alinhamento | Recorte e posicionamento da imagem | Com imagem. |
| Amostragem e repetição | Política de qualidade e preenchimento | Com imagem. |
| Composição | Padrão documentado, com outros modos apenas quando necessários | Padrão inicial de composição sobre o destino. |

Usar configurações por modalidade, com estados válidos bem definidos. Evitar um conjunto de flags que permita solicitar simultaneamente sólido, radial e imagem sem ordem ou semântica clara.

### 7.2 Parâmetros recebidos pelo painter

- Geometria/clip final do preenchimento.
- Brush ou recurso resolvido correspondente à modalidade.
- Opacidade local e política de composição aplicáveis.

O painter não recebe estado hover, nome do tema, caminho de arquivo nem o componente proprietário.

### 7.3 Regras de execução

1. `Nenhum` e opacidade zero não desenham nem apagam conteúdo anterior.
2. Fundo transparente compõe com um destino previamente preparado. Obter pixels do pai é responsabilidade do host.
3. O background não desenha borda, sombra, foco, texto ou botões.
4. O background não limpa indiscriminadamente a superfície. A política de limpeza pertence ao proprietário do destino.
5. Fundo e borda usam contornos compatíveis; a política de preenchimento sob a borda deve ser documentada para evitar frestas e variações de alpha.
6. Gradientes exigem stops válidos e regra definida para geometria degenerada.
7. Decodificação de imagem/SVG acontece fora do caminho frequente de pintura.

### 7.4 Casos de aceite específicos

- Retângulo sem raio e com raios diferentes por canto.
- Background sem borda e com borda semitransparente.
- Gradiente em componente redimensionado.
- Fundo transparente sobre duas cores de destino diferentes.
- Recurso ausente seguindo uma política explícita de fallback.
- Chamadas sucessivas de background sólido após gradiente, sem vazamento de shader.

## 8. Desenhador de bordas

**Responsabilidade:** pintar a região correspondente à borda com a aparência recebida.

### 8.1 Especificação declarativa

| Parâmetro | Semântica | Escopo sugerido |
|---|---|---|
| Presença | Ausente ou presente | Inicial. |
| Espessuras | Esquerda, topo, direita e base; atalho uniforme permitido | Inicial. |
| Brush/cor | Aparência da borda; cor única na primeira implementação | Inicial. |
| Raios | Geometria de cada canto, entregue ao resolvedor | Inicial. |
| Alinhamento | Interno inicialmente | Externo/central como extensão. |
| Opacidade local | Alpha adicional da borda | Inicial. |
| Estilo | Sólido inicialmente | Tracejado/pontilhado conforme demanda. |
| Antialiasing | Política consistente com a forma e o destino | Inicial. |
| Cores por lado | Aparência de regiões laterais distintas | Extensão. |
| Padrão e fase de traço | Comprimentos, unidade e continuidade no perímetro | Com tracejado. |
| Junção e terminação | Comportamento nos encontros e extremidades aplicáveis | Conforme algoritmo escolhido. |
| Hairline explícita | Linha de um pixel de dispositivo, distinta de largura zero do componente | Somente se necessária. |

### 8.2 Parâmetros preparados

- Região de borda, ou contornos externo/interno e regra de preenchimento apropriada.
- Aparência resolvida.
- Segmentos/regiões adicionais somente para modalidades que precisam deles.
- Dados de traço já normalizados quando esse recurso existir.

Espessuras e raios configuráveis pertencem à preparação geométrica. O painter não cria uma segunda interpretação desses valores.

### 8.3 Largura zero

No contrato da biblioteca, espessura zero significa ausência daquela borda. Isso precisa ser traduzido explicitamente: no Skia, largura de stroke zero representa hairline, com largura de um pixel em coordenadas de dispositivo. Repassar zero diretamente causaria desenho onde o consumidor solicitou ausência. [4]

### 8.4 Bordas assimétricas e transparência

Usar geometria de contorno externo/interno quando apropriado. Quatro strokes independentes podem se sobrepor nos cantos, produzindo opacidade e cor diferentes. Cores distintas por lado exigem regra de encontro e regiões sem sobreposição indevida.

Se a borda ocupar toda a caixa, o interior pode ser vazio. Essa é uma condição geométrica tratável, não uma razão para gerar paths inválidos.

### 8.5 Fundo e foco permanecem separados

Para um input inválido e focado, o estilo pode resolver uma borda de erro e um indicador de foco separado. O desenhador de bordas não pergunta se o controle está focado, nem acrescenta um halo automaticamente.

### 8.6 Casos de aceite específicos

- Largura zero sem pixels de borda.
- Espessura uniforme e assimétrica.
- Valores fracionários em escalas de 125% e 150%.
- Raios maiores que os bounds e raios diferentes entre cantos.
- Borda mais espessa que o espaço interno.
- Alpha parcial sem cantos mais escuros por sobreposição acidental.
- Forma pequena, vazia ou totalmente recortada.
- Estado de canvas e recursos preservado após a chamada.

## 9. Texto, imagens e efeitos

### Texto

Separar preparação do texto e desenho. O layout define fonte, conteúdo, largura disponível, alinhamento, quebra, truncamento, direção e demais regras exigidas. O renderer usa esse resultado e suas métricas.

Evitar medir com GDI e desenhar com outro mecanismo sem uma compatibilidade explicitamente demonstrada. Para texto que necessita shaping ou fallback, selecionar a API adequada da versão disponível; uma chamada simples de desenho não deve ser presumida suficiente. O Skia documenta limitações de shaping/fallback em APIs simples de texto. [3]

Tamanho de fonte em pontos e tamanho lógico em DIPs precisam de conversão definida. O painter não pode confundir esses valores nem aplicar DPI novamente.

### Imagens e ícones

O recurso chega carregado, com identidade/revisão, dimensões e política de amostragem. Um ícone monocromático pode admitir tint; um SVG multicolorido deve preservar suas cores por padrão, salvo configuração explícita.

O resolvedor de layout reserva a área do ícone. O painter não altera tamanho do input para acomodá-lo. Cache de recursos e cálculo de ajuste não devem ser duplicados em cada componente.

### Sombras

Definir forma de origem, cor, deslocamento e parâmetro de desfoque. Se a API interna utilizar sigma, documentar essa unidade; não expor um campo chamado raio e usá-lo como sigma sem conversão definida.

Calcular extensão visual conservadora e testada. Não recortar a sombra externa pelo clip interno do conteúdo. Sombra interna e externa possuem semânticas distintas.

### Backdrop e loading

Escurecimento pode ser uma composição de preenchimento. Desfocar o conteúdo atrás exige uma origem de backdrop explícita e uma política de atualização. Esse recurso pertence à integração/composição de efeitos, não a uma flag que faz o background capturar a tela durante cada paint.

O agendamento de animação pertence ao componente/serviço de animação. O desenhador recebe progresso ou tempo de referência preparado. Não criar timer, consultar relógios independentes ou chamar `ProcessMessages` dentro de painters.

## 10. Estado e resolução de aparência

Estados não precisam ser mutuamente exclusivos. Um componente pode estar focado, inválido e somente leitura ao mesmo tempo.

Modelo conceitual de dimensões:

- Disponibilidade: enabled/disabled.
- Edição: editável/somente leitura.
- Ponteiro: fora/dentro/pressionado.
- Foco: ausente/presente, incluindo política de indicação por teclado.
- Seleção: selecionado ou não, quando aplicável.
- Validação: neutro/erro/aviso/sucesso, conforme o componente.
- Operação: ocioso/carregando.

O resolvedor aplica a precedência **por atributo visual**. Exemplo proposto: validação define cor da borda, foco define anel, disabled altera paleta e loading define overlay. Disponibilidade funcional e bloqueio de interação pertencem ao componente/controlador; chegam ao resolvedor como estado já definido. A regra final deve respeitar o produto existente.

Tokens fornecem cores, espaçamentos, fontes e métricas. A marca DAC pode ser um conjunto de tokens; o motor não deve ter navy, laranja ou verde gravados em seus algoritmos.

Mudança de cor normalmente invalida pintura. Mudança de fonte, espessura ou espaçamento pode exigir recalcular métricas/layout. A classificação da mudança deve estar fora do painter.

## 11. Composição, clipping e opacidade

### 11.1 Ordem de referência

Uma composição inicial possível para um input é:

1. Sombra externa, dentro da região disponível do host.
2. Background.
3. Conteúdo recortado: texto, ícones e ações, conforme a região.
4. Borda.
5. Indicador de foco.
6. Overlay/loading, respeitando a política da família.

Essa ordem é uma decisão explícita de composição. Uma camada nativa de edição pode não participar do mesmo bitmap; nesse caso, o plano precisa mostrar essa fronteira e seu proprietário. Evitar afirmar que todos os elementos se tornam atômicos apenas por chamar um compositor.

### 11.2 Isolamento de canvas

Uma operação que altera matriz ou clip deve restaurá-los, inclusive em erro. A documentação de `SkCanvas` distingue `save/restore`, que preservam estado de matriz e recorte, de `saveLayer`, que envolve superfície intermediária. A tradução para métodos Pascal depende do binding confirmado. [3]

Restaurar o canvas não restaura alterações em um paint mutável compartilhado. Recursos reutilizados devem ser exclusivos no contexto de uso e receber todos os atributos necessários, incluindo remoção de shader, filtro e path effect anteriores.

### 11.3 Alpha

Definir separadamente alpha da cor, opacidade local de uma primitiva e opacidade do grupo inteiro. Aplicar opacidade em cada camada pode produzir resultado diferente de aplicá-la ao conjunto já composto.

A composição de grupo pode exigir superfície/camada intermediária. Não usar `SaveLayer` por hábito em toda operação; justificar o efeito e o custo.

Cores lógicas Skia não devem ser premultiplicadas manualmente somente porque o destino usa pixels premultiplicados. O Skia diferencia cores lógicas e representação de pixels. Na apresentação Windows, `AlphaBlend` com alpha por pixel exige o formato apropriado e alpha premultiplicado. [6][9]

Converter cores da fronteira VCL explicitamente. `TColor`, cores de sistema e `TAlphaColor` não devem ser tratados como valores intercambiáveis por cast. `ColorToRGB` resolve uma etapa da conversão; a montagem do ARGB e sua política de alpha devem ser corretas. [7][8]

## 12. DPI e espaços de coordenadas

**Convenção de referência:** layout e geometria em unidades lógicas com base em 96 DPI; adaptador estabelece a transformação necessária no canvas uma única vez.

Uma convenção em pixels físicos também pode ser mantida se o repositório já a utilizar de forma consistente e a mudança não trouxer benefício. O requisito obrigatório é ter um contrato único, com conversões nas fronteiras.

### Regras

- Não presumir que `Width`, `Height`, `ClientRect` ou coordenadas de mouse VCL já estejam em DIPs.
- Verificar se o canvas recebido de um evento já possui transformação aplicada.
- Não multiplicar a espessura por DPI e também escalar o canvas.
- Tratar origem da área cliente, da área não cliente e do buffer separadamente.
- Aplicar transformação inversa adequada na interação quando necessária.
- Evitar arredondar toda a geometria para inteiros.
- Não aplicar deslocamento de meio pixel de forma universal. O ajuste depende da transformação e da primitiva.
- Reavaliar recursos dependentes de tamanho/escala ao mudar DPI.
- Usar a escala efetiva da janela/controle, conforme suporte validado, em vez de uma suposição global para todos os monitores.

O Windows documenta mudanças de DPI por janela e a referência de 96 DPI. Isso fundamenta a necessidade de tratar mudança de monitor como entrada do sistema de layout e recursos. [10]

## 13. Recursos, cache e propriedade

### 13.1 Propriedade

| Recurso | Regra proposta |
|---|---|
| Canvas recebido | Emprestado durante a chamada; não liberado nem retido pelo painter. |
| Bitmap/superfície de apresentação | Pertence ao host ou serviço de superfície explicitamente identificado. |
| Objeto Delphi retornado como classe | O receptor assume propriedade quando esse for o contrato; exceções precisam estar documentadas. |
| Interfaces Skia e recursos referenciados | Respeitar o ciclo de vida do binding; não aplicar `Free` indiscriminadamente. |
| Path/layout/imagem compartilhados | Contrato de leitura estável durante o frame; mutação controlada fora dele. |
| Recurso de cache | Cache controla retenção; consumidor recebe referência com validade documentada. |
| Buffer de pixels externo | Quem fornece a memória mantém sua validade durante todo o uso nativo. |

Records com interfaces e arrays exigem cuidado com cópias e compartilhamento. Evitar gerenciamento bruto de memória que ignore campos gerenciados.

### 13.2 Cache com finalidade

| Recurso | Elementos que podem participar da chave |
|---|---|
| Geometria | Dimensões, espessuras, raios, alinhamento e política de ajuste a pixels. |
| Texto | Texto, fonte real/fallback, tamanho, largura, direção, idioma e opções de layout. |
| Imagem | Identidade/revisão do asset e transformações que façam parte do resultado armazenado. |
| Rasterização de vetor | Identidade, viewport, escala e aparência que alterem os pixels. |
| Superfície | Tamanho físico, formato, alpha, características do destino e backend pertinente. |

Cada cache precisa de limite de retenção/memória e regra de invalidação. Incluir somente os fatores que afetam aquele recurso; cor do texto não exige recalcular geometria quando o mecanismo permitir separar cor e layout.

Não criar cache de todo retângulo sem avaliar custo. Não reconstruir bitmaps, decodificar imagens ou formatar texto completo a cada passagem do mouse sem necessidade. Medir antes de adotar pools complexos de paints.

### 13.3 Threads e backend

O caminho VCL segue sua integração de UI. Trabalho em segundo plano exige tarefa isolada, recurso com uso concorrente comprovadamente suportado e entrega sincronizada. Não compartilhar canvas, superfície ou paint mutável simultaneamente por conveniência.

Superfícies raster e GPU são destinos diferentes. A documentação de Skia descreve pixels em memória CPU ou GPU; o caminho realmente utilizado deve ser identificado. Uma integração por bitmap não comprova aceleração GPU. [11]

Não transferir recursos ligados a um contexto GPU para outro sem suporte confirmado. Uso de GPU, múltiplas threads ou renderização assíncrona não é requisito inicial automático.

## 14. Integração VCL e StyleHook

### 14.1 Dois caminhos, mesmo desenho

O componente pode integrar o motor por seu caminho normal de pintura. Um StyleHook pode adaptar outro caminho, inclusive de região não cliente, quando aplicável. O motor não deve exigir que um estilo VCL esteja ativo para conhecer cores e desenhar formas.

A análise deve verificar quais condições ativam os hooks na versão utilizada. Registrar um hook não deve ser tratado como garantia de que ele será chamado em qualquer modo do sistema.

### 14.2 Adaptador fino

O adaptador prepara região, coordenadas, superfície, propriedades capturadas e apresentação. Ele não repete algoritmos de borda e background.

`TCanvas` e `ISkCanvas` pertencem a contratos diferentes; não converter um no outro por cast. A integração documentada com bitmap, como `SkiaDraw`, é uma alternativa a avaliar, não uma escolha universal já imposta. [1][2]

Não assumir que substituir o renderizador FMX via `GlobalUseSkia` troca automaticamente a pintura VCL. A documentação do projeto apresenta essa configuração no contexto FMX. [1]

### 14.3 Um dono de pintura por região

Mapear quem limpa e quem desenha cada região. `Paint`, `WM_PAINT`, `WM_ERASEBKGND`, `PaintNC`, `WM_NCPAINT`, controles filhos e chamadas herdadas devem ser analisados como parte do fluxo real.

Suprimir limpeza de fundo só é correto quando o contrato de cobertura daquela região permite. Desativar indiscriminadamente a pintura herdada pode remover comportamento necessário. Double buffering é parte da apresentação e não uma solução universal para disputa entre proprietários de pintura.

Pintores não chamam `Invalidate`, `Repaint`, `Update`, `ProcessMessages`, `SetBounds` ou criação de HWND. Atualização de estado e agendamento permanecem fora do desenho.

### 14.4 Transparência e apresentações parciais

O host decide se a superfície será opaca, transparente, preservada parcialmente ou recomposta com background. Uma cópia opaca de pixels não implementa composição alpha por si só.

Se houver atualização parcial, a nova pintura deve reconstruir o conteúdo necessário daquela região, considerando o destino prévio. Repetir preenchimento semitransparente sobre pixels antigos sem recompor o fundo pode acumular alpha e alterar o resultado.

## 15. Inputs e acessibilidade

Se houver uma base como `InputCustom`, ela deve coordenar comportamento comum sem concentrar algoritmos gráficos. Sua existência e responsabilidade precisam ser confirmadas no repositório.

### Decisão para campos editáveis

Avaliar primeiro a preservação do editor nativo responsável por texto, caret, seleção, teclado, máscara e IME. Skia pode desenhar o entorno, os rótulos, ícones e demais partes, com fronteiras claras para o que continua nativo.

Um editor completamente desenhado requer contratos adicionais de edição, composição de texto, seleção, clipboard, acessibilidade e automação. Essa mudança deve ser justificada separadamente; modernização visual não exige automaticamente substituir o mecanismo de entrada.

### Semântica de interação

Componentes devem expor função, nome, valor, disponibilidade, foco e ações pertinentes. Identificadores precisam ser estáveis no escopo adequado. Botões internos e ações desenhadas podem precisar de representação semântica própria.

UI Automation utiliza providers para expor elementos e pode representar partes de controles customizados. A escolha do provider/adaptador depende do componente e da versão; desenhar pixels não cria esse contrato automaticamente. [12]

O painter de borda não implementa acessibilidade. O adaptador semântico consome estado e geometria quando necessário. Testes por API semântica devem ser complementados por mouse/teclado real nos casos em que hit test, navegação e entrada precisam ser comprovados.

## 16. Compatibilidade Delphi

Tratar compatibilidade como contratos distintos:

| Contrato | Verificações |
|---|---|
| Código-fonte público | Classes, units públicas, assinaturas, interfaces, visibilidade e extensão. |
| DFM/persistência | Classes persistidas, propriedades `published`, `default`, `stored`, coleções, referências, subcomponentes, `DefineProperties` e `Loaded`, quando existentes. |
| Packages/IDE | Runtime/design time, registro, editores, recursos, instalação e comportamento no designer. |
| Distribuição binária, quando existente | Forma de distribuição por fontes, DCUs, BPLs e outros artefatos; packages/consumidores que precisarão ser reconstruídos. |
| Execução | Foco, edição, eventos, sequência observável, mensagens, criação/destruição e tamanhos. |
| Automação | Identificação, árvore de elementos, padrões, valores e notificações. |

O Delphi persiste formulários e propriedades em arquivos DFM; a migração deve comprovar que componentes antigos continuam sendo restaurados corretamente. [13]

Manter um nome de propriedade não basta como estratégia completa. O diagnóstico deve verificar seus valores padrão, persistência e ciclo de aplicação. Mudanças de hierarquia exigem análise dos efeitos em todos esses contratos.

Quando houver distribuição de artefatos compilados, diferenciar compatibilidade de fonte de compatibilidade binária. Preservar assinaturas públicas não é prova suficiente de que consumidores já compilados continuarão compatíveis. Identificar a necessidade de reconstrução conforme versões e forma real de distribuição, sem ampliar essa frente para plataformas ou consumidores inexistentes.

Preservar convenções de nomenclatura, encoding e organização existentes quando adequadas. Não executar renomeações globais ou mudanças de namespace apenas por preferência estética. Justificar cada refatoração pela necessidade da migração ou por um defeito/risco demonstrado.

## 17. Testes e critérios de qualidade

### 17.1 TDD na área migrada

1. Caracterizar o comportamento que precisa permanecer.
2. Escrever testes do contrato novo ou da correção pretendida.
3. Implementar a menor mudança que satisfaça o contrato.
4. Refatorar mantendo as verificações relevantes.
5. Submeter testes e decisões à revisão técnica.

Para um legado sem suíte, avançar por componente/família, sem exigir cobrir todo o repositório antes da primeira melhoria. DUnitX é uma opção documentada para testes Delphi; o framework real existente deve ser considerado. [14]

### 17.2 Matriz de testes

| Camada | Verificar | Evidência esperada |
|---|---|---|
| Geometria | Contornos, raios, área vazia, espessuras e bounds visuais | Invariantes e resultados independentes do algoritmo. |
| Estilo | Combinações de estados e precedência por atributo | Aparência resolvida esperada. |
| Renderização | Fundo, borda, clipping, alpha e isolamento | Imagens e verificações de pixels em cenários controlados. |
| Integração VCL | Criar, carregar, redimensionar, mudar tema/DPI e destruir | Cenários executados e resultados registrados. |
| Persistência | DFM antigo e ida/volta de propriedades relevantes | Carregamento correto e manutenção do contrato. |
| Interação | Mouse, teclado, foco, seleção, ações e edição | Resultado funcional e regiões corretas. |
| Automação | Propriedades semânticas, ações e notificações | Inspeção e testes do contrato exposto. |
| Recursos | Retenção, invalidação, resize e ciclo de vida | Estabilidade de memória/recursos no cenário medido. |
| Desempenho | Latência de desenho e apresentação | Medição comparável à referência. |

### 17.3 Casos mínimos representativos

- Bounds vazios, pequenos e tamanhos comuns da biblioteca.
- Raios assimétricos, excessivos e quadrados.
- Bordas zero, fracionárias, uniformes e assimétricas.
- Fundo opaco e transparente; borda com alpha parcial.
- Sequência gradiente → sólido → borda → texto para detectar estado gráfico residual.
- 100%, 125%, 150% e 200% de escala, quando suportados, mais transição entre monitores.
- Estados normal, hover, pressionado, foco, disabled, read-only, erro e loading, com combinações relevantes.
- Texto longo, vazio e acentuado; outras necessidades Unicode conforme o produto.
- Tema/fonte alterados após criação, com invalidação de recursos correta.
- Caminhos com e sem estilo personalizado que a biblioteca se comprometer a suportar.
- Carregamento de DFMs representativos e verificação de eventos.

Comparações visuais precisam de fontes, assets, backend, escala e ambiente identificados. Definir tolerâncias justificadas, preservar imagens esperadas e revisar diferenças. Não atualizar automaticamente a referência para transformar uma falha em sucesso.

Não criar testes que apenas reproduzam linha por linha o cálculo da implementação. Verificar invariantes, resultados de referência, limites e comportamento observável. Mocks são úteis nas fronteiras; desenho real também precisa ser testado.

## 18. Desempenho e diagnóstico de flicker

### Medições

Registrar hardware, sistema, versões, build, backend, escala, tamanho, número de componentes e efeitos. Separar preparação, rasterização e apresentação quando a instrumentação permitir.

Medir distribuições de tempo, custo em interação, alocações relevantes, retenção de memória, invalidações e pinturas por ação. Diferenciar recursos frios e aquecidos. Estabelecer orçamentos a partir da experiência exigida pelo produto e da referência medida.

Não prometer 60 FPS, zero alocações ou percentuais de ganho universais. Recursos caros, como camadas intermediárias, filtros, rasterização repetida e cópias de buffers, devem ser localizados por evidência.

### Flicker

Uma imagem final correta não demonstra ausência de cintilação. Nos caminhos suspeitos, usar captura temporal/observação de quadros junto à instrumentação de invalidação, limpeza, pintura e apresentação.

Distinguir risco estático de defeito reproduzido. Uma leitura que encontra duas rotas de pintura pode indicar conflito; a análise precisa demonstrar quando elas se sobrepõem e como isso chega à tela.

O motor reduz duplicidade e facilita controle, mas a qualidade final depende também do host, de controles filhos, da composição e da apresentação.

## 19. Escopo inicial e evolução

### Primeira entrega proposta

Selecionar um componente real que exercite fundo, borda, conteúdo, foco e interação com escopo controlável. Não escolher antecipadamente uma substituição completa da hierarquia.

Para essa primeira entrega, considerar:

- Contrato de coordenadas e contexto.
- Aparência preparada e geometria compartilhada.
- Background nenhum/sólido; gradiente se já necessário no repositório.
- Borda interna, com espessura uniforme e por lado, cor uniforme e raios por canto.
- Integração pelo caminho de pintura realmente utilizado.
- Reaproveitamento do texto/editor nativo ou da infraestrutura existente, conforme análise.
- Testes de contrato, renderização e compatibilidade da área escolhida.
- Medição anterior/posterior e rollback delimitado.

### Extensões condicionais

Cores por lado, tracejados avançados, imagem de fundo, gradientes adicionais, sombras complexas, backdrop blur, animações, GPU e múltiplas threads entram quando houver caso de uso e suporte comprovado.

Preparar contratos extensíveis não significa implementar cada extensão. Também não deve resultar em um record gigantesco com dezenas de campos ignorados.

### Etapas de migração

1. Inventariar e reconstruir os caminhos atuais.
2. Registrar comportamento, compatibilidade e medições de referência.
3. Definir os contratos mínimos e seus testes.
4. Extrair geometria e os primeiros painters.
5. Integrar a primeira fatia funcional.
6. Validar e corrigir a arquitetura com evidência.
7. Migrar a próxima família reaproveitando as primitivas.
8. Retirar duplicações antigas somente após eliminar seus consumidores e comprovar equivalência necessária.

A coexistência temporária deve ter dono, alcance e término definidos. Evitar um conjunto de flags globais com combinações não verificadas.

## 20. Critérios de aceite da arquitetura

- Cada arquivo proposto possui responsabilidade, entradas, saídas, dependências e testes identificados.
- Background e borda possuem units próprias e não implementam um ao outro.
- A geometria tem fonte única e não é recalculada de forma divergente por painters e hit test.
- O núcleo desenha sem exigir instância de controle VCL ou StyleHook.
- O compositor ordena operações, sem absorver seus algoritmos.
- O contexto não funciona como contêiner de dependências universal.
- Pintura não muda estado, não agenda a própria repintura e não realiza I/O.
- Escala, origem, alpha e propriedade de recursos estão documentados.
- Largura zero, transparência, raios extremos e dimensão vazia possuem comportamento testado.
- O mapa de apresentação informa quem limpa, desenha e apresenta cada região.
- A migração preserva ou documenta explicitamente alterações em DFM, eventos, entrada e automação.
- A primeira implementação é delimitada e possui testes/medições reproduzíveis.
- Versões e APIs efetivamente disponíveis são confirmadas antes de escrever código de integração.
- Limitações de execução são registradas sem simular compilação ou testes que não ocorreram.

## 21. O que a análise do repositório precisa decidir

1. Quais versões de Delphi, Skia e Windows são realmente suportadas?
2. Quais controles e classes base existem, e onde está a duplicidade de desenho?
3. Qual é o caminho efetivo de pixels até a tela para cada família?
4. Quais responsabilidades já estão bem separadas e devem ser preservadas?
5. Quem mantém editor nativo, caret, seleção, IME e automação?
6. Qual contrato de coordenadas já existe e qual alteração é justificável?
7. Quais recursos exigem cache e quais são baratos o suficiente para desenho direto?
8. Quais efeitos e variantes pertencem à primeira entrega?
9. Como adaptar propriedades persistidas para configurações internas sem quebrar DFMs?
10. Qual componente oferece a melhor primeira migração e quais evidências sustentam a escolha?

O produto da análise deve permitir iniciar uma implementação concreta com risco delimitado. Perguntas devem ficar restritas às decisões que o código, a documentação e o contexto não resolvem.

## 22. Fontes primárias

Consultadas em 12/12/2026. As fontes fundamentam comportamentos de APIs. As fronteiras de módulos, nomes e etapas deste documento são propostas arquiteturais. Documentação de Skia nativo não garante que a mesma API esteja exposta com o mesmo nome no binding Delphi instalado.

1. [Skia4Delphi — documentação do projeto](https://github.com/skia4delphi/skia4delphi/blob/main/README.md). Integração, bitmaps e distinção do renderizador FMX.
2. [Embarcadero — Vcl.Skia.SkiaDraw](https://docwiki.embarcadero.com/Libraries/Florence/en/Vcl.Skia.SkiaDraw). Assinatura de integração com bitmap VCL.
3. [Skia — SkCanvas](https://api.skia.org/classSkCanvas.html). Matriz, clipping, estados, camadas e desenho de texto.
4. [Skia — SkPaint](https://api.skia.org/classSkPaint.html). Estado de pintura e semântica de stroke/hairline.
5. [Skia — SkRRect](https://api.skia.org/classSkRRect.html). Raios por canto e normalização.
6. [Skia — SkColor](https://api.skia.org/SkColor_8h.html). Representação de cores e alpha.
7. [Embarcadero — ColorToRGB](https://docwiki.embarcadero.com/Libraries/Florence/en/Vcl.Graphics.ColorToRGB). Conversão de cores VCL.
8. [Embarcadero — TAlphaColor](https://docwiki.embarcadero.com/Libraries/Florence/en/System.UITypes.TAlphaColor). Representação ARGB.
9. [Microsoft — BLENDFUNCTION](https://learn.microsoft.com/en-us/windows/win32/api/wingdi/ns-wingdi-blendfunction). Composição Windows e alpha premultiplicado.
10. [Microsoft — WM_DPICHANGED](https://learn.microsoft.com/en-us/windows/win32/hidpi/wm-dpichanged). Escala por janela e mudança de DPI.
11. [Skia — SkSurface](https://api.skia.org/classSkSurface.html). Superfícies raster/GPU e propriedade do destino.
12. [Microsoft — UI Automation Providers Overview](https://learn.microsoft.com/en-us/windows/win32/winauto/uiauto-providersoverview). Exposição semântica de controles.
13. [Embarcadero — Storing and Loading Properties](https://docwiki.embarcadero.com/RADStudio/Alexandria/en/Storing_and_Loading_Properties). Persistência de formulários e componentes.
14. [Embarcadero — DUnitX Overview](https://docwiki.embarcadero.com/RADStudio/Florence/en/DUnitX_Overview). Estrutura de testes Delphi.
