unit Demo.ValidacaoSkia;

interface

uses
  Demo.Principal;

procedure ValidarGaleria(AForm: TForm1);

implementation

uses
  Data.FmtBcd,
  System.Classes,
  System.Diagnostics,
  System.IOUtils,
  System.Skia,
  System.SysUtils,
  System.Types,
  System.TypInfo,
  Vcl.ComCtrls,
  Vcl.Controls,
  Vcl.ExtCtrls,
  Vcl.Forms,
  Vcl.Graphics,
  Vcl.Imaging.pngimage,
  Vcl.Skia,
  Vcl.StdCtrls,
  Vcl.Themes,
  Winapi.Messages,
  Winapi.Windows,
  DAC.Components.BoxGeometry,
  DAC.Components.Charts.Engine,
  DAC.Components.Charts.Surface,
  DAC.Components.Controls.AreaChart,
  DAC.Components.Controls.BarChart,
  DAC.Components.Controls.Button,
  DAC.Components.Controls.ComboBox,
  DAC.Components.Controls.DBGrid,
  DAC.Components.Controls.DBGrid.Action,
  DAC.Components.Controls.DBGrid.ActionTypes,
  DAC.Components.Controls.DBGrid.Column,
  DAC.Components.Controls.DoughnutChart,
  DAC.Components.Controls.FieldChrome,
  DAC.Components.Controls.FieldSupport,
  DAC.Components.Controls.SkiaControl,
  DAC.Components.Controls.NativeWindowTheme,
  DAC.Components.Controls.LineChart,
  DAC.Components.Controls.NumericEdit,
  DAC.Components.Controls.Charts,
  DAC.Components.Controls.ReportViewer,
  DAC.Components.Controls.Selectors,
  DAC.Components.Controls.SystemText,
  DAC.Components.Controls.Tabs,
  DAC.Components.DesignSystem.ColorTokens,
  DAC.Components.DesignSystem.ComponentStyle,
  DAC.Components.DesignSystem.ControlTokens,
  DAC.Components.DesignSystem.Theme,
  DAC.Components.Skia.ChartPainter,
  DAC.Components.Skia.BackgroundPainter,
  DAC.Components.Skia.BorderPainter,
  DAC.Components.Skia.Renderer,
  DAC.Components.Skia.ScrollBarRenderer,
  Demo.ValidacaoJanela,
  Demo.Confirmacao;

type
  TDesignerAccess = class(TForm);

  TFieldCheck = class(TDACCustomFieldChrome)
  protected
    procedure DrawChrome(const ACanvas: ISkCanvas; const ADest: TRectF); override;
    procedure UpdatePaintBoxBounds; override;
    procedure UpdateChildBounds; override;
  public
    FailDraw: Boolean;
    procedure Exercise(const ACanvas: ISkCanvas);
  end;

  TGridCheck = class
    Reentered: Boolean;
    procedure Query(Sender: TObject; AColumn: TDACDBGridColumn;
      AAction: TDACDBGridAction; const AContext: TDACDBGridActionContext;
      var AVisible, AEnabled: Boolean);
  end;

  TChartCheck = class
    procedure FailFormat(Sender: TObject; const SeriesIndex, DataIndex: Integer;
      const Name: string; const Value: Double; var Text: string);
  end;

  TButtonCheck = class
    Calls: Integer;
    procedure Click(Sender: TObject);
  end;

  TModalCheck = class
    procedure DialogShown(Sender: TObject);
  end;

  TTextSink = class(TInterfacedObject, IDACNativeTextSink)
    Items: Integer;
    FailBegin, FailEnd: Boolean;
    procedure BeginNativeTextFrame;
    procedure QueueNativeText(const AItem: TDACNativeTextDrawItem);
    procedure EndNativeTextFrame;
  end;

var
  GridHandle: HWND;
  PaintCount: array[TDACScrollHookAxis] of Integer;
  ValidScroll: array[TDACScrollHookAxis] of Boolean;
  HookCount: Integer;

procedure ObserveGridScroll(const AInfo: TDACScrollHookPaintInfo);
begin
  if AInfo.ControlHandle <> GridHandle then Exit;
  Inc(PaintCount[AInfo.Axis]);
  ValidScroll[AInfo.Axis] := (AInfo.TargetWindow = GridHandle) and
    AInfo.RenderedWithSkia and AInfo.PresentedWithBitBlt and
    (((HookCount = 0) and (AInfo.Source = spsNativeFallback) and
    (AInfo.Profile = svpMaxxRuralMD) and (AInfo.CoordinateSpace = scsControlWindowDC)) or
    ((HookCount > 0) and (AInfo.Source = spsStyleHook)));
end;

procedure TGridCheck.Query(Sender: TObject; AColumn: TDACDBGridColumn;
  AAction: TDACDBGridAction; const AContext: TDACDBGridActionContext;
  var AVisible, AEnabled: Boolean);
begin
  Reentered := TDACDBGrid(Sender).ActionRect(AColumn.Index, 0, 0).IsEmpty;
  raise EAbort.Create('Interromper consulta de estado');
end;

procedure TButtonCheck.Click(Sender: TObject);
begin
  Inc(Calls);
end;

procedure TModalCheck.DialogShown(Sender: TObject);
begin
  TTimer(Sender).Enabled := False;
  TConfirmacaoPedido(TTimer(Sender).Owner).Cancelar.Click;
end;

procedure TTextSink.BeginNativeTextFrame;
begin
  if FailBegin then raise EAbort.Create('Begin');
end;

procedure TTextSink.EndNativeTextFrame;
begin
  if FailEnd then raise EAbort.Create('End');
end;

procedure TTextSink.QueueNativeText(const AItem: TDACNativeTextDrawItem);
begin
  Inc(Items);
end;

procedure Require(ACondition: Boolean; const ACase: string);
begin
  if not ACondition then
    raise Exception.Create(ACase);
end;

procedure TChartCheck.FailFormat(Sender: TObject; const SeriesIndex, DataIndex: Integer;
  const Name: string; const Value: Double; var Text: string);
begin
  raise EAbort.Create('Interromper o primeiro quadro');
end;

procedure CheckChartRecovery(AChart: TDACChart);
var
  LEngine: TDACChartEngine;
  LTarget: TDACChartSurface;
  LCheck: TChartCheck;
  LFailed: Boolean;
  LJSON: string;
begin
  LJSON := AChart.SaveJSON;
  AChart.LoadJSON(LJSON);
  Require(AChart.SaveJSON = LJSON, 'Persistencia das opcoes');
  LEngine := TDACChartEngine.Create;
  LTarget := nil;
  LCheck := nil;
  try
    LTarget := TDACChartSurface.Create;
    LCheck := TChartCheck.Create;
    LEngine.Configure('{"animation":false,"series":[{"type":"pie","data":[3,7]}]}');
    LEngine.OnFormat := LCheck.FailFormat;
    LFailed := False;
    try
      LEngine.Render(LTarget, 320, 200, 96, PointF(-1,-1), 1);
    except
      on EAbort do LFailed := True;
    end;
    LEngine.OnFormat := nil;
    Require(LFailed, 'Falha simulada no grafico');
    LEngine.Configure(LJSON);
    LEngine.Render(LTarget, 480, 260, 144, PointF(-1,-1), 1);
    Require(LEngine.Marks.Count = 8, 'Primeiro quadro apos excecao no grafico');
  finally
    LEngine.Free;
    LCheck.Free;
    LTarget.Free;
  end;
end;

