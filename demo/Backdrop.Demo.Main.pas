unit Backdrop.Demo.Main;

interface

uses
  System.Classes,
  System.Skia,
  System.Types,
  Vcl.ComCtrls,
  Vcl.Controls,
  Vcl.ExtCtrls,
  Vcl.Forms,
  Vcl.Skia,
  Vcl.StdCtrls,
  DAC.Components.Controls.Backdrop,
  DAC.Components.Controls.Backdrop.Types,
  DAC.Components.Skia.Renderer;

type
  TBackdropDemoForm = class(TForm)
  private
    FBackdrop: TDACBackdrop;
    FManual: IDACBackdropSession;
    FArea: TPanel;
    FStatus: TLabel;
    FOpacity: TTrackBar;
    FRenderer: TDACSkiaRenderer;
    FSkia: TSkPaintBox;
    procedure ActionClick(Sender: TObject);
    procedure DrawSkia(Sender: TObject; const ACanvas: ISkCanvas;
      const ADest: TRectF; const AOpacity: Single);
    procedure ReportResult(const AResult: Integer);
    procedure ThemeChanged(Sender: TObject);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure OpenLevel(AHost: TCustomForm; const ALevel: Integer);
    property Backdrop: TDACBackdrop read FBackdrop;
  end;

implementation

uses
  System.SysUtils,
  System.UITypes,
  Winapi.Windows,
  Data.DB,
  Datasnap.DBClient,
  Vcl.DBGrids,
  Vcl.Dialogs,
  Vcl.Graphics,
  DAC.Components.Controls.Button,
  DAC.Components.Controls.ComboBox,
  DAC.Components.Controls.Edit,
  DAC.Components.DesignSystem.ComponentStyle,
  DAC.Components.DesignSystem.ColorTokens,
  DAC.Components.DesignSystem.Theme;

type
  TBackdropDemoDialog = class(TForm)
  private
    FDemo: TBackdropDemoForm;
    FLevel: Integer;
    FPermitClose: TCheckBox;
    FHint: TLabel;
    procedure ResultClick(Sender: TObject);
    procedure NestedClick(Sender: TObject);
    procedure ConfirmClose(Sender: TObject; var CanClose: Boolean);
    procedure FailOnShow(Sender: TObject);
    procedure DialogKey(Sender: TObject; var Key: Word; Shift: TShiftState);
  public
    constructor CreateDialog(ADemo: TBackdropDemoForm; const ALevel: Integer;
      const ATitle: string; const ARefuseClose, AFailOnShow: Boolean);
  end;

procedure SetupFont(const AFont: TFont);
begin
  AFont.Name := TDACComponentStyle.FontFamily;
  AFont.Size := TDACComponentStyle.TextSize;
end;

function AddLabel(const AOwner: TComponent; const AParent: TWinControl;
  const AText: string; const ALeft, ATop, AWidth, AHeight: Integer): TLabel;
begin
  Result := TLabel.Create(AOwner);
  Result.Parent := AParent;
  Result.AutoSize := False;
  Result.WordWrap := True;
  Result.Caption := AText;
  Result.SetBounds(ALeft, ATop, AWidth, AHeight);
end;

constructor TBackdropDemoDialog.CreateDialog(ADemo: TBackdropDemoForm;
  const ALevel: Integer; const ATitle: string; const ARefuseClose, AFailOnShow: Boolean);
var
  LFooter: TPanel;
  LButton: TDACButton;
  LEdit: TDACEdit;
  LCombo: TDACComboBox;
