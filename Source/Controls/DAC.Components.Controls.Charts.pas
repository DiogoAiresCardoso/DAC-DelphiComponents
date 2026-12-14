unit DAC.Components.Controls.Charts;

interface

uses System.Classes, System.SysUtils, System.Types, System.JSON,
  System.Generics.Collections, System.Diagnostics, Data.DB,
  Winapi.Windows, Winapi.Messages, Vcl.Controls, Vcl.Graphics,
  DAC.Components.Charts.Options, DAC.Components.Charts.Types, DAC.Components.Charts.Engine,
  DAC.Components.Charts.Surface;

type
  EDACChartDataError = class(Exception);
  TDACChartDataSetAdapter = class
  public
    function Supports(const ADataSet: TDataSet): Boolean; virtual; abstract;
    function CreateReadCursor(const ADataSet: TDataSet): TDataSet; virtual; abstract;
  end;
  TDACChart = class;
  TDACChartDataLink = class(TDataLink)
  private
    FChart: TDACChart;
  protected
    procedure ActiveChanged; override;
    procedure DataSetChanged; override;
    procedure RecordChanged(Field: TField); override;
  public
    constructor Create(AChart: TDACChart);
  end;
  TDACChartPointEvent = procedure(Sender: TObject; const SeriesIndex,
    PointIndex: Integer; const Category: string; const Value: Double) of object;
  TDACChartDataErrorEvent = procedure(Sender: TObject; const Error: Exception) of object;
  TDACChart = class(TCustomControl)
  private
    FOptions: TDACChartOptions;
    FEngine: TDACChartEngine;
    FFront,FBack: TDACChartSurface;
    FDataLink: TDACChartDataLink;
    FDataSource: TDataSource;
    FDataCache: TJSONArray;
    FDirty,FDataDirty,FConfigured,FPosted,FRunning: Boolean;
    FMouse: TPointF;
    FEffectiveDpi: Integer;
    FStart: Int64;
    FDuration: Double;
    FShowAt,FHideAt: UInt64;
    FMarkGeneration, FKeyboardMark: Integer;
    FLastHit: Integer;
    FFrames,FReads,FAllocations: Integer;
    FPresenting: Boolean;
    FLastFrameMs: Double;
    FFrameTimes: TList<Double>;
    FCaptureDirectory: string;
    FCaptureScreenFrames: Boolean;
    FOnPointHover,FOnPointClick: TDACChartPointEvent;
    FOnDataError: TDACChartDataErrorEvent;
    FOnFormat: TDACChartFormatEvent;
    procedure CapturePresentedFrame;
    procedure OptionsChanged(Sender: TObject);
    procedure SetOptions(V: TDACChartOptions);
    procedure SetDataSource(V: TDataSource);
    procedure ReadData;
    procedure Configure;
    procedure RenderFrame(const FixedProgress: Double = -1);
    procedure NotifyFormat(Sender: TObject; const S,P: Integer;
      const Name: string; const Value: Double; var Text: string);
    procedure WMEraseBkgnd(var M: TWMEraseBkgnd); message WM_ERASEBKGND;
    procedure WMTimer(var M: TWMTimer); message WM_TIMER;
    procedure WMDpiChanged(var M: TMessage); message WM_DPICHANGED;
    procedure WMRefresh(var M: TMessage); message WM_APP+$461;
    procedure CMMouseLeave(var M: TMessage); message CM_MOUSELEAVE;
  protected
    procedure WndProc(var Message: TMessage); override;
    procedure Paint; override;
    procedure Resize; override;
    procedure CreateWnd; override;
    procedure DestroyWnd; override;
    procedure Loaded; override;
    procedure MouseMove(Shift: TShiftState; X,Y: Integer); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X,Y: Integer); override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure BeginUpdate;
    procedure EndUpdate;
    procedure LoadJSON(const JSON: string);
    function SaveJSON: string;
    procedure RequeryData;
    procedure Replay;
    procedure Stop;
    procedure CapturePNG(const FileName: string; Progress: Double = 1);
    procedure CaptureWindowPNG(const FileName: string);
    function CaptureScreenPNG(const FileName: string): Boolean;
    function GeometryJSON: string;
    function MetricsJSON: string;
    property EffectiveDpi: Integer read FEffectiveDpi;
    property Engine: TDACChartEngine read FEngine;
    property CaptureDirectory: string read FCaptureDirectory write FCaptureDirectory;
    property CaptureScreenFrames: Boolean read FCaptureScreenFrames write FCaptureScreenFrames;
    property AnimationRunning: Boolean read FRunning;
  published
    property Align;
    property Anchors;
    property Constraints;
    property Enabled;
    property Visible;
    property TabOrder;
    property TabStop default True;
    property Options: TDACChartOptions read FOptions write SetOptions;
    property DataSource: TDataSource read FDataSource write SetDataSource;
    property OnClick;
    property OnPointHover: TDACChartPointEvent read FOnPointHover write FOnPointHover;
    property OnPointClick: TDACChartPointEvent read FOnPointClick write FOnPointClick;
    property OnFormat: TDACChartFormatEvent read FOnFormat write FOnFormat;
    property OnDataError: TDACChartDataErrorEvent read FOnDataError write FOnDataError;
  end;