procedure CheckTextAndCharts;
var
  LRenderer: TDACSkiaRenderer;
  LSurface: ISkSurface;
  LOuter, LInner: TTextSink;
  LSink1, LSink2: IDACNativeTextSink;
  LSeries: TDACChartSeries;
  LOptions: TDACChartDisplayOptions;

  procedure Exercise(const APainter: IDACChartPainter);
  begin
    APainter.Draw(LSurface.Canvas, RectF(0, 0, 320, 180), [LSeries], LOptions,
      TDACComponentStyle.Resolve(TDACThemeManager.ApplicationMode));
    LSurface.Flush;
  end;

  procedure SendText;
  begin
    LRenderer.Text(LSurface.Canvas, 'Teste', 'Segoe UI', 10, 10, 12, $FFFFFFFF);
  end;

begin
  LSurface := TSkSurface.MakeRaster(TSkImageInfo.Create(320, 180));
  LRenderer := TDACSkiaRenderer.Create;
  try
    LOuter := TTextSink.Create;
    LSink1 := LOuter;
    LInner := TTextSink.Create;
    LSink2 := LInner;
    LRenderer.BeginNativeText(LSink1);
    try
      SendText;
      LInner.FailBegin := True;
      try
        LRenderer.BeginNativeText(LSink2);
      except
        on EAbort do LInner.FailBegin := False;
      end;
      SendText;
      LRenderer.BeginNativeText(LSink2);
      try
        SendText;
      finally
        LInner.FailEnd := True;
        try
          LRenderer.EndNativeText;
        except
          on EAbort do LInner.FailEnd := False;
        end;
      end;
      SendText;
      Require((LOuter.Items = 3) and (LInner.Items = 1) and
        not LInner.FailBegin and not LInner.FailEnd, 'Reentrada do texto nativo');
      LSeries := Default(TDACChartSeries);
      LSeries.Color := $FF228833;
      SetLength(LSeries.Points, 2);
      LSeries.Points[0].Value := 12;
      LSeries.Points[1].Value := 8;
      LSeries.Points[0].Label_ := 'A';
      LSeries.Points[1].Label_ := 'B';
      LOptions := Default(TDACChartDisplayOptions);
      LOptions.AnimationPhase := 1;
      LOptions.ShowLabels := True;
      Exercise(TDACBarChartPainter.Create(LRenderer));
      Exercise(TDACLineChartPainter.Create(LRenderer));
      Exercise(TDACAreaChartPainter.Create(LRenderer));
      Exercise(TDACDoughnutChartPainter.Create(LRenderer));
    finally
      LRenderer.EndNativeText;
    end;
  finally
    LRenderer.Free;
  end;
end;

procedure TFieldCheck.UpdatePaintBoxBounds;
begin
  if Assigned(PaintBox) then PaintBox.SetBounds(0, 0, Width, Height);
end;

procedure TFieldCheck.UpdateChildBounds;
begin
end;

procedure TFieldCheck.DrawChrome(const ACanvas: ISkCanvas; const ADest: TRectF);
begin
  ACanvas.Translate(1, 1);
  ACanvas.ClipRect(ADest);
  if FailDraw then raise EAbort.Create('Interromper desenho');
  Renderer.FillRoundRect(ACanvas, ADest, $FFFFFFFF, 0);
end;

procedure TFieldCheck.Exercise(const ACanvas: ISkCanvas);
begin
  PaintBox.OnDraw(PaintBox, ACanvas, RectF(0, 0, 2, 2), 1);
end;

procedure CheckExtensions(const ACanvas: ISkCanvas);
var
  LControl: TDACSkiaControl;
  LField: TFieldCheck;
begin
  LControl := TDACSkiaControl.Create(nil);
  try
    Require(LControl.StyleElements = [], 'Estilo da base Skia');
    LControl.ThemeMode := dtmDark;
    Require((LControl.Theme = LControl.Container.Theme) and
      not LControl.HandleAllocated, 'Tema da extensao Skia');
    LControl.PaintBox.OnDraw(LControl.PaintBox, ACanvas, RectF(0, 0, 32, 32), 1);
  finally
    LControl.Free;
  end;
  LField := TFieldCheck.Create(nil);
  try
    Require(LField.StyleElements = [], 'Estilo da base de campos');
    LField.FailDraw := True;
    try
      LField.Exercise(ACanvas);
    except
      on EAbort do LField.FailDraw := False;
    end;
    Require(not LField.FailDraw, 'Excecao no desenho do campo');
    LField.Exercise(ACanvas);
  finally
    LField.Free;
  end;
end;

procedure CheckPixels(ALog: TStrings);
const
  Side = 32;
var
  LPixels: array[0..Side * Side - 1] of Cardinal;
  LSurface: ISkSurface;
  LRenderer: TDACSkiaRenderer;
  LBorder: TDACSkiaBorderPainter;
  LBackground: TDACSkiaBackgroundPainter;
  LStroke: TDACBorderStyle;
  LFill: TDACBackgroundStyle;
  LEmpty, LSmall, LOutside, I: Integer;
  LBox: TDACBoxGeometry;
  LRadii: TDACCornerRadii;

  function CountPixels: Integer;
  var
    LPixel: Cardinal;
  begin
    LSurface.Flush;
    Result := 0;
    for LPixel in LPixels do
      if LPixel <> 0 then Inc(Result);
  end;

begin
  LSurface := TSkSurface.MakeRasterDirect(TSkImageInfo.Create(Side, Side),
    @LPixels[0], Side * SizeOf(Cardinal));
  Require(LSurface <> nil, 'Superficie raster');
  LSurface.Canvas.Clear(0);
  CheckExtensions(LSurface.Canvas);
  LSurface.Canvas.Clear(0);
  Require(CountPixels = 0, 'Restauracao do recorte depois de excecao');
  LRenderer := TDACSkiaRenderer.Create;
  LBorder := nil;
  LBackground := nil;
  try
    LBorder := TDACSkiaBorderPainter.Create(LRenderer);
    LBackground := TDACSkiaBackgroundPainter.Create(LRenderer);
    LFill := Default(TDACBackgroundStyle);
    LFill.Color := $80FFFFFF;
    LSurface.Canvas.Clear(0);
    LBackground.Draw(LSurface.Canvas, RectF(4,4,28,28), LFill);
    Require(CountPixels = 0, 'Fundo transparente');
    LFill.Alpha := 128;
    LBackground.Draw(LSurface.Canvas, RectF(4,4,28,28), LFill);
    Require((CountPixels = 576) and (LPixels[16*Side+16] shr 24 = 64), 'Alpha composto');
    LSurface.Canvas.Clear(0);
    LStroke := Default(TDACBorderStyle);
    LStroke.Color := $FFFFFFFF;
    LStroke.Alpha := 255;
    LStroke.Radius := 4;
    LBorder.Draw(LSurface.Canvas, RectF(4,4,28,28), LStroke);
    Require(CountPixels = 0, 'Borda de largura zero');
    LStroke.Width := 2;
    LBorder.Draw(LSurface.Canvas, RectF(16,16,16,16), LStroke);
    LEmpty := CountPixels;
    LSurface.Canvas.Clear(0);
    LStroke.Width := 8;
    LStroke.Radius := 0;
    LBorder.Draw(LSurface.Canvas, RectF(14,14,18,18), LStroke);
    LSmall := CountPixels;
    LOutside := 0;
    for I := 0 to High(LPixels) do
      if (LPixels[I] <> 0) and not Rect(14,14,18,18).Contains(Point(I mod Side, I div Side)) then
        Inc(LOutside);
    ALog.Add(Format('pixels empty=%d small=%d outside=%d', [LEmpty, LSmall, LOutside]));
    Require((LEmpty = 0) and (LSmall = 16) and (LOutside = 0), 'Contorno interno');
    LRadii := Default(TDACCornerRadii);
    LRadii[0] := PointF(32, 16);
    LRadii[1] := PointF(16, 8);
    LBox := TDACBoxGeometry.Prepare(TDACContour.Create(RectF(4, 4, 28, 28),
      LRadii), RectF(0, 2, 4, 1));
    Require((LBox.Outer.Radii[0].X = 16) and (LBox.Inner.Radii[0].Y = 6)
      and not LBox.Outer.Contains(PointF(4, 4)) and LBox.Inner.Contains(PointF(14, 14)),
      'Normalizacao de raios e hit test');
    LSurface.Canvas.Clear(0);
    LRenderer.Border(LSurface.Canvas, LBox, $80FFFFFF);
    LSurface.Flush;
    Require((LPixels[20*Side+4] = 0) and (LPixels[20*Side+25] shr 24 = 128)
      and (LPixels[27*Side+27] shr 24 = 128), 'Lados e alpha nos cantos');
    Require((DACSnapRect(RectF(0.2, 0.2, 9.8, 9.8), 1.5).Right = 10)
      and DACInset(RectF(0, 0, 2, 2), 1).IsEmpty, 'Escala fracionaria e caixa consumida');
    ALog.Add('PASS lados, cantos, opacidade, escala e hit test');
  finally
    LBackground.Free;
    LBorder.Free;
    LRenderer.Free;
    LSurface := nil;
  end;
