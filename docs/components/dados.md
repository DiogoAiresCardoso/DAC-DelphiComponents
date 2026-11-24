# Dados, grades e árvores

[Catálogo da DAC](../../README.md#catálogo-de-componentes) · [Instalação](instalacao.md)

## TDACSummaryCard

![Cards com indicador, valor e texto auxiliar](../gallery/card-resumo.png)

**Unit** `DAC.Components.Controls.SummaryCard`

1. Use `Title` para a métrica, `Value` para o valor já formatado e `FooterText` para período, unidade ou contexto. Formate datas e números na aplicação.
2. Configure `Appearance` para a superfície e `Status` para a situação. `IconKind` e `AccentColor` permitem ajustar a identificação visual. Inclua também a situação no texto quando ela for importante para a leitura.
3. Para personalizar o tamanho ou a cor dos textos, ajuste `TitleFont`, `ValueFont` ou `FooterFont`. Com `AutoTextHeight` ativo, o card pode aumentar para acomodar o conteúdo.

```pascal
cardSaldo.Appearance := mcsaDashboard;
cardSaldo.Title := 'Saldo em conta';
cardSaldo.Value := 'R$ 8.250,00';
cardSaldo.FooterText := 'Posição de hoje';
cardSaldo.Status := mcsSuccess;
```

`TextLayout` fornece a altura requerida e os retângulos de texto. [Cores, fontes e medição](../cards/README.md)

## TDACDBGrid

![Grade DAC com linhas de um dataset e colunas de negócio](../gallery/dbgrid.png)

**Unit** `DAC.Components.Controls.DBGrid`

1. Configure um `TDataSource` com o dataset da tela e atribua-o a `DataSource`. Abra o dataset para apresentar os registros.
2. No editor de `Columns`, adicione as colunas, atribua `FieldName` e configure `Title.Caption`, `Width` e alinhamento. Use `ReadOnly` nas colunas que apresentam dados de consulta.
3. Para ordenação, marque as colunas com `Sortable` e consulte o contrato de `OnSortRequest`. Para ações por registro, use a coleção `Actions` da coluna e trate o evento da grid.

```pascal
gridProdutos.DataSource := dsProdutos;
gridProdutos.Columns.Clear;
coluna := gridProdutos.Columns.Add;
coluna.FieldName := 'NOME';
coluna.Title.Caption := 'Produto';
coluna.Width := 200;
coluna.ReadOnly := True;
```

Declare `coluna: TDACDBGridColumn` da unit `DAC.Components.Controls.DBGrid.Column`. Os nomes de campo devem corresponder ao dataset. Reserve `LayoutKey` estável para preferências de largura e ordem. [Colunas, layout e ordenação](../dbgrid/columns.md) · [Ações, eventos e teclado](../dbgrid/actions.md)

## TDACTreeView

![Árvore DAC de itens e objetos com colunas](../gallery/treeview.png)

**Unit** `DAC.Components.Controls.TreeView`

1. Use `Columns` para configurar títulos e larguras. A primeira coluna apresenta `Text` do nó e as demais usam `SubItems`.
2. Crie uma raiz com `Items.Add(nil, Texto)` e filhos com `Items.AddChild`. Agrupe alterações em `BeginUpdate` e `EndUpdate`. Para carregar objetos da aplicação, use `LoadObjects<T>` com um mapper de chave e pai.
3. Use `SelectedItem` para a seleção atual, `SearchText` para a busca da árvore e `ExpandAll` para apresentar os ramos. A busca atua sobre o conteúdo apresentado pelo componente.

```pascal
arvore.BeginUpdate;
try
  arvore.Items.Clear;
  grupo := arvore.Items.Add(nil, 'Equipamentos');
  arvore.Items.AddChild(grupo, 'Teclados');
  arvore.Items.AddChild(grupo, 'Monitores');
finally
  arvore.EndUpdate;
end;
arvore.ExpandAll;
```

Declare `grupo: TDACTreeItem` da unit `DAC.Components.Controls.TreeView.Item`. Os itens são da árvore. Ao usar `DataObject` ou `LoadObjects<T>`, mantenha os objetos vivos enquanto a árvore estiver referenciando-os e limpe os itens antes de liberar a lista. [Carga de objetos, marcação e DFM](../treeview/README.md) · [Demo independente](../../demo-treeview/DACTreeViewDemo.dproj)

## TDACDBTreeView

![Árvore data-aware com hierarquia e caixas de marcação](../gallery/dbtreeview.png)

**Unit** `DAC.Components.Controls.DBTreeView`

1. A consulta deve devolver o catálogo completo da árvore. Configure `KeyField` com uma chave única e `ParentField` com a referência ao pai. Para raízes com sentinela própria, configure `RootValues` com o tipo do campo, por exemplo o inteiro `0`.
2. Configure `Columns` com os campos a mostrar e atribua o `TDataSource` ao controle. Use `ShowHeader` conforme a tela. A primeira coluna reserva espaço para a hierarquia.
3. Use `SelectedKey` para navegação e `CheckedKeys` para obter marcações. Para persistir marcação no dataset, configure `CheckField` com um campo Boolean. Com `CheckField` vazio, a marcação é local ao controle.

```pascal
arvoreDb.BeginUpdate;
try
  arvoreDb.KeyField := 'ID';
  arvoreDb.ParentField := 'ID_PAI';
  arvoreDb.Columns.Clear;
  coluna := arvoreDb.Columns.Add;
  coluna.FieldName := 'DESCRICAO';
  coluna.Caption := 'Categoria';
  arvoreDb.DataSource := dsCategorias;
finally
  arvoreDb.EndUpdate;
end;
```

Declare `coluna: TDACDBTreeColumn` da unit `DAC.Components.Controls.DBTreeView.Column`. O exemplo pressupõe que as raízes tenham pai nulo. Verifique `LastError` ou trate `OnDataError` ao integrar a carga. Duplicatas, ciclos e pai ausente podem invalidar o catálogo. [API, raízes e marcação](../dbtreeview/README.md) · [Demo independente](../../demo-db-treeview/DACDBTreeViewDemo.dproj)
