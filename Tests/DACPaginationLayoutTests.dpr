program DACPaginationLayoutTests;

{$APPTYPE CONSOLE}

uses
  System.Classes,
  System.SysUtils,
  System.Types,
  Winapi.Windows,
  Vcl.Controls,
  Vcl.Forms,
  Vcl.Graphics,
  Vcl.Imaging.pngimage,
  Vcl.StdCtrls,
  DAC.Components.Controls.Button,
  DAC.Components.Controls.ComboBox,
  DAC.Components.Controls.Pagination,
  DAC.Components.DesignSystem.Theme;

type
  TPaginationAccess = class(TDACPagination)
  public
    procedure EnterDesigner;
    procedure RecreateNativeWindow;
  end;

  TFormAccess = class(TForm)
  public
    procedure ApplyDPI(const APPI: Integer);
    function AppliedDPI: Integer;
  end;

  TChangeProbe = class
  public
    Count: Integer;
    procedure Changed(Sender: TObject);
  end;

var
  Assertions: Integer;
  Evidence: string;

procedure TPaginationAccess.EnterDesigner;
begin
  SetDesigning(True);
end;

procedure TPaginationAccess.RecreateNativeWindow;
begin
  RecreateWnd;
end;

procedure TFormAccess.ApplyDPI(const APPI: Integer);
begin
  ScaleForPPI(APPI);
end;

function TFormAccess.AppliedDPI: Integer;
begin
  Result := GetParentCurrentDpi;
end;

procedure TChangeProbe.Changed(Sender: TObject);
begin
  Inc(Count);
end;

procedure Require(const ACondition: Boolean; const AMessage: string);
begin
  Inc(Assertions);
  if not ACondition then
    raise Exception.Create(AMessage);
end;

function FindCombo(const APagination: TDACPagination): TDACComboBox;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to APagination.ComponentCount - 1 do
    if APagination.Components[I] is TDACComboBox then
      Exit(TDACComboBox(APagination.Components[I]));
  Require(False, 'Seletor de itens por pagina ausente.');
end;

function FindButton(const APagination: TDACPagination;
  const ATag: Integer): TDACButton;
var
  I: Integer;
begin
  Result := nil;
  for I := 0 to APagination.ComponentCount - 1 do
    if (APagination.Components[I] is TDACButton) and
      (TDACButton(APagination.Components[I]).Tag = ATag) then
      Exit(TDACButton(APagination.Components[I]));
  Require(False, 'Botao de navegacao ausente.');
end;

procedure CheckLayout(const APagination: TDACPagination; const AContext: string);
var
  I, J, LButtonCount: Integer;
  LChild, LOther: TControl;
  LIntersection: TRect;
  LSelected: Boolean;
begin
  LButtonCount := 0;
  LSelected := False;
  for I := 0 to APagination.ControlCount - 1 do
  begin
    LChild := APagination.Controls[I];
    if not LChild.Visible or not ((LChild is TDACButton) or
      (LChild is TDACComboBox)) then
      Continue;
    Require((LChild.Left > 0) and (LChild.Top > 0) and
      (LChild.Left + LChild.Width < APagination.ClientWidth) and
      (LChild.Top + LChild.Height < APagination.ClientHeight),
      AContext + ': controle cortado nas extremidades: ' + LChild.ClassName);
    if LChild is TDACButton then
    begin
      Inc(LButtonCount);
      LSelected := LSelected or
        (TDACButton(LChild).Caption = IntToStr(APagination.PageIndex));
    end;
    for J := I + 1 to APagination.ControlCount - 1 do
    begin
      LOther := APagination.Controls[J];
      if LOther.Visible and ((LOther is TDACButton) or
        (LOther is TDACComboBox)) then
        Require(not IntersectRect(LIntersection, LChild.BoundsRect,
          LOther.BoundsRect), AContext + ': controles sobrepostos.');
    end;
  end;
  Require(LButtonCount >= 5, AContext + ': navegacao incompleta.');
  Require(LSelected, AContext + ': pagina atual desapareceu.');
  Require(FindCombo(APagination).Visible = APagination.ShowPageSize,
    AContext + ': visibilidade do seletor incorreta.');
