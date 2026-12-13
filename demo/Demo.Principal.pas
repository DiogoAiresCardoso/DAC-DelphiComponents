unit Demo.Principal;

interface

uses
  Data.DB,
  Datasnap.DBClient,
  System.Classes,
  Winapi.Messages,
  Vcl.ComCtrls,
  Vcl.Controls,
  Vcl.Forms,
  DAC.Components.WindowManager,
  DAC.Components.Controls.Backdrop,
  DAC.Components.Controls.Badges,
  DAC.Components.Controls.Button,
  DAC.Components.Controls.ButtonEdit,
  DAC.Components.Controls.Charts,
  DAC.Components.Controls.ComboBox,
  DAC.Components.Controls.Container,
  DAC.Components.Controls.DateTimePicker,
  DAC.Components.Controls.DBGrid,
  DAC.Components.Controls.DBGrid.Action,
  DAC.Components.Controls.DBGrid.ActionTypes,
  DAC.Components.Controls.DBGrid.Column,
  DAC.Components.Controls.DBTreeView,
  DAC.Components.Controls.Edit,
  DAC.Components.Controls.Feedback,
  DAC.Components.Controls.GridContainer,
  DAC.Components.Controls.Loading,
  DAC.Components.Controls.Memo,
  DAC.Components.Controls.NumericEdit,
  DAC.Components.Controls.Pagination,
  DAC.Components.Controls.Progress,
  DAC.Components.Controls.QuickPeriodPicker,
  DAC.Components.Controls.Register,
  DAC.Components.Controls.ReportViewer,
  DAC.Components.Controls.ScrollContainer,
  DAC.Components.Controls.Selectors,
  DAC.Components.Controls.StatusBar,
  DAC.Components.Controls.StatusTimelineChart,
  DAC.Components.Controls.SummaryCard,
  DAC.Components.Controls.SystemText,
  DAC.Components.Controls.Tabs,
  DAC.Components.Controls.TreeView,
  DAC.Components.DesignSystem.Theme;