end;

procedure CheckTabClick(ATabs: TDACTabs; APage: TTabSheet; AViaOwner: Boolean = False);
var
  I: Integer;
  LHeader: TDACTabHeaderControl;
  LTarget: TWinControl;
  LChild: TControl;
  LDesign: Boolean;
  LCenter: TPointF;
  LPos: LPARAM;
  LPrevious: TTabSheet;
begin
  LHeader := nil;
  for I := 0 to ATabs.ControlCount - 1 do
    if ATabs.Controls[I] is TDACTabHeaderControl then
      LHeader := TDACTabHeaderControl(ATabs.Controls[I]);
  Require(Assigned(LHeader) and LHeader.Showing, 'Cabecalho de ' + ATabs.Name);
  LDesign := csDesigning in ATabs.ComponentState;
  LPrevious := ATabs.ActivePage;
  Require(Assigned(LPrevious) and (LPrevious <> APage), 'Aba inicial de ' + ATabs.Name);
  LCenter := LHeader.TabRectForPage(APage.PageIndex).CenterPoint;
  LTarget := LHeader;
  if AViaOwner then
  begin
    LTarget := ATabs;
    LCenter.Offset(LHeader.Left, LHeader.Top);
  end;
  LPos := MakeLParam(Round(LCenter.X), Round(LCenter.Y));
  if LDesign then
  begin
    if not AViaOwner then
    begin
      LChild := LHeader.ControlAtPos(Point(Round(LCenter.X), Round(LCenter.Y)), False);
      Require(Assigned(LChild) and (LChild.Perform(CM_DESIGNHITTEST, 0, LPos) <> 0),
        'Designer: camada sob o cursor em ' + APage.Name);
    end;
    Require(LTarget.Perform(CM_DESIGNHITTEST, 0, LPos) <> 0,
      'Designer: alvo da aba ' + APage.Name);
    Require(ATabs.ActivePage = LPrevious, 'Designer: consulta nao muda a pagina');
  end;
  LTarget.Perform(WM_LBUTTONDOWN, MK_LBUTTON, LPos);
  LTarget.Perform(WM_LBUTTONUP, 0, LPos);
  Require((ATabs.ActivePage = APage) and (ATabs.ActiveIndex = APage.PageIndex) and
    APage.Showing and not LPrevious.Showing, 'Clique na aba ' + APage.Name);
  if not LDesign then Exit;
  Require(LTarget.Perform(CM_DESIGNHITTEST, 0, LPos) = 0,
    'Designer: aba ativa permite selecionar o componente');
  Require(LTarget.Perform(CM_DESIGNHITTEST, 0, 0) = 0,
    'Designer: margem livre para selecao');
end;

procedure CheckDesignerTabs(ARoot: TForm1; ALog: TStrings);
begin
  ARoot.Show;
  try
    CheckTabClick(ARoot.GalleryTabs, ARoot.tsLayout);
    CheckTabClick(ARoot.ExampleTabs, ARoot.tabAccess);
    CheckTabClick(ARoot.ExampleTabs, ARoot.tabActivity, True);
    CheckTabClick(ARoot.ExampleTabs, ARoot.tabProfile);
    CheckTabClick(ARoot.GalleryTabs, ARoot.tsOverview, True);
    ALog.Add('PASS Designer TDACTabs vertical, horizontal, retorno e selecao');
  finally
    ARoot.Hide;
  end;
end;

procedure CheckDetachedTabs(ALog: TStrings);
var
  LDesign, LPanelHost: Boolean;
  LForm: TForm;
  LPanel: TPanel;
  LTabs: TDACTabs;
  LFirst, LHidden, LLast: TTabSheet;
  LStream: TMemoryStream;

  function AddPage(const ACaption: string; AVisible: Boolean): TTabSheet;
  begin
    Result := TTabSheet.Create(LForm);
    Result.Caption := ACaption;
    Result.TabVisible := AVisible;
    Result.PageControl := LTabs;
  end;

begin
  for LDesign := False to True do
    for LPanelHost := False to True do
    begin
      LForm := TForm.CreateNew(nil);
      try
        if LDesign then TDesignerAccess(LForm).SetDesigning(True);
        LPanel := TPanel.Create(LForm);
        LTabs := TDACTabs.Create(LForm);
        if LPanelHost then LTabs.Parent := LPanel;
        Require((LTabs.TabIndex = -1) and (GetOrdProp(LTabs, 'TabIndex') = -1),
          'TabIndex inicial sem janela');
        LTabs.TabIndex := -1;
        LTabs.ActivePage := nil;
        Require(not LTabs.HandleAllocated, 'Selecao vazia criou janela');
        Require(not IsStoredProp(LTabs, 'TabIndex'), 'TabIndex deve manter stored False');
        LTabs.ActiveIndex := 2;
        LFirst := AddPage('Primeira', True);
        LHidden := AddPage('Oculta', False);
        LLast := AddPage('Ultima', True);
        Require(LTabs.ActivePage = LLast, 'ActiveIndex antes de criar paginas');
        LTabs.TabIndex := 0;
        LTabs.TabIndex := 1;
        Require((LTabs.ActivePage = LLast) and (LTabs.ActiveIndex = 2) and
          (LTabs.TabIndex = 1), 'TabIndex deve ignorar a pagina oculta');
        LTabs.ActiveIndex := 1;
        Require((LTabs.ActivePage = LHidden) and (LTabs.TabIndex = -1),
          'ActiveIndex deve incluir a pagina oculta');
        LTabs.ActivePage := nil;
        Require((LTabs.ActiveIndex = -1) and (LTabs.TabIndex = -1), 'Limpar pagina ativa');
        LTabs.ActivePage := LLast;
        LLast.Caption := 'Atualizada';
        LStream := TMemoryStream.Create;
        try
          LStream.WriteComponent(LTabs);
        finally
          LStream.Free;
        end;
        Require((LTabs.PageCount = 3) and not LTabs.HandleAllocated and
          not LPanel.HandleAllocated and not LForm.HandleAllocated,
          'Abas desconectadas mantiveram janela');
        if LPanelHost then LPanel.Parent := LForm else LTabs.Parent := LForm;
        LForm.Show;
        Require((LTabs.ActivePage = LLast) and (LTabs.ActiveIndex = 2) and
          (LTabs.TabIndex = 1) and LLast.Showing, 'Restaurar selecao ao conectar');
        LTabs.TabIndex := 0;
        Require((LTabs.ActivePage = LFirst) and LFirst.Showing and
          (TPageControl(LTabs).TabIndex = 0), 'Selecao nativa depois de conectar');
        LTabs.Parent := nil;
        LFirst.Free;
        LHidden.TabVisible := True;
        LTabs.ActivePage := LLast;
        Require((LTabs.PageCount = 2) and (LTabs.ActiveIndex = 1) and
          (LTabs.TabIndex = 1) and not LTabs.HandleAllocated,
          'Remover e mostrar paginas depois de desconectar');
      finally
        LForm.Free;
      end;
    end;
  ALog.Add('PASS TDACTabs sem Parent, painel solto, indices e conexao');