procedure RegisterDACChartDataSetAdapter(const Adapter: TDACChartDataSetAdapter);
procedure UnregisterDACChartDataSetAdapter(const Adapter: TDACChartDataSetAdapter);

implementation

uses
  DAC.Components.Accessibility.Model, DAC.Components.UIA.Host, System.Math, System.DateUtils, System.IOUtils, Vcl.Imaging.pngimage;

var Adapters: TList<TDACChartDataSetAdapter>;
const ChartTimer = $DACA;

procedure RegisterDACChartDataSetAdapter(const Adapter: TDACChartDataSetAdapter);
begin if Adapters.IndexOf(Adapter)<0 then Adapters.Add(Adapter); end;
procedure UnregisterDACChartDataSetAdapter(const Adapter: TDACChartDataSetAdapter);
begin Adapters.Remove(Adapter); end;
constructor TDACChartDataLink.Create(AChart: TDACChart);
begin inherited Create; FChart:=AChart; VisualControl:=False; end;
procedure TDACChartDataLink.ActiveChanged;
begin FChart.RequeryData; end;
procedure TDACChartDataLink.DataSetChanged;
begin FChart.RequeryData; end;
procedure TDACChartDataLink.RecordChanged(Field: TField);
begin FChart.RequeryData; end;
constructor TDACChart.Create(AOwner: TComponent);
begin
  inherited;
  StyleElements := [];
  TStopwatch.Create;
  ControlStyle:=ControlStyle+[csOpaque]; DoubleBuffered:=False;
  Width:=720; Height:=420; TabStop:=True;
  FEffectiveDpi:=96; FMouse:=PointF(-1,-1);
  FKeyboardMark := -1;
  FLastHit:=-1;
  FFront:=TDACChartSurface.Create; FBack:=TDACChartSurface.Create;
  FFrameTimes:=TList<Double>.Create;
  FOptions:=TDACChartOptions.Create; FOptions.OnChange:=OptionsChanged;
  FEngine:=TDACChartEngine.Create; FEngine.OnFormat:=NotifyFormat;
  FDataLink:=TDACChartDataLink.Create(Self);
  FDirty:=True;
end;
destructor TDACChart.Destroy;
begin
  if HandleAllocated then KillTimer(Handle,ChartTimer);
  FOptions.OnChange:=nil; FDataLink.Free; FDataCache.Free;
  FEngine.Free; FOptions.Free; FFront.Free; FBack.Free; FFrameTimes.Free;
  inherited;
end;
procedure TDACChart.SetOptions(V: TDACChartOptions);
begin FOptions.Assign(V); end;
procedure TDACChart.BeginUpdate;
begin FOptions.BeginUpdate; end;
procedure TDACChart.EndUpdate;
begin FOptions.EndUpdate; end;
procedure TDACChart.LoadJSON(const JSON: string);
var Probe: TDACChartEngine;
begin
  { Validate data/encodes before committing the persistent option model. }
  Probe:=TDACChartEngine.Create;
  try Probe.Configure(JSON); finally Probe.Free; end;
  FOptions.JSON:=JSON;