type
  TForm1 = class(TForm)
    TopBar: TDACContainer;
    Brand: TDACSystemText;
    BrandTitle: TDACSystemText;
    BrandDetail: TDACSystemText;
    ThemeButton: TDACButton;
    StatusBar: TDACStatusBar;
    GalleryTabs: TDACTabs;
    tsOverview: TTabSheet;
    viewOverview: TDACScrollContainer;
    headingOverview: TDACSystemText;
    subtitleOverview: TDACSystemText;
    OpenOrders: TDACButton;
    OverviewCards: TDACGridContainer;
    OrderCount: TDACSummaryCard;
    Revenue: TDACSummaryCard;
    Ticket: TDACSummaryCard;
    OverviewChart: TDACContainer;
    OrdersLabel: TDACSystemText;
    OrdersNote: TDACSystemText;
    OverviewSeries: TDACChart;
    OverviewSummary: TDACContainer;
    DeliveryTitle: TDACSystemText;
    DeliveryChart: TDACChart;
    DeliveredBadge: TDACBadge;
    RouteBadge: TDACBadge;
    PendingBadge: TDACBadge;
    Percent0: TDACSystemText;
    Percent1: TDACSystemText;
    Percent2: TDACSystemText;
    tsButtons: TTabSheet;
    viewButtons: TDACScrollContainer;
    headingButtons: TDACSystemText;
    subtitleButtons: TDACSystemText;
    ButtonVariants: TDACContainer;
    VariantHeading: TDACSystemText;
    btnKindPrimary: TDACButton;
    btnKindSecondary: TDACButton;
    btnKindGhost: TDACButton;
    btnKindWarning: TDACButton;
    btnKindDanger: TDACButton;
    btnKindTransparent: TDACButton;
    btnLoading: TDACButton;
    btnDisabled: TDACButton;
    ButtonIcons: TDACContainer;
    IconHeading: TDACSystemText;
    IconAdd: TDACButton;
    IconSearch: TDACButton;
    IconCopy: TDACButton;
    IconSave: TDACButton;
    IconFilter: TDACButton;
    IconRefresh: TDACButton;
    IconDownload: TDACButton;
    IconUpload: TDACButton;
    IconPrint: TDACButton;
    IconMoreVertical: TDACButton;
    sizeSmall: TDACButton;
    sizeMedium: TDACButton;
    sizeLarge: TDACButton;
    SplitMain: TDACButton;
    SplitMenu: TDACButton;
    tsInputs: TTabSheet;
    viewInputs: TDACScrollContainer;
    headingInputs: TDACSystemText;
    subtitleInputs: TDACSystemText;
    InputPanel: TDACContainer;
    EditHeading: TDACSystemText;
    Customer: TDACEdit;
    CustomerDoc: TDACEdit;
    Password: TDACEdit;
    CustomerSearch: TDACEdit;
    CustomerEmail: TDACEdit;
    CustomerCode: TDACButtonEdit;
    Price: TDACNumericEdit;
    Weight: TDACNumericEdit;
    Locked: TDACEdit;
    Notes: TDACMemo;
    tsSelections: TTabSheet;
    viewSelections: TDACScrollContainer;
    headingSelections: TDACSystemText;
    subtitleSelections: TDACSystemText;
    RangePanel: TDACContainer;
    PeriodHeading: TDACSystemText;
    demoPeriodStart: TDACDateTimePicker;
    demoPeriodEnd: TDACDateTimePicker;
    demoQuickPeriod: TDACQuickPeriodPicker;
    DeliveryTime: TDACDateTimePicker;
    SelectionsPanel: TDACContainer;
    OptionsHeading: TDACSystemText;
    Delivery: TDACComboBox;
    demoCheck: TDACCheckBox;
    demoRadio: TDACRadioButton;
    demoToggle: TDACToggleSwitch;
    DiscountLabel: TDACSystemText;
    demoSlider: TDACSlider;
    tsLayout: TTabSheet;
    viewLayout: TDACScrollContainer;
    headingLayout: TDACSystemText;
    subtitleLayout: TDACSystemText;
    SectionExample: TDACContainer;
    OrgName: TDACEdit;
    OrgCity: TDACEdit;
    ExampleTabs: TDACTabs;
    tabProfile: TTabSheet;
    ExampleProfile: TDACEdit;
    tabAccess: TTabSheet;
    ExampleAccess: TDACEdit;
    tabActivity: TTabSheet;
    ExampleActivity: TDACEdit;
    tsIndicators: TTabSheet;
    viewIndicators: TDACScrollContainer;
    headingIndicators: TDACSystemText;
    subtitleIndicators: TDACSystemText;
    ProgressPanel: TDACContainer;
    ProgressHeading: TDACSystemText;
    progressSlider: TDACSlider;
    demoProgress: TDACProgress;
    demoCircularProgress: TDACProgress;
    Chips: TDACContainer;
    ChipHeading: TDACSystemText;
    Badge0: TDACBadge;
    Badge1: TDACBadge;
    Badge2: TDACBadge;
    Badge3: TDACBadge;
    RestoreBadge: TDACButton;
    LoadingPanel: TDACContainer;
    LoadingHeading: TDACSystemText;
    LoadingSpinner: TDACLoading;
    LoadingDots: TDACLoading;
    LoadingSkeleton: TDACLoading;
    Animate: TDACToggleSwitch;
    tsFeedback: TTabSheet;
    viewFeedback: TDACScrollContainer;
    headingFeedback: TDACSystemText;
    subtitleFeedback: TDACSystemText;
    Messages: TDACContainer;
    MessagesHeading: TDACSystemText;
    demoToast: TDACToast;
    demoModal: TDACModalDialog;
    TipTarget: TDACButton;
    demoTooltip: TDACTooltip;
    OpenModal: TDACButton;
    tsOrders: TTabSheet;
    viewOrders: TDACScrollContainer;
    headingOrders: TDACSystemText;
    subtitleOrders: TDACSystemText;
    demoDBGrid: TDACDBGrid;
    demoPagination: TDACPagination;
    tsTrees: TTabSheet;
    viewTrees: TDACScrollContainer;
    headingTrees: TDACSystemText;
    subtitleTrees: TDACSystemText;
    ManualHeading: TDACSystemText;
    DataHeading: TDACSystemText;
    ManualTree: TDACTreeView;
    BoundTree: TDACDBTreeView;
    ExpandTree: TDACButton;
    CollapseTree: TDACButton;
    tsCharts: TTabSheet;
    viewCharts: TDACScrollContainer;
    headingCharts: TDACSystemText;
    subtitleCharts: TDACSystemText;
    ChartPanel0: TDACContainer;
    ChartCaption0: TDACSystemText;
    demoBarChart: TDACChart;
    ChartPanel1: TDACContainer;
    ChartCaption1: TDACSystemText;
    demoLineChart: TDACChart;
    ChartPanel2: TDACContainer;
    ChartCaption2: TDACSystemText;
    demoAreaChart: TDACChart;
    ChartPanel3: TDACContainer;
    ChartCaption3: TDACSystemText;
    demoDoughnutChart: TDACChart;
    demoStatusTimeline: TDACStatusTimelineChart;
    tsReport: TTabSheet;
    viewReport: TDACScrollContainer;
    headingReport: TDACSystemText;
    subtitleReport: TDACSystemText;
    demoReportViewer: TDACReportViewer;
    PrevPage: TDACButton;
    NextPage: TDACButton;
    ZoomOut: TDACButton;
    ZoomIn: TDACButton;
    Backdrop: TDACBackdrop;
    OrdersData: TClientDataSet;
    OrdersSource: TDataSource;
    GroupsData: TClientDataSet;
    GroupsSource: TDataSource;
    procedure FormCreate(Sender: TObject);
    procedure PageChanged(Sender: TObject);
    procedure ThemeClick(Sender: TObject);
    procedure ActionClick(Sender: TObject);
    procedure OpenOrdersClick(Sender: TObject);
    procedure LookupClick(Sender: TObject);
    procedure SliderChange(Sender: TObject);
    procedure BadgeClose(Sender: TObject);
    procedure RestoreClick(Sender: TObject);
    procedure AnimationChange(Sender: TObject);
    procedure TipClick(Sender: TObject);
    procedure BackdropClick(Sender: TObject);
    procedure PageSizeChanged(Sender: TObject);
    procedure OrderAction(Sender: TObject; AColumn: TDACDBGridColumn;
      AAction: TDACDBGridAction; const AContext: TDACDBGridActionContext);
    procedure TreeClick(Sender: TObject);
    procedure ReportClick(Sender: TObject);
  private
    FUpdatingPage: Boolean;
  public
    procedure ApplyTheme(AMode: TDACThemeMode);
    function IsShortCut(var Message: TWMKey): Boolean; override;
    procedure ConfigureGalleryTitle;
  end;

