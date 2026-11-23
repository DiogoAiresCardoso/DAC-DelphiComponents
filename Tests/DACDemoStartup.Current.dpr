program DACDemoStartupCurrent;

{$APPTYPE CONSOLE}
{$MINSTACKSIZE $00200000}

uses
  Data.FmtBcd,
  System.SysUtils,
  System.Types,
  System.Variants,
  Winapi.Messages,
  Winapi.Windows,
  MidasLib,
  Vcl.ComCtrls,
  Vcl.Controls,
  Vcl.Graphics,
  Vcl.StdCtrls,
  Vcl.Styles,
  Vcl.Themes,
  DAC.Components.Controls.ComboBox,
  DAC.Components.Controls.DateTimePicker,
  DAC.Components.Controls.Edit,
  DAC.Components.Controls.Memo,
  DAC.Components.Controls.NumericEdit,
  DAC.Components.Controls.RadioButton,
  DAC.Components.DesignSystem.IconAssets,
  DAC.Components.DesignSystem.ComponentStyle,
  DAC.Components.DesignSystem.ColorTokens,
  DAC.Components.DesignSystem.Theme,
  Vcl.Forms,
  Demo.Principal in '..\demo\Demo.Principal.pas' {Form1};

{$R '..\demo\Demo.res'}

procedure Require(const ACondition: Boolean; const AMessage: string);
begin
  if not ACondition then
    raise Exception.Create(AMessage);
end;

procedure VerifyTreeExampleTheme(Mode: TDACThemeMode);
begin
  Require(Form1.TreeDemo.SearchLabel.Font.Height = Form1.TreeDemo.Tree.Font.Height, 'Gallery overwrote search label font.');
  Require(Form1.TreeDemo.Status.Font.Height = Form1.TreeDemo.Tree.Font.Height, 'Gallery overwrote status font.');
  Require(Form1.TreeDemo.Instructions.Font.Height = Form1.TreeDemo.Tree.Font.Height, 'Gallery overwrote instructions font.');
  Require(Form1.TreeDemo.Header.Color = TDACComponentColors.ToVclColor(
    TDACComponentStyle.Resolve(Mode).Tokens.Controls.InputBackground), 'Header did not follow theme surface.');
  Require(Form1.TreeDemo.Status.Font.Color = TDACComponentColors.ToVclColor(
    TDACComponentStyle.Resolve(Mode).Tokens.Controls.InputText), 'Status did not follow theme text contrast.');
end;

procedure VerifyPaintedError(const AField: TDACEdit; const AMessage: string);
var
  I: Integer;
  LBitmap: TBitmap;
  LDC: HDC;
  LDivider: TRect;
  LSupport: TLabel;
  LSuffix: TControl;

  function HasRedInk(const ABounds: TRect): Boolean;
  var
    X, Y: Integer;
    LPixel: COLORREF;
  begin
    for Y := ABounds.Top to ABounds.Bottom - 1 do
      for X := ABounds.Left to ABounds.Right - 1 do
      begin
        LPixel := ColorToRGB(LBitmap.Canvas.Pixels[X, Y]);
        if (GetRValue(LPixel) > GetGValue(LPixel) + 40) and
          (GetRValue(LPixel) > GetBValue(LPixel) + 40) then
          Exit(True);
      end;
    Result := False;
  end;

  function HasRedText(const AControl: TControl): Boolean;
  var
    LBounds: TRect;
  begin
    LBounds := AControl.BoundsRect;
    InflateRect(LBounds, -2, -2);
    Result := HasRedInk(LBounds);
  end;