end;
function TDACChart.SaveJSON: string;
begin Result:=FOptions.JSON; end;
procedure TDACChart.OptionsChanged(Sender: TObject);
begin
  DacUIAChanged(Self);
  FConfigured:=False; FDirty:=True;
  if HandleAllocated and not FPosted then begin FPosted:=True; PostMessage(Handle,WM_APP+$461,0,0); end;
end;
procedure TDACChart.SetDataSource(V: TDataSource);
begin
  if FDataSource=V then Exit;
  if FDataSource<>nil then FDataSource.RemoveFreeNotification(Self);
  FDataSource:=V; FDataLink.DataSource:=V;
  if V<>nil then V.FreeNotification(Self);
  RequeryData;
end;
procedure TDACChart.RequeryData;
begin FDataDirty:=True; OptionsChanged(Self); end;
procedure TDACChart.ReadData;
var A: TDACChartDataSetAdapter; Cursor: TDataSet; Row: TJSONObject;
  Rows: TJSONArray; Field: TField; V: TJSONValue;
begin
  Cursor:=nil; Rows:=TJSONArray.Create;
  try
    if (FDataSource<>nil) and (FDataSource.DataSet<>nil) and FDataSource.DataSet.Active then begin
      for A in Adapters do if A.Supports(FDataSource.DataSet) then begin Cursor:=A.CreateReadCursor(FDataSource.DataSet); Break; end;
      if Cursor=nil then raise EDACChartDataError.Create('DataSource sem adapter independente registrado');
      Cursor.First;
      while not Cursor.Eof do begin
        Row:=TJSONObject.Create; Rows.AddElement(Row);
        for Field in Cursor.Fields do begin
          if Field.IsNull then V:=TJSONNull.Create
          else case Field.DataType of
            ftSmallint,ftInteger,ftWord,ftLargeint,ftAutoInc,ftFloat,ftCurrency,ftBCD,ftFMTBcd:
              V:=TJSONNumber.Create(Field.AsFloat);
            ftDate,ftDateTime,ftTimeStamp: V:=TJSONNumber.Create(DateTimeToUnix(Field.AsDateTime,True)*1000);
            ftBoolean: V:=TJSONBool.Create(Field.AsBoolean);
          else V:=TJSONString.Create(Field.AsString); end;
          Row.AddPair(Field.FieldName,V);
        end;
        Cursor.Next;
      end;
    end;
    FDataCache.Free; FDataCache:=Rows; Rows:=nil; FDataDirty:=False; Inc(FReads);
  finally Cursor.Free; Rows.Free; end;
end;
procedure TDACChart.Configure;
var O,D: TJSONObject; V: TJSONValue;
begin
  if FDataDirty then ReadData;
  O:=FOptions.Clone;
  try
    if FDataSource<>nil then begin
      D:=TJSONObject(CJ(O,'dataset'));
      if D=nil then begin D:=TJSONObject.Create; O.AddPair('dataset',D); end;
      if FDataCache<>nil then CSet(D,'source',TJSONValue(FDataCache.Clone));
    end;
    FEngine.Configure(O.ToJSON); FConfigured:=True;
    Inc(FMarkGeneration);
    FKeyboardMark := -1;
    V:=CJ(O,'animation');
    FRunning:=(TDACChartTypes.Switch(V,'animation') in [dcswDefault,dcswAuto,dcswTrue]) and not (csDesigning in ComponentState) and HandleAllocated;
    if FEngine.DataCount>CN(CJ(O,'animationThreshold'),2000) then FRunning:=False;
    FDuration:=CN(CJ(O,'animationDurationUpdate'),500);
    if FFrames=0 then FDuration:=CN(CJ(O,'animationDuration'),1000);
    FStart:=TStopwatch.GetTimeStamp;
    if FDuration<=0 then FRunning:=False;
    if FRunning then SetTimer(Handle,ChartTimer,33,nil);
  finally O.Free; end;