end;

procedure CheckDesignerDFM(AForm: TForm1; ALog: TStrings);
var
  LRoot: TForm1;
  LStream: TResourceStream;
  LChild: TControl;
  I, LSurface, LPreview: Integer;
begin
  { Read the actual Demo resource with csDesigning set before any children
    are created. The tabs are still detached while the memo reads its text. }
  LRoot := TForm1.CreateNew(nil);
  try
    TDesignerAccess(LRoot).SetDesigning(True);
    LStream := TResourceStream.Create(HInstance, TForm1.ClassName, RT_RCDATA);
    try
      LStream.ReadComponent(LRoot);
    finally
      LStream.Free;
    end;
    Require((LRoot.GalleryTabs <> nil) and
      (LRoot.GalleryTabs.PageCount = AForm.GalleryTabs.PageCount),
      'Designer: leitura das abas do Demo');
    Require((LRoot.Notes <> nil) and (csDesigning in LRoot.Notes.ComponentState) and
      (GetParentForm(LRoot.Notes) = LRoot) and (LRoot.Notes.Text <> ''),
      'Designer: memo com texto ligado ao formulario');
    LSurface := -1;
    LPreview := -1;
    for I := 0 to LRoot.Notes.ControlCount - 1 do
    begin
      LChild := LRoot.Notes.Controls[I];
      if LChild is TSkPaintBox then
        LSurface := I;
      if (LChild is TLabel) and LChild.Visible and
        (TLabel(LChild).Caption = LRoot.Notes.Text) then
        LPreview := I;
    end;
    Require((LSurface >= 0) and (LPreview > LSurface),
      'Designer: texto de Observacoes sobre a superficie Skia');
    ALog.Add(Format('PASS Designer DFM TForm1 components=%d TDACMemo preview',
      [LRoot.ComponentCount]));
    CheckDesignerTabs(LRoot, ALog);
  finally
    LRoot.Free;
  end;
end;

procedure CheckStreaming;
var
  LStream: TMemoryStream;
  LButton, LCopy: TDACButton;
  LOwner, LTarget: TForm;
begin
  LStream := TMemoryStream.Create;
  LOwner := nil;
  LTarget := nil;
  try
    LOwner := TForm.CreateNew(nil);
    LTarget := TForm.CreateNew(nil);
    LButton := TDACButton.Create(LOwner);
    LButton.Name := 'ButtonSample';
    Require(not LButton.HandleAllocated, 'Criacao sem pai');
    LButton.Kind := mbkSecondary;
    LButton.Caption := 'DAC';
    LButton.CornerRadius := 17;
    LButton.Parent := LOwner;
    LStream.WriteComponent(LOwner);
    LStream.Position := 0;
    LStream.ReadComponent(LTarget);
    LCopy := LTarget.FindComponent('ButtonSample') as TDACButton;
    Require((LCopy <> nil) and (LCopy.Kind = LButton.Kind) and
      (LCopy.Caption = LButton.Caption) and
      (LCopy.CornerRadius = LButton.CornerRadius), 'DFM do botao');
  finally
    LTarget.Free;
    LOwner.Free;
    LStream.Free;
  end;
end;

function EvidenceDirectory: string;
begin
  if FindCmdLineSwitch('evidencias-locais') then Result := GetCurrentDir
  else Result := ExtractFilePath(ParamStr(0));
end;

procedure CapturePage(AForm: TForm1; const AName: string);
var
  LBitmap: Vcl.Graphics.TBitmap;
  LPng: TPngImage;
  LDC: HDC;
begin
  LBitmap := Vcl.Graphics.TBitmap.Create;
  try
    LBitmap.PixelFormat := pf24bit;
    LBitmap.SetSize(AForm.ClientWidth, AForm.ClientHeight);
    LDC := GetDC(AForm.Handle);
    try
      Require((LDC <> 0) and BitBlt(LBitmap.Canvas.Handle, 0, 0, LBitmap.Width,
        LBitmap.Height, LDC, 0, 0, SRCCOPY), 'Captura da galeria');
    finally
      if LDC <> 0 then ReleaseDC(AForm.Handle, LDC);
    end;
    LPng := TPngImage.Create;
    try
      LPng.Assign(LBitmap);
      LPng.SaveToFile(TPath.Combine(EvidenceDirectory, AName + '.png'));
    finally
      LPng.Free;
    end;
  finally
    LBitmap.Free;
  end;
end;

procedure CheckGrid(AForm: TForm1; ALog: TStrings);
var
  LGrid: TDACDBGrid;
  LQuery: TGridCheck;
  LMode: TDACThemeMode;
  LAxis: TDACScrollHookAxis;
  LBounds: TRect;
  LID: Integer;
  LFailed: Boolean;
begin
  LGrid := AForm.demoDBGrid;
  LID := AForm.OrdersData.FieldByName('ID').AsInteger;
  LQuery := TGridCheck.Create;
  try
    LGrid.OnActionState := LQuery.Query;
    LFailed := False;
    try
      LGrid.ActionRect(5, 0, 0);
    except
      on EAbort do LFailed := True;
    end;
    Require(LFailed and LQuery.Reentered and
      (AForm.OrdersData.FieldByName('ID').AsInteger = LID), 'Reentrada e falha na grade');
  finally
    LGrid.OnActionState := nil;
    LQuery.Free;
  end;
  LBounds := LGrid.BoundsRect;
  try
    LGrid.SetBounds(LBounds.Left, LBounds.Top, 420, 260);
    for LMode in [dtmDark, dtmLight] do
    begin
      LGrid.ThemeMode := LMode;
      Application.ProcessMessages;
      GridHandle := LGrid.Handle;
      HookCount := DACNativeScrollBarHookAuthorityCount(GridHandle);
      Require(HookCount = 0, 'O Demo deve desenhar a rolagem diretamente');
      PaintCount[shaHorizontal] := 0;
      PaintCount[shaVertical] := 0;
      SetDACScrollPaintObserver(ObserveGridScroll);
      try
        LGrid.Perform(WM_NCPAINT, 1, 0);
      finally
        SetDACScrollPaintObserver(nil);
      end;
      ALog.Add(Format('grid theme=%d hooks=%d horizontal=%d vertical=%d',
        [Ord(LMode), HookCount, PaintCount[shaHorizontal], PaintCount[shaVertical]]));
      if DACScrollHighContrastEnabled then Continue;
      for LAxis := Low(TDACScrollHookAxis) to High(TDACScrollHookAxis) do
        Require((PaintCount[LAxis] = 1) and ValidScroll[LAxis],
          'Pintura exclusiva das barras da grade');
    end;
  finally
    LGrid.ThemeMode := dtmInherit;
    LGrid.BoundsRect := LBounds;
    Application.ProcessMessages;
  end;