function GalleryBranding: TDACWindowBranding;

var
  Form1: TForm1;

implementation

uses
  System.JSON,
  Winapi.Windows,
  DAC.Components.TitleBarLayout,
  System.Math,
  System.SysUtils,
  System.UITypes,
  System.Variants,
  Demo.Confirmacao,
  DAC.Components.Charts.Options,
  DAC.Components.DesignSystem.ControlTokens,
  DAC.Components.DesignSystem.ComponentStyle,
  DAC.Components.DesignSystem.IconAssets,
  DAC.Components.DesignSystem.ColorTokens,
  Demo.Dados;

{$R *.dfm}

function GalleryBranding: TDACWindowBranding;
begin
  // Original DAC wordmark in a 50 x 16 view box. The application owns
  // its brand and the theme command. The renderer provides the tint.
  Result.LogoWidth := 50;
  Result.LogoSvg := '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 50 16">' +
    '<path fill="currentColor" fill-rule="evenodd" d="' +
    'M0 .5H6.4C17.9 .5 17.9 15.5 6.4 15.5H0Z' +
    'M4 4V12H6.3C12.3 12 12.3 4 6.3 4Z ' +
    'M14 15.5L20.7 .5H25L31.7 15.5H27.3L26.1 12.5H19.4L18.2 15.5Z' +
    'M20.7 9.3H24.8L22.75 4.3Z ' +
    'M48.5 3.3L45.7 5.8C43.1 1.9 36.8 3.2 36.8 8' +
    'C36.8 12.8 43.1 14.1 45.7 10.2L48.5 12.7' +
    'C44.1 18.9 32.5 16.2 32.5 8C32.5 -.2 44.1 -2.9 48.5 3.3Z"/></svg>';
  Result.ToggleTheme :=
    procedure
    begin
      if Assigned(Form1) then Form1.ThemeClick(Form1);
    end;
end;

procedure TForm1.ConfigureGalleryTitle;
var
  Info: TDACWindowInfo;
begin
  if TDACWindowManager.TryGetInfo(Self, Info) and (Info.Mode = dwmSkia) and
    not Info.LogoRect.IsEmpty and not Info.Buttons[tbaTheme].IsEmpty then
  begin
    Caption := BrandTitle.Text;
    TopBar.Visible := False;
  end;