end;
procedure TDACChart.RenderFrame(const FixedProgress: Double);
var Started: Int64; Progress: Double; Temp: TDACChartSurface; W,H: Integer;
begin
  Started:=TStopwatch.GetTimeStamp;
  if not FConfigured then Configure;
  Progress:=FixedProgress;
  if Progress<0 then begin
    Progress:=1;
    if FRunning then Progress:=Min(1,(TStopwatch.GetTimeStamp-FStart)*1000/TStopwatch.Frequency/FDuration);
  end;
  W:=Max(1,Width); H:=Max(1,Height);
  if (FBack.Width<>W) or (FBack.Height<>H) then Inc(FAllocations);
  FEngine.Render(FBack,W,H,FEffectiveDpi,FMouse,Progress);
  Temp:=FFront; FFront:=FBack; FBack:=Temp; FDirty:=False;
    if Progress >= 1 then DacUIAChanged(Self);
  FLastFrameMs:=(TStopwatch.GetTimeStamp-Started)*1000/TStopwatch.Frequency;
  FFrameTimes.Add(FLastFrameMs);
  if FFrameTimes.Count>10000 then FFrameTimes.Delete(0);
  if (Progress>=1) and FRunning then begin FRunning:=False; if HandleAllocated and (FShowAt=0) and (FHideAt=0) then KillTimer(Handle,ChartTimer); end;
end;
procedure TDACChart.CapturePresentedFrame;
var
  ScreenCaptured: Boolean;
begin
  ForceDirectories(FCaptureDirectory);
  FFront.SavePNG(TPath.Combine(FCaptureDirectory,Format('frame-%.6d.png',[FFrames])));
  ScreenCaptured:=False;
  if FCaptureScreenFrames then ScreenCaptured:=CaptureScreenPNG(TPath.Combine(FCaptureDirectory,Format('screen-%.6d.png',[FFrames])));
  TFile.AppendAllText(TPath.Combine(FCaptureDirectory,'frames.jsonl'),
    Format('{"frame":%d,"tick":%d,"width":%d,"height":%d,"screenCaptured":%s}',
      [FFrames,GetTickCount64,Width,Height,LowerCase(BoolToStr(ScreenCaptured,True))])+sLineBreak,TEncoding.UTF8);
end;

procedure TDACChart.WndProc(var Message: TMessage);
var
  PreviousFrame: Integer;
begin
  if ((Message.Msg <> WM_PAINT) and (Message.Msg <> WM_PRINTCLIENT)) or
    FPresenting or (FFront = nil) then
  begin
    inherited;
    Exit;
  end;
  FPresenting := True;
  try
    PreviousFrame := FFrames;
    try
      try
        if FDirty or (FFront.Width <> Width) or (FFront.Height <> Height) then
          RenderFrame;
      finally
        // Present the last complete frame even when preparation failed.
        inherited;
      end;
      if (FCaptureDirectory <> '') and (PreviousFrame <> FFrames) then
        CapturePresentedFrame;
    except
      on E: Exception do
        if Assigned(FOnDataError) then FOnDataError(Self, E) else raise;
    end;
  finally
    FPresenting := False;
  end;
end;

procedure TDACChart.Paint;
begin
  if (FFront = nil) or (FFront.Width <= 0) then Exit;
  FFront.Present(Canvas.Handle);
  Inc(FFrames);
end;
procedure TDACChart.Resize;
begin inherited; FDirty:=True; if HandleAllocated then Invalidate; end;
procedure DescribeChart(Control: TObject; M: TDACAccessibilityModel);
var C: TDACChart;
    I,Generation: Integer; Title: string; Mark: TDACChartMark;
    A: TDACAccessibleItem; Mode: TDACChartSelection; Selected: Boolean;

  function Activate(Index: Integer): TDACAction;
  begin
    Result := procedure(Op: TDACOperation; const Key: string; X,Y: Double; const Text: string)
      var V: TDACChartMark; Active: Boolean;
      begin
        if (Generation <> C.FMarkGeneration) or not C.FConfigured or
          (Index >= C.FEngine.Marks.Count) then Exit;
        V := C.FEngine.Marks[Index];
        if (Op = opInvoke) and (V.SeriesIndex >= 0) then
        begin
          if Assigned(C.FOnPointClick) then
            C.FOnPointClick(C,V.SeriesIndex,V.DataIndex,V.Name,V.Value);
          Exit;
        end;
        if Op = opSelect then
        begin
          C.FEngine.MarkSelection(Index,Active);
          if Active then Exit;
        end;
        C.FEngine.ActivateMark(Index);
        C.FDirty := True;
        C.Invalidate;
      end;
  end;
