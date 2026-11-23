program DACComponentsDesignLifecycleCurrent;

{$APPTYPE CONSOLE}
{$MINSTACKSIZE $00200000}

uses
  Data.FmtBcd,
  System.Classes,
  System.SysUtils,
  System.UITypes,
  Winapi.Windows,
  Vcl.Controls,
  Vcl.Forms,
  Vcl.Graphics,
  DAC.Components.Controls.ButtonEdit,
  DAC.Components.Controls.CheckBox,
  DAC.Components.Controls.ComboBox,
  DAC.Components.Controls.Container,
  DAC.Components.Controls.DateTimePicker,
  DAC.Components.Controls.Edit,
  DAC.Components.Controls.NumericEdit,
  DAC.Components.Controls.Memo,
  DAC.Components.Controls.RadioButton,
  DAC.Components.Controls.Slider,
  DAC.Components.Controls.ToggleSwitch,
  DAC.Components.DesignSystem.Theme;

type
  TComponentAccess = class(TComponent)
  public
    procedure EnterDesignMode;
  end;

  TWinControlAccess = class(TWinControl)
  public
    procedure RecreateNativeHandle;
  end;

procedure TComponentAccess.EnterDesignMode;
begin
  SetDesigning(True, True);
end;

procedure TWinControlAccess.RecreateNativeHandle;
begin
  RecreateWnd;
end;

procedure Require(const ACondition: Boolean; const AMessage: string);
begin
  if not ACondition then
    raise Exception.Create(AMessage);
end;

procedure RunCycle(const ACycle: Integer);
const
  Classes: array[0..9] of TWinControlClass = (
    TDACEdit, TDACNumericEdit, TDACMemo, TDACComboBox, TDACButtonEdit,
    TDACDateTimePicker, TDACCheckBox, TDACRadioButton,
    TDACToggleSwitch, TDACSlider);
var
  LControl: TWinControl;
  LContainer: TDACContainer;
  LForm: TForm;
  I: Integer;
begin
  for I := Low(Classes) to High(Classes) do
  begin
    LControl := Classes[I].Create(nil);
    try
      Require(not LControl.HandleAllocated,
        Classes[I].ClassName + ' criou HWND com Parent=nil.');
    finally
      LControl.Free;
    end;
  end;

  LForm := TForm.Create(nil);
  try
    LForm.SetBounds(80 + ACycle, 80 + ACycle, 800, 560);
    LContainer := TDACContainer.Create(LForm);
    LContainer.Parent := LForm;
    LContainer.Align := alClient;
    for I := Low(Classes) to High(Classes) do
    begin
      LControl := Classes[I].Create(LForm);
      LControl.Parent := LContainer;
      LControl.SetBounds(20 + (I mod 3) * 240,
        20 + (I div 3) * 100, LControl.Width, LControl.Height);
    end;
    LForm.Show;
    Application.ProcessMessages;
    Require(LForm.HandleAllocated and LContainer.HandleAllocated,
      'Lifecycle nao materializou os handles do host.');
    for I := 0 to LContainer.ControlCount - 1 do
      if LContainer.Controls[I] is TWinControl then
      begin
        LControl := TWinControl(LContainer.Controls[I]);
        LControl.HandleNeeded;
        TWinControlAccess(LControl).RecreateNativeHandle;
        Require(LControl.HandleAllocated,
          LControl.ClassName + ' perdeu HWND na recriacao.');
      end;
    LContainer.ThemeMode := dtmDark;
    LContainer.ThemeMode := dtmLight;
    LContainer.ThemeMode := dtmLight;
    Application.ProcessMessages;
  finally
    LForm.Free;
  end;
end;

procedure RunButtonEditDesignerInsertion;
var
  LButtonEdit: TDACButtonEdit;
  LForm: TForm;