begin
  (Form1.FindComponent('scrInputs') as TScrollingWinControl).ScrollInView(AField);
  Application.ProcessMessages;
  LSupport := nil;
  for I := 0 to AField.ControlCount - 1 do
    if (AField.Controls[I] is TLabel) and
      (TLabel(AField.Controls[I]).Caption = AMessage) then
      LSupport := TLabel(AField.Controls[I]);
  Require((LSupport <> nil) and LSupport.Visible,
    'Mensagem de erro ausente em ' + AField.Name);

  LBitmap := TBitmap.Create;
  try
    LBitmap.SetSize(AField.Width, AField.Height);
    RedrawWindow(AField.Handle, nil, 0,
      RDW_INVALIDATE or RDW_UPDATENOW or RDW_ALLCHILDREN);
    LDC := GetDC(AField.Handle);
    try
      Require(BitBlt(LBitmap.Canvas.Handle, 0, 0, LBitmap.Width,
        LBitmap.Height, LDC, 0, 0, SRCCOPY), 'Falha ao capturar ' + AField.Name);
    finally
      ReleaseDC(AField.Handle, LDC);
    end;
    Require(HasRedText(LSupport), 'Mensagem pintada sem vermelho em ' + AField.Name);
    Require(HasRedText(AField.NativeLabel), 'Label pintado sem vermelho em ' + AField.Name);
    if AField is TDACNumericEdit then
    begin
      LSuffix := TDACNumericEdit(AField).SuffixControl;
      Require(HasRedText(LSuffix), 'Sufixo pintado sem vermelho em ' + AField.Name);
      LDivider := LSuffix.BoundsRect;
      InflateRect(LDivider, 0, -2);
      if TDACNumericEdit(AField).SuffixPosition = nspLeft then
        LDivider.Left := LDivider.Right
      else
        Dec(LDivider.Left);
      LDivider.Right := LDivider.Left + 1;
      Require(HasRedInk(LDivider), 'Divisor vermelho ausente entre o sufixo e o valor.');
    end;
  finally
    LBitmap.Free;
  end;
end;

procedure VerifyEditableCombo(const ACombo: TDACComboBox);
var
  LNative: TComboBox;
  LInfo: TComboBoxInfo;
  LEditor, LWindow, LClip: TRect;
  LRegion: HRGN;
  LDC: HDC;
  LMode: TDACThemeMode;
  LText: string;
begin
  LNative := ACombo.ComboControl;
  Require((ACombo.Style = csDropDown) and LNative.Showing,
    'Galeria perdeu o combo editavel.');
  FillChar(LInfo, SizeOf(LInfo), 0);
  LInfo.cbSize := SizeOf(LInfo);
  Require(GetComboBoxInfo(LNative.Handle, LInfo) and
    GetClientRect(LInfo.hwndItem, LEditor) and GetWindowRect(LNative.Handle, LWindow),
    'Combo editavel perdeu o editor nativo.');
  MapWindowPoints(LInfo.hwndItem, 0, LEditor, 2);
  OffsetRect(LEditor, -LWindow.Left, -LWindow.Top);
  LRegion := CreateRectRgn(0, 0, 0, 0);
  try
    Require((GetWindowRgn(LNative.Handle, LRegion) = SIMPLEREGION) and
      (GetRgnBox(LRegion, LClip) = SIMPLEREGION) and
      (LClip.Left >= LEditor.Left) and (LClip.Right <= LEditor.Right) and
      (LClip.Top = LEditor.Top) and (LClip.Bottom = LEditor.Bottom),
      'O recorte do combo deixou a moldura nativa visivel.');
  finally
    DeleteObject(LRegion);
  end;

  LDC := CreateCompatibleDC(0);
  try
    for LMode in [dtmDark, dtmLight] do
    begin
      TDACThemeManager.SetApplicationMode(LMode);
      Application.ProcessMessages;
      Require(SendMessage(LNative.Handle, WM_CTLCOLOREDIT, LDC, LInfo.hwndItem) <> 0,
        'O editor do combo nao recebeu pincel para o tema DAC.');
      Require((GetBkColor(LDC) = COLORREF(ColorToRGB(LNative.Color))) and
        (GetTextColor(LDC) = COLORREF(ColorToRGB(LNative.Font.Color))),
        'O estilo VCL substituiu as cores do editor DAC.');
    end;
  finally
    DeleteDC(LDC);
    TDACThemeManager.SetApplicationMode(dtmDark);
  end;

  ACombo.SetFocus;
  LText := 'Edicao livre';
  SendMessage(LInfo.hwndItem, EM_SETSEL, 0, -1);
  SendMessage(LInfo.hwndItem, EM_REPLACESEL, 1, LPARAM(PChar(LText)));
  Require(LNative.Focused and (ACombo.Text = LText) and (ACombo.ItemIndex = -1),
    'O recorte impediu o foco ou a digitacao no combo.');
  ACombo.OpenDropDown;
  Require(ACombo.PopupVisible, 'Combo editavel perdeu o popup DAC.');
  ACombo.SimulateDropDownClick(1);
  Require((ACombo.ItemIndex = 1) and (ACombo.Text = ACombo.Items[1]) and
    not ACombo.PopupVisible, 'Combo editavel nao confirmou o item do popup.');