begin
  C := TDACChart(Control);
  M.Root.Name := 'Grafico';
  M.Root.Kind := acGroup;
  if not C.FConfigured then Exit;
  Generation := C.FMarkGeneration;
  M.Root.Status := IntToStr(C.FEngine.DataCount) + ' pontos';
  for I := 0 to C.FEngine.Marks.Count - 1 do
  begin
    Mark := C.FEngine.Marks[I];
    Title := Mark.Name;
    if Mark.Kind = dcmkPrevious then Title := 'Legenda anterior'
    else if Mark.Kind = dcmkNext then Title := 'Proxima legenda'
    else if Mark.SeriesIndex >= 0 then
      Title := Title + ', ' + FloatToStr(Mark.Value);
    A := M.Add(Format('%d.mark.%d.%d.%d.%s',[Generation,I,Mark.SeriesIndex,
      Mark.DataIndex,Mark.Name]),Title,acText,Mark.Bounds.Round);
    A.ID := Format('%s.mark.%d.%d.%d',[C.Name,Mark.SeriesIndex,Mark.DataIndex,I]);
    Mode := C.FEngine.MarkSelection(I,Selected);
    if Mark.Kind in [dcmkPrevious,dcmkNext] then
    begin
      A.Kind := acButton;
      A.Patterns := [apInvoke];
    end
    else if Mode = dcseMultiple then
    begin
      A.Kind := acButton;
      A.State := Ord(Selected);
      A.Patterns := [apToggle];
    end
    else if Mode = dcseSingle then
    begin
      A.Kind := acListItem;
      A.Selected := Selected;
      A.Patterns := [apSelect];
      Include(M.Root.Patterns,apSelection);
    end;
    if (Mark.SeriesIndex >= 0) and Assigned(C.FOnPointClick) then
    begin
      if A.Kind = acText then A.Kind := acButton;
      Include(A.Patterns,apInvoke);
    end;
    A.Focused := M.Root.Focused and (C.FKeyboardMark = I);
    A.Focusable := A.Patterns <> [];
    A.Act := Activate(I);
  end;
end;

procedure TDACChart.CreateWnd;
type TGetDpi = function(W: HWND): UINT; stdcall;
var Proc: TGetDpi;
begin
  inherited;
  DacUIAAttach(Self,DescribeChart); @Proc:=GetProcAddress(GetModuleHandle('user32.dll'),'GetDpiForWindow');
  if Assigned(Proc) then FEffectiveDpi:=Proc(Handle);
  OptionsChanged(Self);
end;
procedure TDACChart.DestroyWnd;
begin KillTimer(Handle,ChartTimer); FRunning:=False; FPosted:=False; inherited; end;
procedure TDACChart.Loaded;
begin inherited; OptionsChanged(Self); end;
procedure TDACChart.WMEraseBkgnd(var M: TWMEraseBkgnd);
begin M.Result:=1; end;
procedure TDACChart.WMTimer(var M: TWMTimer);
begin
  if M.TimerID=ChartTimer then begin
    if (FShowAt<>0) and (GetTickCount64>=FShowAt) then begin FEngine.TooltipVisible:=True; FShowAt:=0; end;
    if (FHideAt<>0) and (GetTickCount64>=FHideAt) then begin FMouse:=PointF(-1,-1); FHideAt:=0; end;
    if not FRunning and (FShowAt=0) and (FHideAt=0) then KillTimer(Handle,ChartTimer);
    FDirty:=True; Invalidate;
  end else inherited;
end;
procedure TDACChart.WMDpiChanged(var M: TMessage);
begin FEffectiveDpi:=Max(96,LoWord(M.WParam)); FDirty:=True; Invalidate; end;
procedure TDACChart.WMRefresh(var M: TMessage);
begin FPosted:=False; FDirty:=True; Invalidate; end;
procedure TDACChart.CMMouseLeave(var M: TMessage);
begin
  FShowAt:=0; FHideAt:=GetTickCount64+UInt64(Max(0,Round(CN(CJ(CJ(FEngine.Options,'tooltip'),'hideDelay'),100))));
  SetTimer(Handle,ChartTimer,33,nil);
