# Campos, seleção de valores e períodos

[Catálogo da DAC](../../README.md#catálogo-de-componentes) · [Instalação](instalacao.md)

Configure `LabelText` e `HelperText` para orientar a entrada. Atribua a regra de negócio a `OnValidate` e chame `Validate` na gravação antes de ler o valor tipado. `Required` indica a exigência no campo com rótulo. A regra de preenchimento usa `OnValidate` ou a validação intrínseca do controle, quando disponível. O manual de campos descreve as [regras de validação](../inputs/README.md#implementar-a-regra-do-campo), a [matriz de eventos](../inputs/README.md#matriz-de-eventos) e um [formulário completo com DFM](../inputs/README.md#exemplo-completo-em-delphi-e-dfm).

## TDACEdit

![Entradas de texto livre, senha, busca e máscara](../gallery/edit.png)

**Unit** `DAC.Components.Controls.Edit`

1. Escolha `EditKind` conforme o dado. Use `mekText` para texto, `mekMasked` para máscara VCL, `mekPassword` para ocultar a digitação ou `mekSearch` para uma busca visual.
2. Ajuste `MaxLength` para o comprimento e `CharCase` conforme a captura desejada. Para máscaras, `EditMask` organiza a digitação. Valide o conteúdo antes de salvar.
3. Leia `Text` após `Validate`. Use `OnChange` quando outra parte da tela precisar acompanhar a edição.

```pascal
edtDocumento.LabelText := 'CPF';
edtDocumento.EditKind := mekMasked;
edtDocumento.EditMask := '000.000.000\-00;1;_';
edtDocumento.Required := True;
edtDocumento.OnValidate := ValidarCpf;
```

`ValidarCpf` é o método do formulário. A máscara cuida do formato. A validação dos dígitos e da obrigatoriedade pertence à regra. [Modos de edição](../inputs/README.md#texto-máscara-senha-e-pesquisa)

## TDACNumericEdit

![Campos numéricos com configurações de número, moeda, peso e precisão](../gallery/numerico.png)

**Unit** `DAC.Components.Controls.NumericEdit`

1. Configure `NumericKind` primeiro e depois `DecimalPlaces`, `AllowNegative` e `UseGrouping`. Use `SuffixText` com `SuffixPosition` para reservar um espaço fixo a um símbolo como `R$` ou `%`.
2. Em modo legado, leia `Value` depois de validar o texto. Para persistência decimal exata, configure `ValueMode = nvmExactBcd` com o campo vazio, carregue com `SetValueBcd` e leia com `TryGetEditedValueBcd`.
3. No modo exato, a edição usa vírgula decimal e ponto de milhar. Na persistência, serialize o `TBcd` com o formato exigido pela aplicação.

```pascal
// Inclua Data.FmtBcd e System.SysUtils.
edtValor.ValueMode := nvmExactBcd;
edtValor.NumericKind := dnkCurrency;
edtValor.DecimalPlaces := 2;
edtValor.AllowNegative := False;
edtValor.SuffixText := 'R$';
edtValor.SuffixPosition := nspLeft;
edtValor.SetValueBcd(StrToBcd('1290.50', TFormatSettings.Invariant));
```

No método de gravação, declare `Valor: TBcd`. Prossiga apenas quando `Validate` e `TryGetEditedValueBcd(Valor)` aceitarem a entrada. [API decimal exata e limites](../inputs/README.md#valores-monetários-exatos-em-tbcd)

## TDACMemo

![Memo multilinha com texto de exemplo](../gallery/memo.png)

**Unit** `DAC.Components.Controls.Memo`

1. Reserve altura para múltiplas linhas e escolha `WordWrap` e `ScrollBars`. Para observações longas, a quebra de linha combinada com barra vertical mantém a leitura dentro do formulário.
2. Use `Text` para carregar ou obter todo o texto e `Lines` para manipular linhas individuais. Em `OnValidate`, avalie o conteúdo completo.
3. Use `ReadOnly` para consulta e preserve a possibilidade de selecionar e copiar texto.

```pascal
memObservacoes.LabelText := 'Observações';
memObservacoes.WordWrap := True;
memObservacoes.ScrollBars := ssVertical;
memObservacoes.Lines.Add('Entrega no período da manhã.');
```

Inclua `Vcl.StdCtrls` para o enumerado de rolagem. [Eventos e validação dos campos](../inputs/README.md#matriz-de-eventos)

## TDACButtonEdit

![Campo com botão de lupa à direita](../gallery/buttonedit.png)

**Unit** `DAC.Components.Controls.ButtonEdit`

1. Configure o campo como um `TDACEdit`. Use `ButtonCaption` e `ButtonWidth` para um botão com texto, ou mantenha a lupa com `ShowButtonIcon = True` e `ButtonIconKind = mikSearch`.
2. Associe `OnButtonClick` ao método que abre a seleção. Clique e F3 sem modificadores acionam o mesmo evento quando o botão está disponível.
3. Ao confirmar a seleção, atribua o código ou texto escolhido a `Text` e use `Validate` se o fluxo precisar do resultado imediatamente.

```pascal
// Inclua DAC.Components.DesignSystem.IconAssets para mikSearch.
edtCliente.LabelText := 'Cliente';
edtCliente.ShowButtonIcon := True;
edtCliente.ButtonIconKind := mikSearch;
edtCliente.OnButtonClick := AbrirPesquisaCliente;
```

Se um handler de teclado tratar F3 e já abrir a pesquisa, consuma essa tecla com `Key := 0`. [Ação e atalhos](../inputs/README.md#texto-máscara-senha-e-pesquisa)

## TDACComboBox

![Combos preenchido, editável e em estados de validação](../gallery/combobox.png)

**Unit** `DAC.Components.Controls.ComboBox`

1. Use `csDropDownList` para seleção de valores existentes ou `csDropDown` para permitir texto livre. Carregue `Items` com os textos visíveis.
2. Para persistir códigos, preencha `Values` na ordem de `Items`. Use `Value` para selecionar um código já cadastrado. Um código desconhecido limpa a seleção.
3. Use `TryGetValue` para distinguir falta de seleção de um código vazio cadastrado. Em combo editável, texto livre pode ter `ItemIndex = -1`.

```pascal
// Inclua Vcl.StdCtrls para csDropDownList.
cmbPagamento.Style := csDropDownList;
cmbPagamento.Items.Clear;
cmbPagamento.Values.Clear;
cmbPagamento.Items.Add('Pix');
cmbPagamento.Values.Add('3');
cmbPagamento.Items.Add('Boleto');
cmbPagamento.Values.Add('7');
cmbPagamento.Value := '3';
```

Depois de validar, leia `TryGetValue(Codigo)`, com `Codigo: string`. Use `Text` se o contrato aceita texto livre. [Seleção e códigos](../inputs/README.md#data-hora-memo-e-seleção)

## TDACDateTimePicker

![Entradas de data e hora, com calendário ou relógio conforme o modo](../gallery/data-hora.png)

**Unit** `DAC.Components.Controls.DateTimePicker`

1. Escolha `PickerKind = dtkDate` ou `dtkTime`. Configure `FormatString` para o modo selecionado ou deixe vazio para usar o formato curto regional. No seletor de hora, `TimeStepMinutes` ajusta o intervalo das opções.
2. Carregue `DateTime` quando houver valor. Para um campo opcional, use `AllowNull = True` e `IsNull = True` para iniciar vazio.
3. Ao salvar, chame `Validate` e leia `TryGetEditedDateTime` para obter a digitação corrente. `DateTime` sozinho pode conservar o último valor confirmado enquanto a máscara está incompleta.

```pascal
dtpEntrega.PickerKind := dtkDate;
dtpEntrega.LabelText := 'Data de entrega';
dtpEntrega.AllowNull := True;
dtpEntrega.IsNull := True;
```

Depois de `Validate` aceitar um valor opcional vazio, trate a ausência separadamente da data preenchida. [Leitura segura e eventos](../inputs/README.md#leitura-segura-de-data-e-hora)

## TDACQuickPeriodPicker

![Atalho Período rápido ao lado dos campos Data inicial e Data final](../gallery/periodo-rapido.png)

| Grade de meses | Grade de anos |
| --- | --- |
| ![Meses e ação para selecionar o ano inteiro](../gallery/periodo-rapido-meses.png) | ![Anos disponíveis para escolha](../gallery/periodo-rapido-anos.png) |

**Unit** `DAC.Components.Controls.QuickPeriodPicker`

1. Adicione dois `TDACDateTimePicker` distintos com `PickerKind = dtkDate`. Associe-os a `StartDatePicker` e `EndDatePicker`.
2. Abra **Período rápido**, use o cabeçalho do ano para trocar de grade e confirme um mês ou **Usar ano inteiro**. Para aplicar por código, chame `SelectMonth` ou `SelectYear`.
3. Trate `OnPeriodSelected` para reagir depois que ambos os campos tiverem sido atualizados. Os limites são inclusivos e representam datas à meia-noite. Se a consulta usa carimbo de data e hora, o limite exclusivo pode ser o dia seguinte à data final.

```pascal
periodo.StartDatePicker := dtpInicio;
periodo.EndDatePicker := dtpFim;
periodo.OnPeriodSelected := PeriodoSelecionado;
periodo.SelectMonth(2026, 2);
```

O handler recebe `Sender: TObject`, `AKind: TDACQuickPeriodKind` e `const AStartDate, AEndDate: TDateTime`. A tela pode consultar no evento ou aguardar o botão **Aplicar**. [Contrato do seletor de períodos](../inputs/README.md#leitura-segura-de-data-e-hora)
