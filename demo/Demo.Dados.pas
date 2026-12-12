unit Demo.Dados;

interface

uses
  Datasnap.DBClient,
  DAC.Components.Controls.TreeView;

const
  TotalPedidos = 82;

procedure CarregarPedidos(ADados: TClientDataSet; APagina, ATamanho: Integer);
procedure CarregarCategorias(ADados: TClientDataSet; AArvore: TDACTreeView);

implementation

uses
  Data.DB,
  System.Math,
  System.Variants,
  DAC.Components.Controls.TreeView.Item;

procedure CarregarPedidos(ADados: TClientDataSet; APagina, ATamanho: Integer);
const
  Clientes: array[0..5] of string = ('Ana Martins', 'Pedro Nunes', 'Carla Lopes',
    'Bruno Melo', 'Luísa Souza', 'Lucas Pereira');
  Cidades: array[0..5] of string = ('São Paulo', 'Campinas', 'Maringá',
    'Curitiba', 'Santos', 'Sorocaba');
  Situacoes: array[0..2] of string = ('Entregue', 'Em rota', 'Pendente');
var
  I, LInicio, LOrdem: Integer;
begin
  ADados.DisableControls;
  try
    if not ADados.Active then
    begin
      ADados.FieldDefs.Add('ID', ftInteger);
      ADados.FieldDefs.Add('NOME', ftString, 48);
      ADados.FieldDefs.Add('CIDADE', ftString, 40);
      ADados.FieldDefs.Add('TOTAL', ftCurrency);
      ADados.FieldDefs.Add('SITUACAO', ftString, 20);
      ADados.CreateDataSet;
      TCurrencyField(ADados.FieldByName('TOTAL')).DisplayFormat := '#,##0.00';
    end
    else
      ADados.EmptyDataSet;
    LInicio := (APagina - 1) * ATamanho;
    for I := LInicio to Min(TotalPedidos, LInicio + ATamanho) - 1 do
    begin
      LOrdem := (I * 31) mod TotalPedidos;
      ADados.AppendRecord([1001 + I, Clientes[I mod 6], Cidades[I mod 6],
        125.75 + (I * 73 mod 445), Situacoes[Ord(LOrdem >= 56) + Ord(LOrdem >= 72)]]);
    end;
    ADados.First;
  finally
    ADados.EnableControls;
  end;
end;

procedure CarregarCategorias(ADados: TClientDataSet; AArvore: TDACTreeView);
const
  Grupos: array[0..2] of string = ('Escritório', 'Informática', 'Embalagens');
  Produtos: array[0..5] of string = ('Cadernos', 'Canetas', 'Teclados',
    'Monitores', 'Caixas', 'Envelopes');
var
  I, J: Integer;
  LGrupo: TDACTreeItem;
begin
  ADados.FieldDefs.Add('ID', ftInteger);
  ADados.FieldDefs.Add('PAI', ftInteger);
  ADados.FieldDefs.Add('NOME', ftString, 48);
  ADados.CreateDataSet;
  ADados.DisableControls;
  AArvore.Items.BeginUpdate;
  try
    for I := 0 to High(Grupos) do
    begin
      LGrupo := AArvore.Items.Add(nil, Grupos[I]);
      LGrupo.Expanded := True;
      ADados.AppendRecord([I + 1, Null, Grupos[I]]);
      for J := I * 2 to I * 2 + 1 do
      begin
        AArvore.Items.AddChild(LGrupo, Produtos[J]);
        ADados.AppendRecord([J + 10, I + 1, Produtos[J]]);
      end;
    end;
    ADados.First;
  finally
    AArvore.Items.EndUpdate;
    ADados.EnableControls;
  end;
end;

end.