begin
  { Reproduces the order used by the form designer: the component is marked as
    designing and receives property/bounds updates before Parent is assigned. }
  LButtonEdit := TDACButtonEdit.Create(nil);
  try
    TComponentAccess(LButtonEdit).EnterDesignMode;
    LButtonEdit.SetBounds(24, 24, 260, 48);
    LButtonEdit.LabelText := 'Pesquisa';
    LButtonEdit.ButtonCaption := 'Abrir';
    LButtonEdit.HelperText := 'Selecione um registro';
    Require(not LButtonEdit.HandleAllocated,
      'TDACButtonEdit criou HWND no designer antes de receber Parent.');
    Require((LButtonEdit.EditControl = nil) or
      not LButtonEdit.EditControl.HandleAllocated,
      'Editor interno criou HWND no designer antes do host receber Parent.');
    Require(not LButtonEdit.ButtonControl.HandleAllocated,
      'Botao interno criou HWND no designer antes do host receber Parent.');
  finally
    LButtonEdit.Free;
  end;

  LForm := TForm.Create(nil);
  try
    TComponentAccess(LForm).EnterDesignMode;
    LButtonEdit := TDACButtonEdit.Create(LForm);
    TComponentAccess(LButtonEdit).EnterDesignMode;
    LButtonEdit.SetBounds(32, 32, 260, 48);
    LButtonEdit.Parent := LForm;
    LButtonEdit.SetBounds(40, 40, 280, 64);
    LButtonEdit.ThemeMode := dtmDark;
    LButtonEdit.ThemeMode := dtmLight;
    Require(LButtonEdit.Parent = LForm,
      'TDACButtonEdit perdeu o Parent durante a insercao no designer.');
    Require(LButtonEdit.ButtonControl.Parent = LButtonEdit,
      'Botao interno perdeu o host durante a insercao no designer.');
    Require((LButtonEdit.EditControl = nil) or
      (LButtonEdit.EditControl.Parent = nil),
      'Editor nativo permaneceu anexado durante a previa de design.');
  finally
    LForm.Free;
  end;
end;

procedure RunNumericSuffixDesignerInsertion;
var
  LNumeric: TDACNumericEdit;
  LRightPosition: Integer;
begin
  LNumeric := TDACNumericEdit.Create(nil);
  try
    TComponentAccess(LNumeric).EnterDesignMode;
    LNumeric.SetBounds(24, 24, 220, 48);
    LNumeric.Value := 5;
    LNumeric.SuffixText := #163;
    LRightPosition := LNumeric.SuffixControl.Left;
    LNumeric.SuffixPosition := nspLeft;
    Require(LNumeric.SuffixControl.Visible and
      (LNumeric.SuffixControl.BoundsRect.Right < LRightPosition),
      'A previa do sufixo nao acompanhou a posicao a esquerda.');
    Require(not LNumeric.HandleAllocated and not LNumeric.EditControl.HandleAllocated,
      'Alterar o lado do sufixo criou HWND no designer antes de receber Parent.');
  finally
    LNumeric.Free;
  end;
end;

procedure RunNumericBcdStreaming;
var
  LForm: TForm;
  LLoadedForm: TForm;
  LLoaded: TDACNumericEdit;
  LNumeric: TDACNumericEdit;
  LStream: TMemoryStream;
begin
  System.Classes.RegisterClass(TDACNumericEdit);
  LForm := TForm.CreateNew(nil);
  LLoadedForm := TForm.CreateNew(nil);
  LStream := TMemoryStream.Create;
  try
    LNumeric := TDACNumericEdit.Create(LForm);
    LNumeric.Name := 'ExactNumber';
    LNumeric.Parent := LForm;
    LNumeric.ValueMode := nvmExactBcd;
    LNumeric.DecimalPlaces := 5;
    LNumeric.SetValueBcd(StrToBcd('1234567890123.12345', TFormatSettings.Invariant));
    LStream.WriteComponent(LForm);
    LStream.Position := 0;
    LStream.ReadComponent(LLoadedForm);
    LLoaded := LLoadedForm.FindComponent('ExactNumber') as TDACNumericEdit;
    Require(Assigned(LLoaded) and (LLoaded.ValueMode = nvmExactBcd) and
      (LLoaded.DecimalPlaces = 5) and (LLoaded.Text = '') and not LLoaded.HandleAllocated,
      'DFM exato deve salvar a configuracao e carregar sem valor inicial.');
    TComponentAccess(LNumeric).EnterDesignMode;
    Require((LNumeric.Value = 0) and not LNumeric.HandleAllocated,
      'O Object Inspector deve poder consultar Value sem criar janela.');
  finally
    LStream.Free;
    LLoadedForm.Free;
    LForm.Free;
  end;