end;

procedure CheckComboText(const ACombo: TDACComboBox);
var
  I, J: Integer;
  LLabel: TLabel;
  LBitmap: TBitmap;
  LFound: Boolean;
begin
  Require(ACombo.Items.Count >= 4, 'Opcoes iniciais nao foram carregadas.');
  LBitmap := TBitmap.Create;
  try
    for I := 0 to ACombo.Items.Count - 1 do
    begin
      ACombo.ItemIndex := I;
      Application.ProcessMessages;
      LFound := False;
      for J := 0 to ACombo.ComponentCount - 1 do
        if ACombo.Components[J] is TLabel then
        begin
          LLabel := TLabel(ACombo.Components[J]);
          if LLabel.Visible and (LLabel.Caption = ACombo.Text) then
          begin
            LBitmap.Canvas.Font.Assign(LLabel.Font);
            Require(LBitmap.Canvas.TextWidth(LLabel.Caption) <= LLabel.Width,
              'Texto cortado horizontalmente: ' + LLabel.Caption);
            Require(LBitmap.Canvas.TextHeight(LLabel.Caption) <= LLabel.Height,
              'Texto cortado verticalmente: ' + LLabel.Caption);
            Require((LLabel.Top >= 0) and
              (LLabel.Top + LLabel.Height <= ACombo.Height),
              'Texto fora da altura do seletor.');
            LFound := True;
          end;
        end;
      Require(LFound, 'Valor selecionado sem texto visivel.');
    end;
  finally
    LBitmap.Free;
  end;
end;

procedure Capture(const APagination: TDACPagination; const AName: string);
var
  LBitmap: TBitmap;
  LPng: TPngImage;
begin
  LBitmap := TBitmap.Create;
  LPng := TPngImage.Create;
  try
    LBitmap.SetSize(APagination.Width, APagination.Height);
    APagination.PaintTo(LBitmap.Canvas.Handle, 0, 0);
    LPng.Assign(LBitmap);
    LPng.SaveToFile(IncludeTrailingPathDelimiter(Evidence) + AName + '.png');
  finally
    LPng.Free;
    LBitmap.Free;
  end;
end;

procedure TestParentless;
var
  LControl: TPaginationAccess;
begin
  LControl := TPaginationAccess.Create(nil);
  try
    Require(not LControl.HandleAllocated, 'Create criou HWND sem Parent.');
    LControl.PageCount := 30;
    LControl.PageSize := 1000;
    LControl.PageSizeItems.Add('1000 / pagina de resultados');
    LControl.SetBounds(0, 0, 220, 20);
    Require(not LControl.HandleAllocated, 'Setters criaram HWND sem Parent.');
    LControl.EnterDesigner;
    LControl.ShowPageSize := False;
    LControl.SetBounds(0, 0, 100, 20);
    Require(not LControl.HandleAllocated, 'Designer criou HWND sem Parent.');
  finally
    LControl.Free;
  end;
end;

procedure Run;
const
  DPIs: array[0..3] of Integer = (96, 120, 144, 192);
  Widths: array[0..4] of Integer = (540, 520, 400, 260, 100);
var
  LDPI, LWidth, LPages, I: Integer;
  LForm: TFormAccess;
  LPagination: TPaginationAccess;
  LCombo: TDACComboBox;
  LProbe: TChangeProbe;