end;
procedure TDACChart.MouseMove(Shift: TShiftState; X,Y: Integer);
var I: Integer; Mark: TDACChartMark; Trigger: TDACChartTooltipEvents; Delay: Double;
begin
  inherited; FMouse:=PointF(X,Y); FDirty:=True; Invalidate;
  FHideAt:=0;
  Trigger:=TDACChartTypes.TooltipEvents(CJ(CJ(FEngine.Options,'tooltip'),'triggerOn'),'tooltip.triggerOn');
  if not (dcteMouseMove in Trigger) then FEngine.TooltipVisible:=False;
  I:=FEngine.HitTest(FMouse);
  if (I<>FLastHit) and (dcteMouseMove in Trigger) then begin
    Delay:=CN(CJ(CJ(FEngine.Options,'tooltip'),'showDelay'));
    FEngine.TooltipVisible:=Delay<=0; FShowAt:=0;
    if Delay>0 then begin FShowAt:=GetTickCount64+UInt64(Max(0,Round(Delay))); SetTimer(Handle,ChartTimer,33,nil); end;
  end;
  FLastHit:=I;
  if (I>=0) and Assigned(FOnPointHover) then begin Mark:=FEngine.Marks[I]; if Mark.SeriesIndex>=0 then FOnPointHover(Self,Mark.SeriesIndex,Mark.DataIndex,Mark.Name,Mark.Value); end;
end;
procedure TDACChart.MouseDown(Button: TMouseButton; Shift: TShiftState; X,Y: Integer);
var I: Integer; Mark: TDACChartMark;
begin
  DacUIAChanged(Self);
  inherited;
  if Button<>mbLeft then Exit;
  FMouse:=PointF(X,Y);
  if dcteClick in TDACChartTypes.TooltipEvents(CJ(CJ(FEngine.Options,'tooltip'),'triggerOn'),'tooltip.triggerOn') then FEngine.TooltipVisible:=True;
  if CanFocus then SetFocus;
  I:=FEngine.HitTest(PointF(X,Y));
  if (I>=0) and Assigned(FOnPointClick) then begin Mark:=FEngine.Marks[I]; if Mark.SeriesIndex>=0 then FOnPointClick(Self,Mark.SeriesIndex,Mark.DataIndex,Mark.Name,Mark.Value); end;
  FEngine.Activate(PointF(X,Y)); FDirty:=True; Invalidate;
end;
procedure TDACChart.KeyDown(var Key: Word; Shift: TShiftState);
var Mark: TDACChartMark;
begin
  inherited;
  if (Shift = []) and (FEngine.Marks.Count > 0) and DacUIAInstalled(Self) then
  begin
    if Key in [VK_LEFT,VK_RIGHT] then
    begin
      if Key = VK_LEFT then Dec(FKeyboardMark) else Inc(FKeyboardMark);
      if FKeyboardMark < 0 then FKeyboardMark := FEngine.Marks.Count - 1;
      if FKeyboardMark >= FEngine.Marks.Count then FKeyboardMark := 0;
      FMouse := FEngine.Marks[FKeyboardMark].Bounds.CenterPoint;
      FDirty := True;
      Invalidate;
      DacUIAChanged(Self);
      Key := 0;
    end
    else if (Key in [VK_SPACE,VK_RETURN]) and (FKeyboardMark >= 0) and
        (FKeyboardMark < FEngine.Marks.Count) then
    begin
      Mark := FEngine.Marks[FKeyboardMark];
      FEngine.ActivateMark(FKeyboardMark);
      FDirty := True;
      Invalidate;
      DacUIAChanged(Self);
      Key := 0;
      if (Mark.SeriesIndex >= 0) and Assigned(FOnPointClick) then
        FOnPointClick(Self,Mark.SeriesIndex,Mark.DataIndex,Mark.Name,Mark.Value);
      Exit;
    end;
  end;
  if Key=VK_ESCAPE then begin FMouse:=PointF(-1,-1); FDirty:=True; Invalidate; Key:=0; end;