end;

procedure RunComboValuesStreaming;
var
  LCombo, LLoaded: TDACComboBox;
  LForm, LLoadedForm: TForm;
  LStream: TMemoryStream;
begin
  System.Classes.RegisterClass(TDACComboBox);
  LForm := TForm.CreateNew(nil);
  LLoadedForm := TForm.CreateNew(nil);
  LStream := TMemoryStream.Create;
  try
    LCombo := TDACComboBox.Create(LForm);
    LCombo.Name := 'PaymentMethod';
    LCombo.Parent := LForm;
    LCombo.Items.Add('Pix');
    LCombo.Items.Add('Pix');
    LCombo.Values.Add('3');
    LCombo.Values.Add('5');
    LCombo.Value := '5';
    LStream.WriteComponent(LForm);
    LStream.Position := 0;
    LStream.ReadComponent(LLoadedForm);
    LLoaded := LLoadedForm.FindComponent('PaymentMethod') as TDACComboBox;
    Require(Assigned(LLoaded) and (LLoaded.Values.Count = 2) and
      (LLoaded.ItemIndex = 1) and (LLoaded.Text = 'Pix') and (LLoaded.Value = '5') and
      not LLoaded.HandleAllocated,
      'DFM deve preservar Values e a selecao mesmo com texto duplicado.');
  finally
    LStream.Free;
    LLoadedForm.Free;
    LForm.Free;
  end;
end;

procedure RunContainerHeaderStreaming;
var
  LContainer, LLoaded: TDACContainer;
  LForm, LLoadedForm: TForm;
  LStream: TMemoryStream;
  LDefaultContentTop, LDefaultFontSize: Integer;
begin
  System.Classes.RegisterClass(TDACContainer);
  LForm := TForm.CreateNew(nil);
  LLoadedForm := TForm.CreateNew(nil);
  LStream := TMemoryStream.Create;
  try
    LContainer := TDACContainer.Create(LForm);
    Require(not LContainer.ShowHeaderBackground,
      'TDACContainer deve iniciar com o fundo do cabecalho desativado.');
    LContainer.Name := 'LegacyContainer';
    LContainer.Parent := LForm;

    LContainer := TDACContainer.Create(LForm);
    LContainer.Name := 'FilledHeaderContainer';
    LContainer.Title := 'Contas da transferencia';
    LContainer.ShowHeaderBackground := True;
    LDefaultContentTop := LContainer.ContentRect.Top;
    LDefaultFontSize := LContainer.HeaderFont.Size;
    LContainer.HeaderFont.Color := clMaroon;
    LContainer.HeaderFont.Size := 32;
    LContainer.HeaderFont.Style := [fsBold, fsItalic];
    Require(LContainer.ContentRect.Top > LDefaultContentTop,
      'Fonte maior deve aumentar a area reservada ao cabecalho.');
    Require(not LContainer.HandleAllocated,
      'Configurar o fundo do cabecalho sem Parent criou HWND.');
    LContainer.Parent := LForm;

    LStream.WriteComponent(LForm);
    LStream.Position := 0;
    LStream.ReadComponent(LLoadedForm);
    LLoaded := LLoadedForm.FindComponent('LegacyContainer') as TDACContainer;
    Require(not LLoaded.ShowHeaderBackground,
      'DFM sem a propriedade deve manter o cabecalho anterior.');
    LLoaded := LLoadedForm.FindComponent('FilledHeaderContainer') as TDACContainer;
    Require(LLoaded.ShowHeaderBackground and not LLoaded.HandleAllocated,
      'Carregar o fundo do cabecalho deve preservar a propriedade sem criar HWND.');
    Require((LLoaded.HeaderFont.Color = clMaroon) and
      (LLoaded.HeaderFont.Size = 32) and (LLoaded.HeaderFont.Style = [fsBold, fsItalic]) and
      (LLoaded.ContentRect.Top = LContainer.ContentRect.Top),
      'DFM deve preservar a fonte e a altura calculada do cabecalho.');
    LLoaded.HeaderFont.Size := LDefaultFontSize;
    Require(LLoaded.ContentRect.Top = LDefaultContentTop,
      'Reduzir a fonte deve devolver o espaco excedente ao conteudo.');
  finally
    LStream.Free;
    LLoadedForm.Free;
    LForm.Free;
  end;
