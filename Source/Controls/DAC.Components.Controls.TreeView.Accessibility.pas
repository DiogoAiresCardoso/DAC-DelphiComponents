unit DAC.Components.Controls.TreeView.Accessibility;

interface

uses
  DAC.Components.Accessibility.Model, DAC.Components.Controls.TreeView.Model,
  DAC.Components.Controls.TreeView.Painter;

procedure DescribeTree(M: TDACAccessibilityModel; Model: TDACTreeModelBase;
  Painter: TDACTreePainter; const L: TDACTreeLayout; Dpi, Generation: Integer;
  const Selected: string; ReadOnly: Boolean; const Command: TDACAction);

implementation

uses System.SysUtils, System.Types;

procedure DescribeTree(M: TDACAccessibilityModel; Model: TDACTreeModelBase;
  Painter: TDACTreePainter; const L: TDACTreeLayout; Dpi, Generation: Integer;
  const Selected: string; ReadOnly: Boolean; const Command: TDACAction);
var
  I,J,H,Parent: Integer;
  A,B: TDACAccessibleItem;
  Indices: TArray<Integer>;
  N: TDACTreeModelNode;
  R,Expander,Check: TRect;
  LabelText,Prefix: string;

  function ForNode(const Token: string): TDACAction;
  begin
    Result := procedure(Op: TDACOperation; const Key: string; X,Y: Double; const Text: string)
      begin
        Command(Op,Token,X,Y,Text);
      end;
  end;

begin
  M.Root.Patterns := [apSelection];
  M.Root.Act := Command;
  if (L.MaxTopRow > 0) or (L.MaxHorizontalOffset > 0) then
    Include(M.Root.Patterns,apScroll);
  if L.MaxTopRow > 0 then
  begin
    M.Root.ScrollY := L.TopRow * 100.0 / L.MaxTopRow;
    M.Root.ViewY := L.PageRows * 100.0 / Model.Visible.Count;
  end;
  if L.MaxHorizontalOffset > 0 then
  begin
    M.Root.ScrollX := L.HorizontalOffset * 100.0 / L.MaxHorizontalOffset;
    M.Root.ViewX := L.ContentRect.Width * 100.0 / L.TotalWidth;
  end;
  H := Painter.RowHeight(Dpi);
  SetLength(Indices,Model.NodeCount);
  Prefix := IntToStr(Generation) + '.';
  for I := 0 to Model.Visible.Count - 1 do
  begin
    N := Model.Node(Model.Visible[I]);
    Parent := 0;
    if N.ParentIndex >= 0 then Parent := Indices[N.ParentIndex];
    R := L.ContentRect;
    R.Top := R.Top + (I - L.TopRow)*H;
    R.Bottom := R.Top + H;
    R.Intersect(L.ContentRect);
    LabelText := '';
    for J := 0 to High(N.Cells) do
      if N.Cells[J] <> '' then
      begin
        if LabelText <> '' then LabelText := LabelText + ', ';
        LabelText := LabelText + N.Cells[J];
      end;
    A := M.Add(Prefix + 'node.' + N.Token,LabelText,acTreeItem,R,Parent);
    Indices[N.Index] := A.Index;
    A.ID := M.Root.ID + '.node.' + N.Token;
    A.Patterns := [apSelect,apScrollItem,apExpand];
    A.Selected := N.Token = Selected;
    A.Focused := A.Selected and M.Root.Focused;
    A.Focusable := True;
    if N.Children.Count = 0 then A.State := 3
    else A.State := Ord(N.EffectiveExpanded);
    A.Act := ForNode(N.Token);
    if Painter.ShowCheckBoxes and N.Checkable then
    begin
      Painter.GlyphRects(L,N,I,Dpi,Expander,Check);
      Check.Intersect(R);
      B := M.Add(Prefix + 'check.' + N.Token,LabelText,acCheckBox,Check,A.Index);
      B.ID := A.ID + '.check';
      B.State := Ord(N.Checked);
      B.Patterns := [apToggle];
      B.ReadOnly := ReadOnly;
      B.Enabled := A.Enabled and not ReadOnly;
      B.Act := A.Act;
    end;
  end;
end;

end.