end;
procedure TDACChart.Notification(AComponent: TComponent; Operation: TOperation);
begin inherited; if (Operation=opRemove) and (AComponent=FDataSource) then SetDataSource(nil); end;
procedure TDACChart.Replay;
begin FConfigured:=False; OptionsChanged(Self); end;
procedure TDACChart.Stop;
begin FRunning:=False; if HandleAllocated then KillTimer(Handle,ChartTimer); FDirty:=True; if HandleAllocated then Invalidate; end;
procedure TDACChart.CapturePNG(const FileName: string; Progress: Double);
begin RenderFrame(Progress); FFront.SavePNG(FileName); end;
procedure TDACChart.CaptureWindowPNG(const FileName: string);
var B: TBitmap; P: TPngImage; DC: HDC;
begin
  if not HandleAllocated or not IsWindowVisible(Handle) then raise EInvalidOperation.Create('Captura do DC exige janela visivel');
  Update; DC:=GetDC(Handle); B:=TBitmap.Create; P:=TPngImage.Create;
  try
    B.PixelFormat:=pf24bit; B.SetSize(Width,Height);
    BitBlt(B.Canvas.Handle,0,0,Width,Height,DC,0,0,SRCCOPY);
    P.Assign(B); P.SaveToFile(FileName);
  finally P.Free; B.Free; ReleaseDC(Handle,DC); end;
end;
function TDACChart.CaptureScreenPNG(const FileName: string): Boolean;
var B: TBitmap; P: TPngImage; DC: HDC; Origin,Corner: TPoint; Root: HWND;
begin
  Result:=False;
  if not HandleAllocated or not IsWindowVisible(Handle) then Exit;
  Root:=GetAncestor(Handle,GA_ROOT);
  if IsIconic(Root) or (GetForegroundWindow<>Root) then Exit;
  Origin:=ClientToScreen(Point(0,0)); Corner:=ClientToScreen(Point(Width-1,Height-1));
  if (GetAncestor(WindowFromPoint(Origin),GA_ROOT)<>Root) or
     (GetAncestor(WindowFromPoint(Corner),GA_ROOT)<>Root) then Exit;
  GdiFlush;
  DC:=GetDC(0); B:=TBitmap.Create; P:=TPngImage.Create;
  try
    B.PixelFormat:=pf24bit; B.SetSize(Width,Height);
    Result:=BitBlt(B.Canvas.Handle,0,0,Width,Height,DC,Origin.X,Origin.Y,SRCCOPY or $40000000);
    if Result then begin P.Assign(B); P.SaveToFile(FileName); end;
  finally P.Free; B.Free; ReleaseDC(0,DC); end;
end;
function TDACChart.GeometryJSON: string;
begin if FDirty or not FConfigured then RenderFrame(1); Result:=FEngine.GeometryJSON; end;
function TDACChart.MetricsJSON: string;
var A: TArray<Double>; P95,MaxMs: Double; O: TJSONObject;
begin
  A:=FFrameTimes.ToArray; TArray.Sort<Double>(A);
  P95:=0; MaxMs:=0;
  if Length(A)>0 then begin P95:=A[Min(High(A),Ceil(Length(A)*0.95)-1)]; MaxMs:=A[High(A)]; end;
  O:=TJSONObject.Create;
  try
    O.AddPair('presentations',TJSONNumber.Create(FFrames)); O.AddPair('dataReads',TJSONNumber.Create(FReads));
    O.AddPair('surfaceAllocations',TJSONNumber.Create(FAllocations)); O.AddPair('p95Ms',TJSONNumber.Create(P95));
    O.AddPair('maxMs',TJSONNumber.Create(MaxMs)); O.AddPair('animationRunning',TJSONBool.Create(FRunning));
    O.AddPair('dpi',TJSONNumber.Create(FEffectiveDpi)); O.AddPair('samples',TJSONNumber.Create(Length(A)));
    O.AddPair('gdiObjects',TJSONNumber.Create(GetGuiResources(GetCurrentProcess,0)));
    O.AddPair('nativeFonts',TJSONNumber.Create(FEngine.NativeFontCount));
    O.AddPair('dataCount',TJSONNumber.Create(FEngine.DataCount));
    O.AddPair('visibleMarks',TJSONNumber.Create(FEngine.Marks.Count));
    Result:=O.ToJSON;
  finally O.Free; end;
end;
procedure TDACChart.NotifyFormat(Sender: TObject; const S,P: Integer;
  const Name: string; const Value: Double; var Text: string);
begin if Assigned(FOnFormat) then FOnFormat(Self,S,P,Name,Value,Text); end;

initialization
  Adapters:=TList<TDACChartDataSetAdapter>.Create;
finalization
  Adapters.Free;
end.