end;

procedure CheckFieldStates(AMode: TDACThemeMode);
var
  LTokens: TDACControlTokens;
  LState: TDACResolvedFieldState;
  LEdit, LCommon: TDACFieldChromeResult;
begin
  LTokens := TDACComponentStyle.Resolve(AMode).Tokens.Controls;
  LState := TDACFieldStateResolver.Resolve(True, False, False, True, False, True, mfvDanger);
  LEdit := TDACFieldChromeResolver.ResolveEdit(LState, LTokens, False);
  LCommon := TDACFieldChromeResolver.Resolve(LState, LTokens);
  Require((LEdit.BorderAlpha = 255) and (LCommon.BorderAlpha = 215) and
    (LEdit.BorderColor = LTokens.InputDangerBorder) and
    (LCommon.BorderColor = LEdit.BorderColor) and
    (LEdit.BorderWidth = LTokens.InputFocusBorderWidth), 'Foco e erro');
  LState.Availability := mfaReadOnly;
  LEdit := TDACFieldChromeResolver.ResolveEdit(LState, LTokens, True);
  Require(LEdit.CanFocus and not LEdit.CanModify, 'Somente leitura');
  LState.Availability := mfaLoading;
  LEdit := TDACFieldChromeResolver.ResolveEdit(LState, LTokens, False);
  Require(not LEdit.CanFocus and not LEdit.CanModify and
    (LEdit.BorderAlpha = LTokens.InputBorderAlphaDisabled), 'Carregando');
end;

procedure CheckKeyboard(AButton: TDACButton);
var
  LHandler: TNotifyEvent;
  LCheck: TButtonCheck;
begin
  LHandler := AButton.OnClick;
  LCheck := TButtonCheck.Create;
  try
    AButton.OnClick := LCheck.Click;
    AButton.Perform(WM_KEYDOWN, VK_RETURN, 0);
    AButton.Perform(WM_KEYUP, VK_RETURN, 0);
    Require(LCheck.Calls = 1, 'Enter no botao');
    AButton.Perform(WM_KEYDOWN, VK_SPACE, 0);
    AButton.Perform(WM_KEYUP, VK_SPACE, 0);
    Require(LCheck.Calls = 2, 'Espaco no botao');
  finally
    AButton.OnClick := LHandler;
    LCheck.Free;
  end;
end;

procedure CheckInteractions(AForm: TForm1; ALog: TStrings);
var
  LValue: TBcd;
  LID: Integer;
  LRect: TRect;
  LDialog: TConfirmacaoPedido;
  LModalCheck: TModalCheck;
  LTimer: TTimer;
  LText: string;
  LParam: NativeInt;
  LBounds: TRect;