end;

function TForm1.IsShortCut(var Message: TWMKey): Boolean;
begin
  if (Message.CharCode = Ord('T')) and (GetKeyState(VK_CONTROL) < 0) and
    (GetKeyState(VK_SHIFT) < 0) and (GetKeyState(VK_MENU) >= 0) then
  begin
    ThemeClick(Self);
    Exit(True);
  end;
  Result := inherited IsShortCut(Message);
end;

procedure TForm1.FormCreate(Sender: TObject);
begin
  demoPeriodStart.DateTime := Date - 6;
  demoPeriodEnd.DateTime := Date;
  CarregarCategorias(GroupsData, ManualTree);
  BoundTree.ExpandAll;
  PageSizeChanged(nil);
  PageChanged(nil);
  ApplyTheme(TDACThemeManager.ApplicationMode);
  if Width > Screen.WorkAreaWidth then Width := Screen.WorkAreaWidth;
  if Height > Screen.WorkAreaHeight then Height := Screen.WorkAreaHeight;
end;

procedure TForm1.PageChanged(Sender: TObject);
begin
  if Assigned(StatusBar) and Assigned(GalleryTabs.ActivePage) then
    StatusBar.LeftText := 'Galeria   /   ' + GalleryTabs.ActivePage.Caption;
end;

procedure TForm1.ApplyTheme(AMode: TDACThemeMode);
var
  LTokens: TDACControlTokens;

  function HexColor(AColor: TAlphaColor): string;
  begin
    Result := '#' + IntToHex(Cardinal(AColor) and $FFFFFF, 6);
  end;

  procedure ThemeAxis(AAxis: TJSONObject);
  begin
    if AAxis = nil then Exit;
    CSet(AAxis, 'axisLabel', TJSONObject.Create.AddPair('color', HexColor(LTokens.InputText)));
    CSet(AAxis, 'splitLine', TJSONObject.Create.AddPair('lineStyle',
      TJSONObject.Create.AddPair('color', HexColor(LTokens.InputBorder))));
  end;

  procedure ThemeChart(AChart: TDACChart);
  var
    LOptions: TJSONObject;
  begin
    LOptions := TJSONObject.ParseJSONValue(AChart.SaveJSON) as TJSONObject;
    try
      CSet(LOptions, 'backgroundColor', TJSONString.Create(
        HexColor((AChart.Parent as TDACContainer).ResolvedBackgroundColor)));
      if (AChart = DeliveryChart) or (AChart = demoDoughnutChart) then
        CSet(LOptions, 'color', TJSONArray.Create.Add(HexColor(LTokens.Success))
          .Add(HexColor(LTokens.ProgressWarning)).Add(HexColor(LTokens.ProgressDanger)));
      ThemeAxis(CJ(LOptions, 'xAxis') as TJSONObject);
      ThemeAxis(CJ(LOptions, 'yAxis') as TJSONObject);
      AChart.LoadJSON(LOptions.ToJSON);
    finally
      LOptions.Free;
    end;
  end;

begin
  LTokens := TDACComponentStyle.Resolve(AMode).Tokens.Controls;
  Color := TDACComponentColors.ToVclColor(TDACComponentStyle.Resolve(AMode).
    Tokens.Controls.ScrollContainerViewportBackground);
  TopBar.ThemeMode := AMode;
  GalleryTabs.ThemeMode := AMode;
  StatusBar.ThemeMode := AMode;
  TDACThemeManager.SetApplicationMode(AMode);
  TDACThemeManager.RefreshTree(Self);
  ThemeChart(OverviewSeries);
  ThemeChart(DeliveryChart);
  ThemeChart(demoBarChart);
  ThemeChart(demoLineChart);
  ThemeChart(demoAreaChart);
  ThemeChart(demoDoughnutChart);
  ThemeButton.ShowIcon := True;
  if AMode = dtmLight then
  begin
    ThemeButton.IconKind := mikThemeMoon;
    ThemeButton.Caption := 'Tema escuro';
  end
  else
  begin
    ThemeButton.IconKind := mikThemeSun;
    ThemeButton.Caption := 'Tema claro';
  end;
end;

procedure TForm1.ThemeClick(Sender: TObject);
begin
  if TDACThemeManager.ApplicationMode = dtmLight then
    ApplyTheme(dtmDark)
  else
    ApplyTheme(dtmLight);