end;

procedure RunDateTimeDesignerInsertion;
var
  LDate: TDACDateTimePicker;
  LForm: TForm;
begin
  LDate := TDACDateTimePicker.Create(nil);
  try
    TComponentAccess(LDate).EnterDesignMode;
    LDate.SetBounds(24, 24, 260, 64);
    LDate.LabelText := 'Data';
    LDate.FormatString := 'dd/MM/yyyy';
    LDate.DateTime := EncodeDate(2026, 8, 28);
    Require(not LDate.HandleAllocated,
      'TDACDateTimePicker criou HWND antes de receber Parent no designer.');
    Require(not LDate.PickerControl.HandleAllocated,
      'TMaskEdit de data criou HWND prematuro no designer.');
    Require(not LDate.ActionButton.HandleAllocated,
      'Caixa de calendario criou HWND prematuro no designer.');
    Require(LDate.Text = '28/08/2026',
      'Valor de data nao foi propagado ao editor herdado no designer.');
  finally
    LDate.Free;
  end;

  LForm := TForm.Create(nil);
  try
    TComponentAccess(LForm).EnterDesignMode;
    LDate := TDACDateTimePicker.Create(LForm);
    TComponentAccess(LDate).EnterDesignMode;
    LDate.Parent := LForm;
    LDate.SetBounds(40, 40, 280, 64);
    LDate.ThemeMode := dtmDark;
    LDate.ThemeMode := dtmLight;
    Require(LDate.ActionButton.Parent = LDate,
      'Caixa de calendario perdeu o host no designer.');
    Require(LDate.PickerControl.Parent = nil,
      'TMaskEdit permaneceu anexado durante a previa de design.');
  finally
    LForm.Free;
  end;
end;

procedure RunLifecycle;
var
  LGdiBefore: DWORD;
  LUserBefore: DWORD;
  I: Integer;
begin
  { Inicializa caches globais da VCL/Skia antes da medicao. Esses caches
    pertencem ao processo, nao aos ciclos de vida dos componentes. }
  RunCycle(0);
  Application.ProcessMessages;
  LGdiBefore := GetGuiResources(GetCurrentProcess, GR_GDIOBJECTS);
  LUserBefore := GetGuiResources(GetCurrentProcess, GR_USEROBJECTS);
  for I := 1 to 3 do
    RunCycle(I);
  Application.ProcessMessages;
  Require(GetGuiResources(GetCurrentProcess, GR_GDIOBJECTS) = LGdiBefore,
    'Lifecycle deixou saldo de objetos GDI.');
  Require(GetGuiResources(GetCurrentProcess, GR_USEROBJECTS) = LUserBefore,
    'Lifecycle deixou saldo de objetos USER.');
end;

begin
  try
    Application.Initialize;
    RunButtonEditDesignerInsertion;
    Writeln('TDACButtonEdit designer insertion: PASS');
    RunNumericSuffixDesignerInsertion;
    RunNumericBcdStreaming;
    RunComboValuesStreaming;
    RunContainerHeaderStreaming;
    Writeln('TDACContainer header streaming: PASS');
    RunDateTimeDesignerInsertion;
    Writeln('TDACDateTimePicker designer insertion: PASS');
    RunLifecycle;
    Writeln('DACComponentsDesignLifecycle: PASS');
    ExitCode := 0;
  except
    on E: Exception do
    begin
      Writeln('DACComponentsDesignLifecycle: FAIL: ', E.ClassName, ': ', E.Message);
      ExitCode := 1;
    end;
  end;
end.