begin
  Require(AForm.demoStatusTimeline.NormalizedSegmentCount > 0, 'Segmentos da linha do tempo');
  AForm.GalleryTabs.ActiveIndex := AForm.tsButtons.PageIndex;
  CheckKeyboard(AForm.btnKindSecondary);
  AForm.btnKindSecondary.ShowIcon := False;
  AForm.btnKindSecondary.Click;
  Require(Pos('Editar', AForm.StatusBar.LeftText) > 0, 'Acao secundaria');
  AForm.btnKindSecondary.ShowIcon := True;
  LText := AForm.StatusBar.LeftText;
  Require(not AForm.btnDisabled.Enabled and not AForm.btnDisabled.CanFocus, 'Foco desabilitado');
  AForm.btnLoading.Click;
  Require(AForm.StatusBar.LeftText = LText, 'Botao indisponivel ou carregando');
  AForm.GalleryTabs.ActiveIndex := AForm.tsInputs.PageIndex;
  AForm.CustomerCode.ButtonControl.Click;
  Require((AForm.CustomerCode.Text = '1001') and AForm.Locked.ReadOnly, 'Pesquisa e leitura');
  AForm.Price.Text := '';
  AForm.Price.ValueMode := nvmExactBcd;
  AForm.Price.SetValueBcd(StrToBcd('147'));
  Require(AForm.Price.TryGetEditedValueBcd(LValue) and
    (BcdCompare(LValue, StrToBcd('147')) = 0), 'Leitura BCD');
  AForm.Notes.Text := 'Um' + sLineBreak + 'Dois';
  AForm.GalleryTabs.ActiveIndex := AForm.tsSelections.PageIndex;
  AForm.demoPeriodStart.OpenPopup;
  Require(AForm.demoPeriodStart.PopupVisible, 'Abertura do calendario');
  AForm.demoPeriodStart.SimulatePopupKey(VK_ESCAPE);
  Require(not AForm.demoPeriodStart.PopupVisible, 'Cancelamento do calendario');
  AForm.demoQuickPeriod.OpenPopup;
  AForm.demoQuickPeriod.ClosePopup;
  AForm.demoQuickPeriod.SelectMonth(2024, 2);
  Require((Trunc(AForm.demoPeriodStart.DateTime) = EncodeDate(2024,2,1)) and
    (Trunc(AForm.demoPeriodEnd.DateTime) = EncodeDate(2024,2,29)) and
    not AForm.demoQuickPeriod.UpdatingPickers, 'Periodo bissexto');
  AForm.demoRadio.Click;
  AForm.demoRadio.Click;
  AForm.demoCheck.Click;
  AForm.demoToggle.Click;
  Require(AForm.demoRadio.Checked and AForm.demoCheck.Checked and
    not AForm.demoToggle.Checked, 'Seletores');
  AForm.GalleryTabs.ActiveIndex := AForm.tsLayout.PageIndex;
  AForm.ExampleProfile.Text := 'Perfil editado';
  CheckTabClick(AForm.ExampleTabs, AForm.tabAccess);
  Require(AForm.ExampleAccess.Showing, 'Segunda aba');
  CheckTabClick(AForm.ExampleTabs, AForm.tabProfile);
  Require(AForm.ExampleProfile.Text = 'Perfil editado', 'Edicao entre abas');
  AForm.GalleryTabs.ActiveIndex := AForm.tsIndicators.PageIndex;
  AForm.progressSlider.Value := -1;
  Require(AForm.demoProgress.Value = 0, 'Limite inferior');
  AForm.progressSlider.Value := 101;
  Require(AForm.demoCircularProgress.Value = 100, 'Limite superior');
  AForm.Animate.Click;
  Require(not AForm.LoadingSpinner.Active and not AForm.LoadingDots.Active and
    not AForm.LoadingSkeleton.Active, 'Pausa das animacoes');
  AForm.Animate.Click;
  Require(AForm.LoadingSpinner.Active, 'Retomada das animacoes');
  Require(AForm.Badge3.Left + AForm.Badge3.Width < AForm.RestoreBadge.Left,
    'Separacao da etiqueta');
  AForm.Badge3.OnCloseClick(AForm.Badge3);
  Require(not AForm.Badge3.Visible, 'Fechamento da etiqueta');
  AForm.RestoreBadge.Click;
  Require(AForm.Badge3.Visible, 'Restauracao da etiqueta');
  ALog.Add('PASS botoes, campos, BCD, datas, seletores, abas e indicadores');

  AForm.GalleryTabs.ActiveIndex := AForm.tsFeedback.PageIndex;
  AForm.TipTarget.Click;
  Require(AForm.demoTooltip.Visible, 'Dica do botao');
  AForm.demoTooltip.TargetControl := nil;
  Require(not AForm.demoTooltip.Visible, 'Remocao do alvo');
  AForm.demoTooltip.TargetControl := AForm.TipTarget;
  LDialog := TConfirmacaoPedido.Create(AForm);
  try
    LDialog.Enviar.Click;
    Require(LDialog.ModalResult = mrOk, 'Aceite do dialogo');
    LDialog.Cancelar.Click;
    Require(LDialog.ModalResult = mrCancel, 'Cancelamento do dialogo');
    LTimer := nil;
    LModalCheck := TModalCheck.Create;
    try
      LTimer := TTimer.Create(LDialog);
      LTimer.Interval := 120;
      LTimer.OnTimer := LModalCheck.DialogShown;
      AForm.Backdrop.ShowModalWithBackdrop(LDialog, AForm.Backdrop.CreateRequest(AForm, AForm));
    finally
      LTimer.Free;
      LModalCheck.Free;
    end;
  finally
    LDialog.Free;
  end;
  Application.ProcessMessages;
  Require(AForm.Backdrop.ActiveSessionCount = 0, 'Encerramento da mascara');
  ALog.Add('PASS dica, confirmacao DAC e encerramento do backdrop');

  AForm.GalleryTabs.ActiveIndex := AForm.tsOverview.PageIndex;
  AForm.OpenOrders.Click;
  Require(AForm.GalleryTabs.ActivePage = AForm.tsOrders, 'Atalho de pedidos');
  AForm.demoPagination.PageIndex := AForm.demoPagination.PageCount;
  Require((AForm.OrdersData.RecordCount = 2) and
    (AForm.OrdersData.FieldByName('ID').AsInteger = 1081), 'Ultima pagina');
  AForm.demoPagination.PageIndex := 1;
  AForm.demoPagination.PageSize := 20;
  Require((AForm.demoPagination.PageCount = 5) and (AForm.OrdersData.RecordCount = 20),
    'Quantidade por pagina');
  AForm.OrdersData.Next;
  LID := AForm.OrdersData.FieldByName('ID').AsInteger;
  AForm.demoDBGrid.Repaint;
  AForm.demoDBGrid.Repaint;
  Require(AForm.OrdersData.FieldByName('ID').AsInteger = LID, 'Cursor da grade');
  CheckGrid(AForm, ALog);
  LRect := AForm.demoDBGrid.ActionRect(5, 0, 0);
  Require(not LRect.IsEmpty, 'Alvo da acao de pedido');
  LParam := LRect.CenterPoint.X or (LRect.CenterPoint.Y shl 16);
  AForm.demoDBGrid.Perform(WM_LBUTTONDOWN, MK_LBUTTON, LParam);
  AForm.demoDBGrid.Perform(WM_LBUTTONUP, 0, LParam);
  Require(Pos('Pedido 1001', AForm.StatusBar.LeftText) = 1, 'Acao da primeira linha');
  AForm.GalleryTabs.ActiveIndex := AForm.tsTrees.PageIndex;
  LID := AForm.GroupsData.RecNo;
  AForm.CollapseTree.Click;
  AForm.ExpandTree.Click;
  AForm.BoundTree.Repaint;
  Require((LID = AForm.GroupsData.RecNo) and AForm.ManualTree.IsDataValid and
    AForm.BoundTree.IsDataValid, 'Arvores sem deslocar cursor');
  AForm.GalleryTabs.ActiveIndex := AForm.tsInputs.PageIndex;
  Require(Pos('Dois', AForm.Notes.Text) > 0, 'Persistencia da edicao multilinha');
  LBounds := AForm.BoundsRect;
  try
    AForm.Width := AForm.Constraints.MinWidth;
    AForm.Height := AForm.Constraints.MinHeight;
    AForm.GalleryTabs.ActiveIndex := AForm.tsCharts.PageIndex;
    Application.ProcessMessages;
    Require(AForm.viewCharts.VertScrollBar.Range > AForm.viewCharts.ClientHeight,
      'Rolagem na janela reduzida');
    AForm.viewCharts.VertScrollBar.Position := 320;
    Require(AForm.viewCharts.VertScrollBar.Position > 0, 'Acesso a linha do tempo');
    AForm.viewCharts.VertScrollBar.Position := 0;
  finally
    AForm.BoundsRect := LBounds;
    Application.ProcessMessages;
  end;
  ALog.Add('PASS paginacao, cursor da grade, acao de linha, arvores e rolagem');
end;

procedure CheckSelectorCaption(ASelector: TDACSelector; AMode: TDACThemeMode;
  ALog: TStrings);
var
  I, X, Y, LMinWidth: Integer;
  LOverlay: TDACSystemTextOverlay;
  LBitmap: Vcl.Graphics.TBitmap;
  LBackground: TColor;
  LPixel: PCardinal;
  LInk: TRect;
begin
  // Repaint the actual caption alone so the Skia indicator cannot pass the test.
  LOverlay := nil;
  for I := 0 to ASelector.ControlCount - 1 do
    if ASelector.Controls[I] is TDACSystemTextOverlay then
      LOverlay := TDACSystemTextOverlay(ASelector.Controls[I]);
  Require(Assigned(LOverlay), 'Texto nativo de ' + ASelector.Name);
  LBitmap := Vcl.Graphics.TBitmap.Create;
  try
    LBitmap.PixelFormat := pf32bit;
    LBitmap.SetSize(LOverlay.Width, LOverlay.Height);
    LBackground := clWhite;
    if AMode = dtmDark then LBackground := clBlack;
    LBitmap.Canvas.Brush.Color := LBackground;
    LBitmap.Canvas.FillRect(Rect(0, 0, LBitmap.Width, LBitmap.Height));
    LBitmap.Canvas.Font.Name := TDACComponentStyle.FontFamily;
    // Compare with Inter at 14 px, allowing for the unpainted side bearings.
    LBitmap.Canvas.Font.Height := -14;
    LMinWidth := LBitmap.Canvas.TextWidth(ASelector.Caption) - 3;
    LOverlay.Perform(WM_PAINT, LBitmap.Canvas.Handle, 0);
    GdiFlush;
    LInk := Rect(LBitmap.Width, LBitmap.Height, 0, 0);
    for Y := 0 to LBitmap.Height - 1 do
    begin
      LPixel := LBitmap.ScanLine[Y];
      for X := 0 to LBitmap.Width - 1 do
      begin
        if (LPixel^ and $FFFFFF) <> Cardinal(LBackground) then
        begin
          if X < LInk.Left then LInk.Left := X;
          if X >= LInk.Right then LInk.Right := X + 1;
          if Y < LInk.Top then LInk.Top := Y;
          if Y >= LInk.Bottom then LInk.Bottom := Y + 1;
        end;
        Inc(LPixel);
      end;
    end;
    ALog.Add(Format('theme=%d %s ink=%dx%d y=%d..%d minWidth=%d', [Ord(AMode),
      ASelector.Name, LInk.Width, LInk.Height, LInk.Top, LInk.Bottom, LMinWidth]));
    Require((LInk.Width >= LMinWidth) and (LInk.Height >= 10),
      'Legenda pequena em ' + ASelector.Name);
    Require((Abs(LInk.Top + LInk.Bottom - LBitmap.Height) <= 4) and
      (LInk.Top > 0) and (LInk.Bottom < LBitmap.Height), 'Alinhamento de ' + ASelector.Name);
  finally
    LBitmap.Free;
  end;