end;

procedure VerifyRadioFocusBounds;
var
  LForm: TForm;
  LRadio: TDACRadioButton;
  LMode: TDACThemeMode;
  LPPI: Integer;

  procedure CheckBounds(AWidth, AHeight: Integer);
  var
    X, Y: Integer;
    LBitmap: TBitmap;
    LDC: HDC;
    LBackground, LPixel: COLORREF;
    LHasInk: Boolean;
  begin
    LRadio.SetBounds(12, 12, MulDiv(AWidth, LPPI, 96), MulDiv(AHeight, LPPI, 96));
    LRadio.SetFocus;
    Require(LRadio.Focused, 'Radio button did not receive focus.');
    LBitmap := TBitmap.Create;
    try
      LBitmap.SetSize(LRadio.Width, LRadio.Height);
      LBitmap.Canvas.Brush.Color := clFuchsia;
      LBitmap.Canvas.FillRect(Rect(0, 0, LBitmap.Width, LBitmap.Height));
      LDC := LBitmap.Canvas.Handle;
      LRadio.PaintTo(LDC, 0, 0);
      LBackground := GetPixel(LDC, LRadio.Width - 1, 0);
      Require((LBackground <> CLR_INVALID) and
        (LBackground <> COLORREF(ColorToRGB(clFuchsia))), 'Radio button background was not painted.');
      LHasInk := False;
      for Y := 0 to LRadio.Height - 1 do
        for X := 0 to LRadio.Width - 1 do
        begin
          LPixel := GetPixel(LDC, X, Y);
          if (X = 0) or (Y = 0) or (X = LRadio.Width - 1) or
            (Y = LRadio.Height - 1) then
          begin
            if LPixel <> LBackground then
              raise Exception.CreateFmt('Radio button drawing touches the edge (%d x %d, %d DPI).',
                [LRadio.Width, LRadio.Height, LPPI]);
          end
          else
            LHasInk := LHasInk or (LPixel <> LBackground);
        end;
      Require(LHasInk, 'Focused radio button drew no indicator.');
    finally
      LBitmap.Free;
    end;
  end;

begin
  LForm := TForm.CreateNew(nil);
  try
    LForm.ClientWidth := 400;
    LForm.ClientHeight := 150;
    LRadio := TDACRadioButton.Create(LForm);
    LRadio.Parent := LForm;
    LRadio.Caption := '';
    LRadio.Checked := True;
    LForm.Show;
    for LMode in [dtmLight, dtmDark] do
    begin
      LRadio.ThemeMode := LMode;
      for LPPI in [96, 144] do
      begin
        LForm.ScaleForPPI(LPPI);
        CheckBounds(25, 40);
        CheckBounds(200, 18);
        CheckBounds(12, 30);
      end;
    end;
  finally
    LForm.Free;
  end;
end;

procedure VerifyInputExamples;
var
  I: Integer;
  LChild: TControl;
  LEditGrid: TControl;
  LEditError: TDACEdit;
  LEditKinds: set of TDACEditKind;
  LLeftNumber: TDACNumericEdit;
  LNumber: TDACNumericEdit;
  LExactNumber: TDACNumericEdit;
  LExactValue: TBcd;
  LNumberGrid: TControl;
  LNumberKinds: set of TDACNumericKind;
  LNumberMasks: set of TDACNumericMaskKind;
  LStatesGrid: TControl;