begin
  Application.Initialize;
  Application.MainFormOnTaskbar := False;
  Evidence := ParamStr(1);
  if Evidence = '' then
    Evidence := ExtractFilePath(ParamStr(0)) + 'Evidence';
  ForceDirectories(Evidence);
  TestParentless;
  LProbe := TChangeProbe.Create;
  try
    for LDPI in DPIs do
    begin
      LForm := TFormAccess.CreateNew(nil);
      try
        LForm.SetBounds(-10000, -10000, 1400, 600);
        LPagination := TPaginationAccess.Create(LForm);
        LPagination.Parent := LForm;
        LPagination.OnChange := LProbe.Changed;
        LForm.ApplyDPI(LDPI);
        LForm.Show;
        Application.ProcessMessages;
        Require(LForm.AppliedDPI = LDPI, 'DPI da fixture nao foi aplicado.');
        LCombo := FindCombo(LPagination);
        CheckLayout(LPagination, 'Primeira exibicao');
        Require(LCombo.Text = '10 / pagina', 'Texto inicial do seletor ausente.');
        for LPages := 1 to 2 do
        begin
          if LPages = 1 then
            LPagination.PageCount := 2
          else
            LPagination.PageCount := 120;
          for LWidth in Widths do
          begin
            LPagination.SetBounds(20, 20, MulDiv(LWidth, LDPI, 96),
              MulDiv(42, LDPI, 96));
            LPagination.PageIndex := LPagination.PageCount;
            CheckLayout(LPagination, Format('%d PPI / %d px / %d paginas',
              [LDPI, LWidth, LPagination.PageCount]));
            FindButton(LPagination, 0).Click;
            Require(LPagination.PageIndex = 1, 'Primeira pagina nao funcionou.');
            FindButton(LPagination, 1).Click;
            Require(LPagination.PageIndex = 1, 'Anterior ultrapassou primeira pagina.');
            for I := 8 downto 0 do
              if FindButton(LPagination, I).Visible then
              begin
                FindButton(LPagination, I).Click;
                Break;
              end;
            Require(LPagination.PageIndex = LPagination.PageCount,
              'Ultima pagina nao funcionou depois do resize.');
          end;
        end;
        LPagination.SetBounds(20, 20, MulDiv(540, LDPI, 96), MulDiv(42, LDPI, 96));
        LPagination.PageCount := 2;
        LPagination.PageIndex := 1;
        LPagination.PageSize := 10;
        CheckComboText(LCombo);
        LCombo.ItemIndex := 0;
        LCombo.OpenDropDown;
        Require(LCombo.PopupVisible, 'Seletor nao abriu.');
        LProbe.Count := 0;
        LCombo.SimulateDropDownClick(1);
        Require((LPagination.PageSize = 25) and (LProbe.Count = 1),
          'Selecao nao atualizou PageSize/OnChange uma unica vez.');
        Require(not LCombo.PopupVisible, 'Seletor nao fechou.');
        LPagination.PageSize := 10;
        Capture(LPagination, Format('pagination-%d', [LDPI]));
        LPagination.PageSizeItems.Add('1000 / pagina de resultados');
        LPagination.PageSize := 1000;
        LPagination.SetBounds(20, 20, MulDiv(400, LDPI, 96), MulDiv(42, LDPI, 96));
        CheckLayout(LPagination, 'Opcao longa');
        CheckComboText(LCombo);
        LPagination.ThemeMode := dtmDark;
        CheckLayout(LPagination, 'Tema escuro');
        Capture(LPagination, Format('pagination-dark-wrapped-%d', [LDPI]));
        LPagination.ShowPageSize := False;
        LPagination.SetBounds(20, 20, MulDiv(260, LDPI, 96), MulDiv(42, LDPI, 96));
        CheckLayout(LPagination, 'Sem seletor');
        LPagination.ShowPageSize := True;
        LPagination.RecreateNativeWindow;
        Application.ProcessMessages;
        CheckLayout(LPagination, 'RecreateWnd');
        LForm.ApplyDPI(96);
        Application.ProcessMessages;
        CheckLayout(LPagination, 'Retorno a 96 PPI');
        Require(FindButton(LPagination, 0).Width = 32,
          'Botao nao retornou ao tamanho de 96 PPI.');
        LForm.ApplyDPI(LDPI);
        Application.ProcessMessages;
        CheckLayout(LPagination, 'Mudanca de DPI em runtime');
        Require(FindButton(LPagination, 0).Width = MulDiv(32, LDPI, 96),
          'Botao perdeu a escala na mudanca de DPI.');
        Writeln('PASS layout/text/navigation ', LDPI, ' PPI');
      finally
        LForm.Free;
      end;
    end;
  finally
    LProbe.Free;
  end;
  Writeln('RESULT assertions=', Assertions, ' failures=0');
end;

begin
  try
    Run;
  except
    on E: Exception do
    begin
      Writeln('FAIL ', E.ClassName, ': ', E.Message);
      ExitCode := 1;
    end;
  end;
end.