end;

procedure CheckThemeIsolation(AForm: TForm1; AMode: TDACThemeMode; ALog: TStrings);
var
  LDialog: TConfirmacaoPedido;
  LTokens: TDACControlTokens;
  I, LLabels: Integer;
  LError: TLabel;

  procedure Visit(AParent: TWinControl);
  var
    J: Integer;
    LChild: TControl;
  begin
    for J := 0 to AParent.ControlCount - 1 do
    begin
      LChild := AParent.Controls[J];
      if LChild is TLabel then
      begin
        Require(not (seFont in LChild.StyleElements),
          'Fonte VCL no rotulo de ' + AParent.ClassName);
        Inc(LLabels);
      end;
      if LChild is TWinControl then
      begin
        if Copy(LChild.ClassName, 1, 4) = 'TDAC' then
          Require(LChild.StyleElements = [], 'Estilo VCL em ' + LChild.ClassName);
        Visit(TWinControl(LChild));
      end;
    end;
  end;

begin
  LLabels := 0;
  Visit(AForm);
  LTokens := TDACComponentStyle.Resolve(AMode).Tokens.Controls;
  LDialog := TConfirmacaoPedido.Create(AForm);
  try
    Require(TDACComponentStyle.ResolveForSurface(LDialog.Mensagem,
      dtmInherit).Tokens.Controls.InputText = LTokens.InputText,
      'Tema da janela de confirmacao');
  finally
    LDialog.Free;
  end;

  // A tab refresh must not replace the semantic color of a field label.
  TDACNativeThemeScopeApplicator.Apply(AForm.tsInputs, LTokens);
  LError := nil;
  for I := 0 to AForm.CustomerEmail.ControlCount - 1 do
    if (AForm.CustomerEmail.Controls[I] is TLabel) and
      (TLabel(AForm.CustomerEmail.Controls[I]).Caption = AForm.CustomerEmail.ErrorText) then
      LError := TLabel(AForm.CustomerEmail.Controls[I]);
  Require(Assigned(LError), 'Mensagem de erro do campo');
  Require(LError.Font.Color = TDACComponentColors.ToVclColor(LTokens.FieldDangerText),
    'Cor semantica da mensagem de erro');
  Require(LError.BoundsRect.Bottom <= AForm.CustomerEmail.ClientHeight,
    'Mensagem de erro cortada');
  ALog.Add(Format('PASS theme=%d labels=%d campos, cores e confirmacao',
    [Ord(AMode), LLabels]));
end;

procedure CheckComboText(ACombo: TDACComboBox; AMode: TDACThemeMode; ALog: TStrings);
var
  I, X, Y, LMatches: Integer;
  LLabel: TLabel;
  LBitmap: Vcl.Graphics.TBitmap;
  LPixel: PCardinal;
  LTokens: TDACControlTokens;
  LTarget: Cardinal;
begin
  LLabel := nil;
  for I := 0 to ACombo.ControlCount - 1 do
    if (ACombo.Controls[I] is TLabel) and ACombo.Controls[I].Visible and
      (TLabel(ACombo.Controls[I]).Caption = ACombo.Text) then
      LLabel := TLabel(ACombo.Controls[I]);
  Require(Assigned(LLabel) and (ACombo.Text <> ''), 'Valor fechado do ComboBox');
  LTokens := TDACComponentStyle.Resolve(AMode).Tokens.Controls;
  LTarget := Cardinal(LTokens.InputText) and $FFFFFF;
  Require(ColorToRGB(LLabel.Font.Color) = ColorToRGB(
    TDACComponentColors.ToVclColor(LTokens.InputText)), 'Token do valor: ' + ACombo.Text);
  // Paint just the real label on the input background. The border and arrow
  // must not count as text. Allow 25% blending on thin, antialiased strokes.
  LBitmap := Vcl.Graphics.TBitmap.Create;
  try
    LBitmap.PixelFormat := pf32bit;
    LBitmap.SetSize(LLabel.Width, LLabel.Height);
    LBitmap.Canvas.Brush.Color := TDACComponentColors.ToVclColor(LTokens.InputBackground);
    LBitmap.Canvas.FillRect(Rect(0, 0, LBitmap.Width, LBitmap.Height));
    LLabel.Perform(WM_PAINT, LBitmap.Canvas.Handle, 0);
    GdiFlush;
    LMatches := 0;
    for Y := 0 to LBitmap.Height - 1 do
    begin
      LPixel := LBitmap.ScanLine[Y];
      for X := 0 to LBitmap.Width - 1 do
      begin
        if (Abs(Integer(GetRValue(LPixel^)) - GetRValue(LTarget)) <= 64) and
          (Abs(Integer(GetGValue(LPixel^)) - GetGValue(LTarget)) <= 64) and
          (Abs(Integer(GetBValue(LPixel^)) - GetBValue(LTarget)) <= 64) then
          Inc(LMatches);
        Inc(LPixel);
      end;
    end;
    ALog.Add(Format('combo theme=%d value=%s target=%s pixels=%d',
      [Ord(AMode), ACombo.Text, IntToHex(LTarget, 6), LMatches]));
    Require(LMatches >= 5, 'Cor do valor fechado: ' + ACombo.Text);
    Require(not (seFont in LLabel.StyleElements), 'Estilo de fonte do valor fechado');
  finally
    LBitmap.Free;
  end;
end;

procedure CheckPageSizeText(AForm: TForm1; AMode: TDACThemeMode; ALog: TStrings);
var
  I: Integer;
begin
  for I := 0 to AForm.demoPagination.ControlCount - 1 do
    if AForm.demoPagination.Controls[I] is TDACComboBox then
    begin
      CheckComboText(TDACComboBox(AForm.demoPagination.Controls[I]), AMode, ALog);
      Exit;
    end;
  Require(False, 'Seletor de tamanho da pagina');
end;

procedure CheckGallery(AForm: TForm1; ALog: TStrings);
const
  Registered: array[0..33] of string = (
    'TDACBackdrop', 'TDACBadge', 'TDACButton',
    'TDACButtonEdit', 'TDACCheckBox', 'TDACComboBox',
    'TDACContainer', 'TDACChart', 'TDACDateTimePicker',
    'TDACQuickPeriodPicker', 'TDACTreeView', 'TDACDBTreeView',
    'TDACDBGrid', 'TDACEdit', 'TDACNumericEdit',
    'TDACGridContainer', 'TDACLoading', 'TDACMemo',
    'TDACModalDialog', 'TDACPagination', 'TDACProgress',
    'TDACRadioButton', 'TDACReportViewer', 'TDACScrollContainer',
    'TDACSelector', 'TDACSlider', 'TDACStatusBar',
    'TDACStatusTimelineChart', 'TDACSummaryCard', 'TDACSystemText',
    'TDACTabs', 'TDACToast', 'TDACToggleSwitch',
    'TDACTooltip');
var
  I: Integer;
  LName: string;
  LMode: TDACThemeMode;
  LReport: TDACReportViewer;
  LDeliveryIndex: Integer;
  LWatch: TStopwatch;
  LSeen: TStringList;

  procedure Collect(AOwner: TComponent);
  var
    J: Integer;
    LChild: TComponent;
  begin
    for J := 0 to AOwner.ComponentCount - 1 do
    begin
      LChild := AOwner.Components[J];
      if LSeen.IndexOf(LChild.ClassName) < 0 then LSeen.Add(LChild.ClassName);
      Collect(LChild);
    end;
  end;