begin
  Form1.GalleryTabs.ActivePage := Form1.tsInputs;
  Application.ProcessMessages;
  Require(Pos('Texto com', (Form1.FindComponent('demoMemoFilled') as TDACMemo)
    .MemoControl.Text) = 1, 'O texto demonstrativo nao chegou ao memo nativo.');
  LEditGrid := Form1.FindComponent('gcInputEditKinds') as TControl;
  LNumberGrid := Form1.FindComponent('gcInputNumericKinds') as TControl;
  LStatesGrid := Form1.FindComponent('gcInputStates') as TControl;
  Require((LEditGrid <> nil) and (LNumberGrid <> nil) and (LStatesGrid <> nil) and
    (LEditGrid.BoundsRect.Bottom <= LNumberGrid.Top) and
    (LNumberGrid.BoundsRect.Bottom <= LStatesGrid.Top),
    'Secoes de inputs ausentes, fora de ordem ou sobrepostas.');
  LEditKinds := [];
  LNumberKinds := [];
  LNumberMasks := [];
  for I := 0 to Form1.ComponentCount - 1 do
  begin
    if not (Form1.Components[I] is TControl) then
      Continue;
    LChild := TControl(Form1.Components[I]);
    if not Form1.tsInputs.ContainsControl(LChild) then
      Continue;
    if LChild.ClassType = TDACEdit then
      Include(LEditKinds, TDACEdit(LChild).EditKind)
    else if LChild is TDACNumericEdit then
    begin
      LNumber := TDACNumericEdit(LChild);
      Include(LNumberKinds, LNumber.NumericKind);
      Include(LNumberMasks, LNumber.NumericMask);
    end;
  end;
  Require(LEditKinds = [Low(TDACEditKind)..High(TDACEditKind)],
    'Galeria nao demonstrou todos os tipos de TDACEdit.');
  Require((LNumberKinds = [dnkNumber, dnkCurrency, dnkWeight]) and
    (LNumberMasks = [nmkInteger, nmkDecimal]),
    'Galeria nao demonstrou todas as modalidades de TDACNumericEdit.');

  LLeftNumber := Form1.FindComponent('demoNumericCurrencyLeft') as TDACNumericEdit;
  Require((LLeftNumber <> nil) and (LLeftNumber.SuffixPosition = nspLeft) and
    (LLeftNumber.SuffixText = #163) and (LLeftNumber.Value = 5) and
    (Pos(#163, LLeftNumber.Text) = 0) and LLeftNumber.SuffixControl.Visible and
    (LLeftNumber.SuffixControl.BoundsRect.Right <= LLeftNumber.EditControl.Left),
    'Exemplo de moeda perdeu o simbolo fixo a esquerda.');

  LNumber := Form1.FindComponent('demoNumericPercentError') as TDACNumericEdit;
  Require((LNumber <> nil) and LNumber.SuffixControl.Visible and
    (LNumber.SuffixText = '%') and (LNumber.Value = 125) and
    (LNumber.EditControl.BoundsRect.Right <= LNumber.SuffixControl.Left),
    'Exemplo numerico de erro perdeu o valor ou o sufixo fixo.');
  Require((LNumber.Status = mesNormal) and (LNumber.ErrorText = ''),
    'Exemplo numerico exibiu um erro antes da validacao.');
  LEditError := Form1.FindComponent('demoEditError') as TDACEdit;
  LNumber.SetFocus;
  LEditError.SetFocus;
  Application.ProcessMessages;
  Require(LNumber.EditControl.Focused, 'Percentual invalido deixou perder o foco.');
  Require((LNumber.Status = mesDanger) and (LNumber.ErrorText <> '') and
    (LNumber.HelperText <> '') and (LNumber.NativeLabel.Font.Color =
    TDACComponentColors.ToVclColor(TDACComponentStyle.ResolveForSurface(
      LNumber, LNumber.ThemeMode).Tokens.Controls.FieldDangerText)),
    'Exemplo numerico deve destacar o label e usar o texto de ajuda no erro.');

  VerifyPaintedError(LEditError, LEditError.ErrorText);
  VerifyPaintedError(LNumber, LNumber.ErrorText);
  LNumber.SuffixPosition := nspLeft;
  VerifyPaintedError(LNumber, LNumber.ErrorText);
  TDACThemeManager.SetApplicationMode(dtmLight);
  Application.ProcessMessages;
  VerifyPaintedError(LEditError, LEditError.ErrorText);
  VerifyPaintedError(LNumber, LNumber.ErrorText);
  LNumber.SuffixPosition := nspRight;
  VerifyPaintedError(LNumber, LNumber.ErrorText);
  TDACThemeManager.SetApplicationMode(dtmDark);

  LNumber.EditControl.SelectAll;
  SendMessage(LNumber.EditControl.Handle, WM_CHAR, Ord('5'), 1);
  LEditError.SetFocus;
  Application.ProcessMessages;
  Require((LNumber.Value = 5) and (LNumber.Status = mesNormal) and
    LEditError.EditControl.Focused, 'Corrigir o percentual nao liberou o foco.');

  LExactNumber := Form1.demoNumericExactBcd;
  Require((LExactNumber.ValueMode = nvmExactBcd) and
    (LExactNumber.SuffixPosition = nspLeft) and (LExactNumber.SuffixText = 'R$') and
    LExactNumber.TryGetEditedValueBcd(LExactValue) and
    (BcdToStr(LExactValue, TFormatSettings.Invariant) = '1234567890123.12345'),
    'A galeria deve carregar a moeda exata com R$ e cinco casas.');
  LExactNumber.Text := '10.50';
  Require(not LExactNumber.Validate, 'A moeda exata aceitou ponto decimal.');
  VerifyPaintedError(LExactNumber, LExactNumber.ErrorText);
  LExactNumber.SuffixPosition := nspRight;
  TDACThemeManager.SetApplicationMode(dtmLight);
  VerifyPaintedError(LExactNumber, LExactNumber.ErrorText);
  LExactNumber.SuffixPosition := nspLeft;
  TDACThemeManager.SetApplicationMode(dtmDark);
  LExactNumber.SetValueBcd(LExactValue);
  Require(LExactNumber.Validate, 'Recarregar o valor BCD valido deve remover o erro.');

  Form1.GalleryTabs.ActivePage := Form1.tsSelectors;
  Application.ProcessMessages;
  VerifyEditableCombo(Form1.FindComponent('demoComboEditable') as TDACComboBox);
  Require((Form1.demoQuickPeriod.StartDatePicker = Form1.demoPeriodStart) and
    (Form1.demoQuickPeriod.EndDatePicker = Form1.demoPeriodEnd) and
    (Form1.demoPeriodStart.DateTime = EncodeDate(2026, 11, 1)) and
    (Form1.demoPeriodEnd.DateTime = EncodeDate(2026, 11, 19)),
    'A galeria perdeu os campos vinculados ou o periodo de exemplo.');
  Form1.demoQuickPeriod.SelectMonth(2028, 2);
  Require((Form1.demoPeriodStart.DateTime = EncodeDate(2028, 2, 1)) and
    (Form1.demoPeriodEnd.DateTime = EncodeDate(2028, 2, 29)),
    'O atalho da galeria nao aplicou fevereiro bissexto.');
  Require((Form1.FindComponent('demoTime') as TDACDateTimePicker).PickerKind =
    dtkTime, 'Galeria perdeu o seletor de hora.');
end;

begin
  try
    Application.Initialize;
    Require(TStyleManager.TrySetStyle('Windows10', False) and
      TStyleManager.IsCustomStyleActive, 'Estilo Windows10 do demo nao carregou.');
    Form1 := TForm1.Create(nil);
    try
      Form1.Show;
      Application.ProcessMessages;
      Require(Form1.HandleAllocated, 'Demo nao criou a janela principal.');
      Require(Form1.GalleryTabs <> nil, 'Demo nao criou a galeria.');
      Require(Form1.GalleryTabs.PageCount > 0, 'Demo iniciou sem paginas.');
      Require((Form1.btnIconFileJson.IconKind = mikFileJson) and
        (Form1.btnIconFolderOpen.IconKind = mikFolderOpen) and
        (Form1.btnIconDatabase.IconKind = mikDatabase), 'Novos icones nao carregaram do DFM real.');
      Form1.GalleryTabs.ActiveIndex := Form1.tsButtons.PageIndex;
      Application.ProcessMessages;
      Require((Form1.btnIconFileJson.Parent = Form1.gcButtonIcons) and
        (Form1.btnIconFolderOpen.Parent = Form1.gcButtonIcons) and
        (Form1.btnIconDatabase.Parent = Form1.gcButtonIcons), 'Exemplos fora da secao de icones.');
      Require(Form1.btnIconDatabase.Width >= Form1.btnIconDatabase.MinimumContentWidth,
        'Exemplo com icone nao recebeu a largura minima de conteudo.');
      VerifyInputExamples;
      VerifyRadioFocusBounds;
      Form1.GalleryTabs.ActivePage := Form1.tsDBGrid;
      Application.ProcessMessages;
      Require(Form1.demoDBGrid.Showing and
        (Form1.demoDBGrid.DataSource <> nil) and
        Form1.demoDBGrid.DataSource.DataSet.Active and
        (Form1.demoDBGrid.DataSource.DataSet.RecordCount = 5) and
        (Form1.demoDBGrid.Columns.Count = 5),
        'A galeria perdeu a DBGrid ou os dados locais de exemplo.');
      Require(Form1.tsDBTreeView <> nil, 'Official DBTreeView gallery page missing.');
      Require(Form1.DBTreeDemo <> nil, 'Official gallery did not create the data-aware example.');
      Require(Form1.DBTreeDemo.Parent = Form1.tsDBTreeView, 'Tree example is outside official gallery.');
      Require(Form1.DBTreeDemo.Tree.IsDataValid, 'Official tree dataset was not loaded.');
      Form1.GalleryTabs.ActivePage := Form1.tsDBTreeView;
      Application.ProcessMessages;
      Require(Form1.DBTreeDemo.Tree.Showing, 'Official tree page is not visible.');
      Require(Form1.DBTreeDemo.Tree.ShowHeader, 'Official DB example header default.');
      Form1.DBTreeDemo.ShowHeaderBox.Checked := False;
      Require(not Form1.DBTreeDemo.Tree.ShowHeader, 'DB example header checkbox not connected.');
      Form1.DBTreeDemo.ShowHeaderBox.Checked := True;
      Require(Form1.DBTreeDemo.Tree.TrySetChecked('011', True), 'Official example check failed.');
      Require(Length(Form1.DBTreeDemo.Tree.CheckedKeys) = 1, 'Official example did not preserve marking.');
      Require(not Form1.DBTreeDemo.Tree.TrySetChecked('001', True), 'Official example allowed a blocked group.');
      Form1.DBTreeDemo.Search.Text := 'produtos';
      Require(Form1.DBTreeDemo.Tree.Model.Visible.Count = 3, 'Official search did not preserve ancestors.');
      Form1.DBTreeDemo.Search.Clear;
      Require(Form1.tsTreeView <> nil, 'Plain TreeView page missing.');
      Require(Form1.TreeDemo <> nil, 'Plain TreeView example missing.');
      Form1.GalleryTabs.ActivePage := Form1.tsTreeView;
      Application.ProcessMessages;
      Require(Form1.TreeDemo.Tree.Showing and Form1.TreeDemo.Tree.IsDataValid, 'Plain TreeView not visible or invalid.');
      Require(Form1.TreeDemo.Tree.ShowHeader, 'Official plain example header default.');
      Form1.TreeDemo.ShowHeaderBox.Checked := False;
      Require(not Form1.TreeDemo.Tree.ShowHeader, 'Plain example header checkbox not connected.');
      Form1.TreeDemo.ShowHeaderBox.Checked := True;
      Require(Form1.TreeDemo.Tree.SelectedObject <> nil, 'Object mapping was not connected.');
      Require(Form1.TreeDemo.Tree.TrySetChecked('011', True), 'Plain tree checking failed.');
      Form1.TreeDemo.ManualButtonClick(nil);
      Require(Form1.TreeDemo.Tree.Items.Count > 0, 'Manual tree items missing.');
      Form1.TreeDemo.LoadObjectsButtonClick(nil);
      Require(Form1.TreeDemo.Tree.SelectedObject <> nil, 'Object reload missing.');
      VerifyTreeExampleTheme(dtmDark);
      Form1.GalleryTabs.ActivePage := Form1.tsButtons;
      Application.ProcessMessages;
      Form1.GalleryTabs.ActivePage := Form1.tsTreeView;
      Application.ProcessMessages;
      VerifyTreeExampleTheme(dtmDark);
      TDACThemeManager.SetApplicationMode(dtmLight);
      Application.ProcessMessages;
      VerifyTreeExampleTheme(dtmLight);
      TDACThemeManager.SetApplicationMode(dtmDark);
      Application.ProcessMessages;
      VerifyTreeExampleTheme(dtmDark);
      Form1.Hide;
      Application.ProcessMessages;
    finally
      Form1.Free;
      Form1 := nil;
    end;
    Writeln('DACDemoStartup: PASS');
    ExitCode := 0;
  except
    on E: Exception do
    begin
      Writeln('DACDemoStartup: FAIL: ', E.ClassName, ': ', E.Message);
      ExitCode := 1;
    end;
  end;
end.