begin
  inherited CreateNew(nil);
  FDemo := ADemo;
  FLevel := ALevel;
  Caption := ATitle;
  Position := poDesigned;
  BorderStyle := bsDialog;
  ClientWidth := 560;
  ClientHeight := 350;
  Color := clWhite;
  SetupFont(Font);
  KeyPreview := True;
  OnKeyDown := DialogKey;
  FHint := AddLabel(Self, Self,
    'A mascara destaca esta janela. O conteudo e os controles mantem sua aparencia.',
    24, 20, 512, 44);
  LEdit := TDACEdit.Create(Self);
  LEdit.Parent := Self;
  LEdit.LabelText := 'Descricao';
  LEdit.Text := 'Modal de exemplo';
  LEdit.SetBounds(24, 72, 512, LEdit.Height);
  LCombo := TDACComboBox.Create(Self);
  LCombo.Parent := Self;
  LCombo.LabelText := 'Opcoes do dialogo';
  LCombo.Items.Add('Primeira opcao');
  LCombo.Items.Add('Segunda opcao');
  LCombo.ItemIndex := 0;
  LCombo.SetBounds(24, 140, 250, LCombo.Height);
  if ALevel < 3 then
  begin
    LButton := TDACButton.Create(Self);
    LButton.Parent := Self;
    LButton.Kind := mbkSecondary;
    LButton.Caption := 'Abrir segundo modal';
    if ALevel = 2 then LButton.Caption := 'Abrir confirmacao';
    LButton.SetBounds(24, 218, 220, 36);
    LButton.OnClick := NestedClick;
  end;
  if ARefuseClose then
  begin
    FPermitClose := TCheckBox.Create(Self);
    FPermitClose.Parent := Self;
    FPermitClose.Caption := 'Permitir o fechamento desta janela';
    FPermitClose.SetBounds(24, 260, 400, 24);
    OnCloseQuery := ConfirmClose;
  end;
  if AFailOnShow then OnShow := FailOnShow;
  LFooter := TPanel.Create(Self);
  LFooter.Parent := Self;
  LFooter.Align := alBottom;
  LFooter.Height := 60;
  LFooter.BevelOuter := bvNone;
  LFooter.ParentColor := True;
  LButton := TDACButton.Create(Self);
  LButton.Parent := LFooter;
  LButton.Caption := 'Cancelar';
  LButton.Kind := mbkSecondary;
  LButton.Tag := mrCancel;
  LButton.SetBounds(270, 12, 126, 36);
  LButton.OnClick := ResultClick;
  LButton := TDACButton.Create(Self);
  LButton.Parent := LFooter;
  LButton.Caption := 'Salvar';
  if ALevel = 3 then LButton.Caption := 'Confirmar';
  LButton.Tag := mrOk;
  LButton.SetBounds(406, 12, 130, 36);
  LButton.OnClick := ResultClick;
end;

procedure TBackdropDemoDialog.ResultClick(Sender: TObject);
begin
  ModalResult := TControl(Sender).Tag;
end;

procedure TBackdropDemoDialog.NestedClick(Sender: TObject);
begin
  FDemo.OpenLevel(Self, FLevel + 1);
end;

procedure TBackdropDemoDialog.ConfirmClose(Sender: TObject; var CanClose: Boolean);
begin
  CanClose := FPermitClose.Checked;
  if not CanClose then FHint.Caption := 'Fechamento recusado por OnCloseQuery. Marque a permissao para sair.';
end;

procedure TBackdropDemoDialog.FailOnShow(Sender: TObject);
begin
  raise EDACBackdrop.Create('Falha simulada em OnShow. A mascara deve ser removida.');
end;