end;

procedure TForm1.ActionClick(Sender: TObject);
var
  LTitle: string;
begin
  LTitle := TDACButton(Sender).Caption;
  if LTitle = '' then LTitle := TDACButton(Sender).Hint;
  StatusBar.LeftText := 'Ação demonstrada   /   ' + LTitle;
end;

procedure TForm1.OpenOrdersClick(Sender: TObject);
begin
  GalleryTabs.ActiveIndex := tsOrders.PageIndex;
  PageChanged(nil);
end;

procedure TForm1.LookupClick(Sender: TObject);
begin
  CustomerCode.Text := '1001';
  Customer.Text := 'Ana Martins';
  StatusBar.LeftText := 'Cliente localizado   /   Ana Martins';
end;

procedure TForm1.SliderChange(Sender: TObject);
begin
  if csLoading in ComponentState then Exit;
  if Sender = progressSlider then
  begin
    demoProgress.Value := progressSlider.Value;
    demoCircularProgress.Value := progressSlider.Value;
  end;
  StatusBar.LeftText := Format('Valor selecionado   /   %d%%', [TDACSlider(Sender).Value]);
end;

procedure TForm1.BadgeClose(Sender: TObject);
begin
  Badge3.Visible := False;
end;

procedure TForm1.RestoreClick(Sender: TObject);
begin
  Badge3.Visible := True;
end;

procedure TForm1.AnimationChange(Sender: TObject);
begin
  if csLoading in ComponentState then Exit;
  LoadingSpinner.Active := Animate.Checked;
  LoadingDots.Active := Animate.Checked;
  LoadingSkeleton.Active := Animate.Checked;
end;

procedure TForm1.TipClick(Sender: TObject);
begin
  demoTooltip.ShowForTarget;
end;

procedure TForm1.BackdropClick(Sender: TObject);
var
  LDialog: TConfirmacaoPedido;
begin
  LDialog := TConfirmacaoPedido.Create(Self);
  try
    if Backdrop.ShowModalWithBackdrop(LDialog, Backdrop.CreateRequest(Self, Self)) = mrOk then
      demoToast.MessageText := 'Pedido enviado para separação.'
    else
      demoToast.MessageText := 'O pedido permanece em revisão.';
  finally
    LDialog.Free;
  end;
end;

procedure TForm1.PageSizeChanged(Sender: TObject);
var
  LSize: Integer;
begin
  if FUpdatingPage or (csLoading in ComponentState) then Exit;
  FUpdatingPage := True;
  try
    LSize := Max(1, demoPagination.PageSize);
    demoPagination.PageCount := (TotalPedidos + LSize - 1) div LSize;
    CarregarPedidos(OrdersData, demoPagination.PageIndex, LSize);
    StatusBar.LeftText := Format('Pedidos   /   Página %d de %d',
      [demoPagination.PageIndex, demoPagination.PageCount]);
  finally
    FUpdatingPage := False;
  end;
end;

procedure TForm1.OrderAction(Sender: TObject; AColumn: TDACDBGridColumn;
  AAction: TDACDBGridAction; const AContext: TDACDBGridActionContext);
begin
  if AAction.ActionId <> 'ver' then Exit;
  StatusBar.LeftText := 'Pedido ' + VarToStr(AContext.ValueOf('ID')) + '   /   ' +
    VarToStr(AContext.ValueOf('NOME')) + '   /   ' + VarToStr(AContext.ValueOf('SITUACAO'));
end;

procedure TForm1.TreeClick(Sender: TObject);
begin
  if Sender = ExpandTree then
  begin
    ManualTree.ExpandAll;
    BoundTree.ExpandAll;
  end
  else
  begin
    ManualTree.CollapseAll;
    BoundTree.CollapseAll;
  end;
end;

procedure TForm1.ReportClick(Sender: TObject);
begin
  if Sender = PrevPage then demoReportViewer.PageIndex := demoReportViewer.PageIndex - 1;
  if Sender = NextPage then demoReportViewer.PageIndex := demoReportViewer.PageIndex + 1;
  if Sender = ZoomIn then demoReportViewer.ZoomPercent := demoReportViewer.ZoomPercent + 10;
  if Sender = ZoomOut then demoReportViewer.ZoomPercent := demoReportViewer.ZoomPercent - 10;
end;

end.