begin
  AForm.Show;
  Application.ProcessMessages;
  ALog.Add('VCL style=' + StyleServices.Name);
  Require((AForm.GalleryTabs.ActivePage = AForm.tsOverview) and
    AForm.OverviewSeries.Showing, 'Abertura na visao geral');
  LSeen := TStringList.Create;
  try
    Collect(AForm);
    for LName in Registered do
    begin
      Require(GetClass(LName) <> nil, 'Registro de ' + LName);
      if LName <> 'TDACSelector' then
        Require(LSeen.IndexOf(LName) >= 0, 'Ausente da galeria ' + LName);
    end;
    Require(GetClass('TDACNativeMemo') <> nil, 'Registro do memo nativo');
    ALog.Add('PASS 32 componentes, registro central e memo nativo');
  finally
    LSeen.Free;
  end;
  Require(AForm.demoQuickPeriod.StartDatePicker = AForm.demoPeriodStart, 'Inicio do periodo');
  Require(AForm.demoQuickPeriod.EndDatePicker = AForm.demoPeriodEnd, 'Fim do periodo');
  Require(AForm.FindComponent('demoRadio') is TDACSelector, 'Alias de Selectors');
  Require((AForm.ManualTree.IsDataValid) and (AForm.BoundTree.IsDataValid), 'Arvores');
  for LMode in [dtmLight, dtmDark] do
  begin
    CheckFieldStates(LMode);
    AForm.ApplyTheme(LMode);
    for I := 0 to AForm.GalleryTabs.PageCount - 1 do
    begin
      LWatch := TStopwatch.StartNew;
      AForm.GalleryTabs.ActiveIndex := I;
      AForm.Update;
      Application.ProcessMessages;
      if AForm.GalleryTabs.ActivePage = AForm.tsInputs then
        CheckThemeIsolation(AForm, LMode, ALog);
      if AForm.GalleryTabs.ActivePage = AForm.tsSelections then
      begin
        CheckComboText(AForm.Delivery, LMode, ALog);
        LDeliveryIndex := AForm.Delivery.ItemIndex;
        try
          AForm.Delivery.ItemIndex := 1;
          CheckComboText(AForm.Delivery, LMode, ALog);
        finally
          AForm.Delivery.ItemIndex := LDeliveryIndex;
        end;
        CheckSelectorCaption(AForm.demoCheck, LMode, ALog);
        CheckSelectorCaption(AForm.demoRadio, LMode, ALog);
        CheckSelectorCaption(AForm.demoToggle, LMode, ALog);
      end;
      if AForm.GalleryTabs.ActivePage = AForm.tsOrders then
        CheckPageSizeText(AForm, LMode, ALog);
      if AForm.GalleryTabs.ActivePage = AForm.tsLayout then
      begin
        Require(AForm.ExampleProfile.Showing and (AForm.tabProfile.Height > 0),
          'Conteudo inicial da aba Perfil');
        ALog.Add(Format('tabs index=%d size=%dx%d showing=%s field=%s', [
          AForm.ExampleTabs.ActiveIndex, AForm.tabProfile.Width, AForm.tabProfile.Height,
          BoolToStr(AForm.tabProfile.Showing, True), BoolToStr(AForm.ExampleProfile.Showing, True)]));
      end;
      if AForm.GalleryTabs.ActivePage = AForm.tsCharts then
        Require(AForm.demoBarChart.GeometryJSON <> '', 'Geometria do grafico');
      Require(AForm.GalleryTabs.ActiveIndex = I, 'Navegacao da galeria');
      ALog.Add(Format('theme=%d page=%s elapsed_ms=%d', [Ord(LMode),
        AForm.GalleryTabs.Pages[I].Name, LWatch.ElapsedMilliseconds]));
      if FindCmdLineSwitch('capturar') then
        CapturePage(AForm, AForm.GalleryTabs.Pages[I].Name + '-' + IntToStr(Ord(LMode)));
    end;
  end;
  Require(StyleServices.IsSystemStyle, 'O Demo deve usar o estilo do sistema');
  // If only the resource name changes, the type will still exist.
  Require((FindResource(HInstance, 'WINDOWS', 'VCLSTYLE') = 0) and
    (GetLastError = ERROR_RESOURCE_TYPE_NOT_FOUND),
    'Recurso de estilo VCL ainda incorporado');
  ALog.Add('PASS estilo do sistema e cores nativas de selecao');
  Require((AForm.FindComponent('demoBarChart') as TDACChart).Engine.Marks.Count > 0, 'Marcas do grafico');
  LReport := AForm.FindComponent('demoReportViewer') as TDACReportViewer;
  LReport.PageCount := 2;
  LReport.PageIndex := 4;
  LReport.ZoomPercent := 500;
  Require((LReport.PageIndex = 2) and (LReport.ZoomPercent = 400), 'Limites superiores');
  LReport.PageCount := 1;
  LReport.ZoomPercent := 0;
  Require((LReport.PageIndex = 1) and (LReport.ZoomPercent = 10), 'Limites inferiores');
end;

procedure CheckResources(AForm: TForm1; ALog: TStrings);
var
  I, J: Integer;
  LGdi, LUser: Integer;
  LWatch: TStopwatch;
begin
  // Start and end each sample on the same page, after warming every handle.
  for J := 0 to AForm.GalleryTabs.PageCount - 1 do
  begin
    AForm.GalleryTabs.ActiveIndex := J;
    AForm.Update;
    Application.ProcessMessages;
  end;
  LGdi := GetGuiResources(GetCurrentProcess, 0);
  LUser := GetGuiResources(GetCurrentProcess, 1);
  for I := 1 to 3 do
  begin
    LWatch := TStopwatch.StartNew;
    for J := 0 to AForm.GalleryTabs.PageCount - 1 do
    begin
      AForm.GalleryTabs.ActiveIndex := J;
      AForm.Update;
      Application.ProcessMessages;
    end;
    ALog.Add(Format('cycle=%d ms=%d gdi_delta=%d user_delta=%d', [I,
      LWatch.ElapsedMilliseconds, Integer(GetGuiResources(GetCurrentProcess, 0)) - LGdi,
      Integer(GetGuiResources(GetCurrentProcess, 1)) - LUser]));
  end;
end;

procedure ValidarGaleria(AForm: TForm1);
var
  LLog: TStringList;
begin
  LLog := TStringList.Create;
  try
    try
      CheckDetachedTabs(LLog);
      CheckDesignerDFM(AForm, LLog);
      CheckGallery(AForm, LLog);
      if not FindCmdLineSwitch('janela-sistema') and not FindCmdLineSwitch('janela-nativa') then
        ValidateWindows(AForm, LLog, EvidenceDirectory);
      CheckInteractions(AForm, LLog);
      CheckChartRecovery(AForm.demoBarChart);
      CheckTextAndCharts;
      LLog.Add('PASS reentrada, texto, recuperacao do grafico e quatro IDACChartPainter');
      CheckStreaming;
      LLog.Add('PASS persistencia');
      CheckPixels(LLog);
      CheckResources(AForm, LLog);
      LLog.Add('PASS Demo');
    except
      on E: Exception do
      begin
        LLog.Add('FAIL ' + E.ClassName + ' ' + E.Message);
        ExitCode := 1;
      end;
    end;
    LLog.SaveToFile(TPath.Combine(EvidenceDirectory,
      'ValidacaoSkia.log'), TEncoding.UTF8);
  finally
    LLog.Free;
  end;
end;

end.