procedure TBackdropDemoDialog.DialogKey(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  if Key = VK_ESCAPE then
  begin
    ModalResult := mrCancel;
    Key := 0;
  end;
end;

constructor TBackdropDemoForm.Create(AOwner: TComponent);
const
  Actions: array[0..8] of string = ('Modal simples / tres niveis', 'Mensagem personalizada',
    'CreateMessageDialog', 'Cobrir apenas o painel', 'Iniciar / encerrar uso manual',
    'Recusar fechamento', 'Simular falha em OnShow', 'Cobrir janela inteira', 'Opacidade desta abertura');
var
  LActions: TPanel;
  LButton: TDACButton;
  LEdit: TEdit;
  LCombo: TComboBox;
  LDate: TDateTimePicker;
  LGrid: TDBGrid;
  LData: TClientDataSet;
  LSource: TDataSource;
  I: Integer;
begin
  inherited CreateNew(AOwner);
  Caption := 'DAC Backdrop - demonstracao';
  Position := poScreenCenter;
  ClientWidth := 960;
  ClientHeight := 680;
  Constraints.MinWidth := Width;
  Constraints.MinHeight := Height;
  Color := clWhite;
  SetupFont(Font);
  FRenderer := TDACSkiaRenderer.Create;
  FBackdrop := TDACBackdrop.Create(Self);
  FBackdrop.Name := 'demoBackdrop';
  FBackdrop.Placement := dbpCenterTarget;
  LActions := TPanel.Create(Self);
  LActions.Parent := Self;
  LActions.Align := alTop;
  LActions.Height := 254;
  LActions.BevelOuter := bvNone;
  LActions.ParentColor := True;
  AddLabel(Self, LActions, 'Backdrop: VCL + Skia', 24, 16, 600, 28).Font.Style := [fsBold];
  AddLabel(Self, LActions, 'Abra os exemplos e confira cada mascara ao voltar de um nivel.', 24, 48, 850, 24);
  for I := Low(Actions) to High(Actions) do
  begin
    LButton := TDACButton.Create(Self);
    LButton.Parent := LActions;
    LButton.Kind := mbkSecondary;
    LButton.Caption := Actions[I];
    LButton.Tag := I;
    LButton.SetBounds(24 + (I mod 3) * 302, 80 + (I div 3) * 44, 290, 36);
    LButton.OnClick := ActionClick;
  end;
  FOpacity := TTrackBar.Create(Self);
  FOpacity.Parent := LActions;
  FOpacity.SetBounds(430, 214, 390, 32);
  FOpacity.Min := 0;
  FOpacity.Max := 255;
  FOpacity.Position := 82;
  AddLabel(Self, LActions, 'Opacidade por abertura (0..255):', 24, 222, 390, 24);
  FStatus := TLabel.Create(Self);
  FStatus.Parent := Self;
  FStatus.Align := alBottom;
  FStatus.AutoSize := False;
  FStatus.Height := 40;
  FStatus.Caption := 'Pronto. O exemplo manual escurece apenas o painel abaixo.';
  FStatus.Layout := tlCenter;
  FArea := TPanel.Create(Self);
  FArea.Parent := Self;
  FArea.Align := alClient;
  FArea.BevelOuter := bvNone;
  FArea.ParentColor := True;
  AddLabel(Self, FArea, 'Contexto preservado: campos nativos, grid e desenho Skia', 24, 12, 850, 24);
  LEdit := TEdit.Create(Self); LEdit.Parent := FArea;
  LEdit.Text := 'Campo VCL nativo'; LEdit.SetBounds(24, 46, 290, 28);
  LCombo := TComboBox.Create(Self); LCombo.Parent := FArea;
  LCombo.Items.Add('Selecao VCL'); LCombo.Items.Add('Outra opcao');
  LCombo.ItemIndex := 0; LCombo.SetBounds(330, 46, 250, 28);
  LDate := TDateTimePicker.Create(Self); LDate.Parent := FArea;
  LDate.SetBounds(600, 46, 220, 28);
  FSkia := TSkPaintBox.Create(Self); FSkia.Parent := FArea;
  FSkia.SetBounds(24, 90, 880, 48); FSkia.OnDraw := DrawSkia;
  LData := TClientDataSet.Create(Self);
  LData.FieldDefs.Add('DESCRICAO', ftString, 60);
  LData.FieldDefs.Add('VALOR', ftCurrency);
  LData.CreateDataSet;
  LData.AppendRecord(['Exemplo de registro', 1250]);
  LData.AppendRecord(['Outro registro', 370]);
  LData.First;
  LSource := TDataSource.Create(Self); LSource.DataSet := LData;
  LGrid := TDBGrid.Create(Self); LGrid.Parent := FArea;
  LGrid.SetBounds(24, 154, 880, 180); LGrid.DataSource := LSource;
  LGrid.Columns[0].Width := 620; LGrid.Columns[1].Width := 180;
  TDACThemeManager.RegisterListener(Self, ThemeChanged);
  ThemeChanged(Self);
end;

destructor TBackdropDemoForm.Destroy;
begin
  TDACThemeManager.UnregisterListener(Self);
  FManual := nil;
  FSkia.Free;
  FRenderer.Free;
  inherited;
end;

procedure TBackdropDemoForm.ThemeChanged(Sender: TObject);
begin
  Color := TDACComponentColors.ToVclColor(TDACComponentStyle.Resolve(dtmInherit).
    Tokens.Controls.InputBackground);
  Font.Color := TDACComponentColors.ToVclColor(TDACComponentStyle.Resolve(dtmInherit).
    Tokens.Controls.InputText);
  TDACNativeThemeScopeApplicator.Apply(Self,
    TDACComponentStyle.Resolve(dtmInherit).Tokens.Controls);
  if FSkia <> nil then FSkia.Redraw;
end;

procedure TBackdropDemoForm.DrawSkia(Sender: TObject; const ACanvas: ISkCanvas;
  const ADest: TRectF; const AOpacity: Single);
begin
  ACanvas.Clear(TDACComponentColors.SuiteSectionBackground);
  FRenderer.FillRoundRect(ACanvas, ADest, TDACComponentColors.Primary, 8);
end;

procedure TBackdropDemoForm.ReportResult(const AResult: Integer);
begin
  FStatus.Caption := Format('Resultado modal: %d. Sessoes ativas: %d.',
    [AResult, FBackdrop.ActiveSessionCount]);
end;

procedure TBackdropDemoForm.OpenLevel(AHost: TCustomForm; const ALevel: Integer);
var
  LDialog: TBackdropDemoDialog;
  LRequest: TDACBackdropRequest;
begin
  LRequest := FBackdrop.CreateRequest(AHost, AHost);
  case ALevel of
    2: LRequest.Opacity := 60;
    3: LRequest.Opacity := 51;
  end;
  LDialog := TBackdropDemoDialog.CreateDialog(Self, ALevel,
    Format('Modal - nivel %d', [ALevel]), False, False);
  try ReportResult(FBackdrop.ShowModalWithBackdrop(LDialog, LRequest));
  finally LDialog.Free; end;
end;

procedure TBackdropDemoForm.ActionClick(Sender: TObject);
var
  LDialog: TBackdropDemoDialog;
  LRequest: TDACBackdropRequest;
  LAction: Integer;
begin
  LAction := TControl(Sender).Tag;
  if LAction = 4 then
  begin
    if FManual <> nil then FManual := nil
    else FManual := FBackdrop.BeginBackdrop(nil, FBackdrop.CreateRequest(Self, FArea));
    FStatus.Caption := 'Uso manual: clique novamente no botao para encerrar.';
    if FManual = nil then FStatus.Caption := 'Sessao manual encerrada.';
    Exit;
  end;
  FManual := nil;
  if LAction = 0 then begin OpenLevel(Self, 1); Exit; end;
  LRequest := FBackdrop.CreateRequest(Self, Self);
  if LAction = 2 then
  begin
    ReportResult(FBackdrop.MessageDialog('Deseja confirmar esta operacao?',
      mtConfirmation, [mbYes, mbNo], LRequest));
    Exit;
  end;
  if LAction = 3 then LRequest.TargetControl := FArea;
  if LAction = 7 then LRequest.Coverage := dbcWindow;
  if LAction = 8 then LRequest.Opacity := FOpacity.Position;
  LDialog := TBackdropDemoDialog.CreateDialog(Self, 3, 'Exemplo de backdrop',
    LAction = 5, LAction = 6);
  try
    try ReportResult(FBackdrop.ShowModalWithBackdrop(LDialog, LRequest));
    except
      on E: Exception do FStatus.Caption := E.Message +
        Format(' Sessoes restantes: %d.', [FBackdrop.ActiveSessionCount]);
    end;
  finally LDialog.Free; end;
end;

end.
