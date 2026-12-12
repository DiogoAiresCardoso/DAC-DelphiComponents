unit DAC.Components.Skia.Renderer;

interface

uses
  System.Generics.Collections,
  System.Skia,
  System.Types,
  System.UITypes,
  DAC.Components.BoxGeometry,
  DAC.Components.DesignSystem.OpacityTokens;

type
  TDACNativeTextDrawItem = record
    Text: string;
    Family: string;
    Bounds: TRectF;
    Baseline: TPointF;
    Size: Single;
    Color: TAlphaColor;
    Bold: Boolean;
    Centered: Boolean;
    MaxWidth: Single;
  end;

  IDACNativeTextSink = interface
    ['{9D72E5FE-52CD-4F5F-A915-73D3F0C809C5}']
    procedure BeginNativeTextFrame;
    procedure QueueNativeText(const AItem: TDACNativeTextDrawItem);
    procedure EndNativeTextFrame;
  end;

  TDACSkiaRenderer = class
  private
    FFillPaintCache: TDictionary<string, ISkPaint>;
    FFontCache: TDictionary<string, ISkFont>;
    FNativeTextSink: IDACNativeTextSink;
    FTextFrames: TStack<IDACNativeTextSink>;
    FStrokePaintCache: TDictionary<string, ISkPaint>;
    function BuildFillPaintKey(const AColor: TAlphaColor; const AAlpha: Byte): string;
    function BuildFontKey(const AFamily: string; const ASize: Single; const ABold: Boolean): string;
    function BuildStrokePaintKey(const AColor: TAlphaColor; const AWidth: Single;
      const AAlpha: Byte): string;
    function GetFillPaint(const AColor: TAlphaColor; const AAlpha: Byte): ISkPaint;
    function GetFont(const AFamily: string; const ASize: Single; const ABold: Boolean): ISkFont;
    function GetStrokePaint(const AColor: TAlphaColor; const AWidth: Single;
      const AAlpha: Byte): ISkPaint;
  public
    constructor Create;
    destructor Destroy; override;
    function FitTextWithEllipsis(const AText: string; const AFont: ISkFont;
      const AMaxWidth: Single): string;
    function MeasureText(const AText, AFamily: string; const ASize: Single;
      const ABold: Boolean = False): Single;
    function SnapRect(const ARect: TRectF; const AScale: Single = 1): TRectF;
    procedure FillRoundRect(const ACanvas: ISkCanvas; const ARect: TRectF;
      const AColor: TAlphaColor; const ARadius: Single;
      const AAlpha: Byte = DACOpacityOpaque);
    procedure StrokeRoundRect(const ACanvas: ISkCanvas; const ARect: TRectF;
      const AColor: TAlphaColor; const ARadius, AStrokeWidth: Single;
      const AAlpha: Byte = DACOpacityOpaque);
    procedure FillContour(const ACanvas: ISkCanvas; const AShape: TDACContour;
      const AColor: TAlphaColor; const AAlpha: Byte = DACOpacityOpaque);
    procedure Border(const ACanvas: ISkCanvas; const ABox: TDACBoxGeometry;
      const AColor: TAlphaColor; const AAlpha: Byte = DACOpacityOpaque);
    procedure InnerBorder(const ACanvas: ISkCanvas; const ABounds: TRectF;
      const AColor: TAlphaColor; const ARadius, AWidth: Single;
      const AAlpha: Byte = DACOpacityOpaque);
    procedure DrawLine(const ACanvas: ISkCanvas; const AP1, AP2: TPointF;
      const AColor: TAlphaColor; const AWidth: Single = 1;
      const AAlpha: Byte = DACOpacityOpaque);
    procedure StrokeLine(const ACanvas: ISkCanvas; const AP1, AP2: TPointF;
      const AColor: TAlphaColor; const AWidth: Single = 1;
      const AAlpha: Byte = DACOpacityOpaque);
    procedure BeginNativeText(const ASink: IDACNativeTextSink);
    procedure EndNativeText;
    procedure Svg(const ACanvas: ISkCanvas; const AIcon: ISkSVGDOM; const ARect: TRectF);
    procedure Text(const ACanvas: ISkCanvas; const AText, AFamily: string;
      const AX, AY, ASize: Single; const AColor: TAlphaColor;
      const ABold: Boolean = False; const AMaxWidth: Single = 0);
    procedure TextCentered(const ACanvas: ISkCanvas; const AText, AFamily: string;
      const ARect: TRectF; const ASize: Single; const AColor: TAlphaColor;
      const ABold: Boolean = False; const AMaxWidth: Single = 0);
  end;

implementation

uses
  System.Math,
  System.SysUtils,
  DAC.Components.Skia.BoxFill,
  DAC.Components.Skia.BoxBorder,
  DAC.Components.DesignSystem.Fonts;

const
  // Per renderer. A frame keeps any borrowed interface alive across a reset.
  MaxPaintVariants = 128;
  MaxFontVariants = 32;

constructor TDACSkiaRenderer.Create;
begin
  inherited Create;
  FFillPaintCache := TDictionary<string, ISkPaint>.Create;
  FFontCache := TDictionary<string, ISkFont>.Create;
  FStrokePaintCache := TDictionary<string, ISkPaint>.Create;
end;

destructor TDACSkiaRenderer.Destroy;
begin
  FTextFrames.Free;
  FStrokePaintCache.Free;
  FFontCache.Free;
  FFillPaintCache.Free;
  inherited;
end;

function TDACSkiaRenderer.BuildFillPaintKey(const AColor: TAlphaColor;
  const AAlpha: Byte): string;
begin
  Result := Format('fill|%s|%d', [IntToHex(AColor, 8), AAlpha]);
end;

function SingleKey(AValue: Single): string;
var
  LBits: Cardinal absolute AValue;
begin
  Result := IntToHex(LBits, 8);
end;

function TDACSkiaRenderer.BuildFontKey(const AFamily: string;
  const ASize: Single; const ABold: Boolean): string;
begin
  Result := Format('font|%s|%s|%s', [AFamily, SingleKey(ASize), BoolToStr(ABold, True)]);
end;

function TDACSkiaRenderer.BuildStrokePaintKey(const AColor: TAlphaColor;
  const AWidth: Single; const AAlpha: Byte): string;
begin
  Result := Format('stroke|%s|%s|%d', [IntToHex(AColor, 8), SingleKey(AWidth), AAlpha]);
end;

function TDACSkiaRenderer.FitTextWithEllipsis(const AText: string;
  const AFont: ISkFont; const AMaxWidth: Single): string;
var
  LBest: Integer;
  LHigh: Integer;
  LLow: Integer;
  LMid: Integer;
  LSource: string;
begin
  Result := AText.Trim;
  if (AMaxWidth <= 0) or (Length(Result) <= 3) or (AFont = nil) then
    Exit;

  if AFont.MeasureText(Result) <= AMaxWidth then
    Exit;

  LSource := Result;
  LLow := 3;
  LHigh := Length(LSource);
  LBest := 3;
  while LLow <= LHigh do
  begin
    LMid := (LLow + LHigh) div 2;
    if AFont.MeasureText(Copy(LSource, 1, LMid) + '...') <= AMaxWidth then
    begin
      LBest := LMid;
      LLow := LMid + 1;
    end
    else
      LHigh := LMid - 1;
  end;

  Result := Copy(LSource, 1, LBest) + '...';
end;

procedure TDACSkiaRenderer.FillRoundRect(const ACanvas: ISkCanvas;
  const ARect: TRectF; const AColor: TAlphaColor; const ARadius: Single;
  const AAlpha: Byte);
begin
  if (ACanvas = nil) or (AAlpha = 0) or (AColor shr 24 = 0) or
    not DACValidBounds(ARect) then Exit;
  TDACBoxFill.Draw(ACanvas, ARect, ARadius, GetFillPaint(AColor, AAlpha));
end;

procedure TDACSkiaRenderer.FillContour(const ACanvas: ISkCanvas;
  const AShape: TDACContour; const AColor: TAlphaColor; const AAlpha: Byte);
begin
  if (AAlpha = 0) or AShape.Empty then Exit;
  TDACBoxFill.DrawContour(ACanvas, AShape, GetFillPaint(AColor, AAlpha));
end;

procedure TDACSkiaRenderer.Border(const ACanvas: ISkCanvas;
  const ABox: TDACBoxGeometry; const AColor: TAlphaColor; const AAlpha: Byte);
begin
  if not ABox.HasBorder or (AAlpha = 0) then Exit;
  TDACBoxBorder.Draw(ACanvas, ABox, GetFillPaint(AColor, AAlpha));
end;

procedure TDACSkiaRenderer.InnerBorder(const ACanvas: ISkCanvas;
  const ABounds: TRectF; const AColor: TAlphaColor; const ARadius, AWidth: Single;
  const AAlpha: Byte);
var
  LPath: TRectF;
begin
  if (ACanvas = nil) or (AAlpha = 0) or not DACFinite(AWidth) or
    not DACFinite(ARadius) or (AWidth <= 0) or not DACValidBounds(ABounds) then Exit;
  { Existing DAC styles give the radius of the stroke centerline. Keep that
    convention for ordinary frames. A consumed interior has no centerline. }
  LPath := DACInset(ABounds, AWidth / 2);
  if LPath.IsEmpty or (AWidth >= Min(ABounds.Width, ABounds.Height) / 2) then
    TDACBoxBorder.Draw(ACanvas, TDACBoxGeometry.Prepare(
      TDACContour.Round(ABounds, ARadius), RectF(AWidth, AWidth, AWidth, AWidth)),
      GetFillPaint(AColor, AAlpha))
  else
    StrokeRoundRect(ACanvas, LPath, AColor, ARadius, AWidth, AAlpha);
end;

function TDACSkiaRenderer.GetFillPaint(const AColor: TAlphaColor;
  const AAlpha: Byte): ISkPaint;
var
  LColorAlpha: Byte;
  LKey: string;
begin
  LKey := BuildFillPaintKey(AColor, AAlpha);
  if not FFillPaintCache.TryGetValue(LKey, Result) then
  begin
    Result := TSkPaint.Create(TSkPaintStyle.Fill);
    Result.AntiAlias := True;
    Result.Color := AColor;
    // AColor can carry a semantic opacity (for example a glass surface).
    // Skia's paint alpha replaces the alpha embedded in the color, so the
    // effective alpha must compose both values instead of discarding it.
    LColorAlpha := Byte((Cardinal(AColor) shr 24) and $FF);
    Result.Alpha := Round((Integer(LColorAlpha) * Integer(AAlpha)) /
      DACOpacityOpaque);
    if FFillPaintCache.Count >= MaxPaintVariants then FFillPaintCache.Clear;
    FFillPaintCache.Add(LKey, Result);
  end;
end;

function TDACSkiaRenderer.GetFont(const AFamily: string;
  const ASize: Single; const ABold: Boolean): ISkFont;
var
  LKey: string;
  LStyle: TSkFontStyle;
  LTypeface: ISkTypeface;
begin
  LKey := BuildFontKey(AFamily, ASize, ABold);
  if not FFontCache.TryGetValue(LKey, Result) then
  begin
    if ABold then
      LStyle := TSkFontStyle.Bold
    else
      LStyle := TSkFontStyle.Normal;
    // Inter remains the design-system default. A component can nevertheless
    // request a named family (for example a chart title) and its measurement
    // and rendering will use the same family, with Inter as a safe fallback.
    if (AFamily <> '') and not SameText(AFamily, DACComponentFontFamily) then
      LTypeface := TSkTypeface.MakeFromName(AFamily, LStyle)
    else
      LTypeface := TDACComponentFontInstaller.InterTypeface(ABold);
    if LTypeface = nil then
      LTypeface := TDACComponentFontInstaller.InterTypeface(ABold);
    Result := TSkFont.Create(LTypeface, ASize, 1, 0);
    { Make the raster surface behave as close as possible to native Windows
      text: full hinting, native glyph outlines and subpixel antialiasing.
      This is important for dense chart axes and legends. }
    Result.Subpixel := True;
    Result.Edging := TSkFontEdging.SubpixelAntiAlias;
    Result.Hinting := TSkFontHinting.Full;
    Result.ForceAutoHinting := False;
    if FFontCache.Count >= MaxFontVariants then FFontCache.Clear;
    FFontCache.Add(LKey, Result);
  end;
end;

function TDACSkiaRenderer.GetStrokePaint(const AColor: TAlphaColor;
  const AWidth: Single; const AAlpha: Byte): ISkPaint;
var
  LColorAlpha: Byte;
  LKey: string;
begin
  LKey := BuildStrokePaintKey(AColor, AWidth, AAlpha);
  if not FStrokePaintCache.TryGetValue(LKey, Result) then
  begin
    Result := TSkPaint.Create(TSkPaintStyle.Stroke);
    Result.AntiAlias := True;
    Result.Color := AColor;
    Result.StrokeWidth := AWidth;
    LColorAlpha := Byte((Cardinal(AColor) shr 24) and $FF);
    Result.Alpha := Round((Integer(LColorAlpha) * Integer(AAlpha)) /
      DACOpacityOpaque);
    if FStrokePaintCache.Count >= MaxPaintVariants then FStrokePaintCache.Clear;
    FStrokePaintCache.Add(LKey, Result);
  end;
end;

function TDACSkiaRenderer.MeasureText(const AText, AFamily: string;
  const ASize: Single; const ABold: Boolean): Single;
var
  LFont: ISkFont;
begin
  Result := 0;
  if AText = '' then
    Exit;

  LFont := GetFont(AFamily, ASize, ABold);
  if LFont <> nil then
    Result := LFont.MeasureText(AText);
end;

function TDACSkiaRenderer.SnapRect(const ARect: TRectF;
  const AScale: Single): TRectF;
begin
  Result := DACSnapRect(ARect, AScale);
end;

procedure TDACSkiaRenderer.StrokeRoundRect(const ACanvas: ISkCanvas;
  const ARect: TRectF; const AColor: TAlphaColor; const ARadius,
  AStrokeWidth: Single; const AAlpha: Byte);
begin
  if (ACanvas = nil) or (AAlpha = 0) or not DACFinite(AStrokeWidth) or
    (AStrokeWidth < 0) or not DACValidBounds(ARect) then Exit;
  TDACBoxBorder.Stroke(ACanvas, ARect, ARadius, GetStrokePaint(AColor, AStrokeWidth, AAlpha));
end;

procedure TDACSkiaRenderer.DrawLine(const ACanvas: ISkCanvas;
  const AP1, AP2: TPointF; const AColor: TAlphaColor; const AWidth: Single;
  const AAlpha: Byte);
begin
  if (ACanvas = nil) or not DACFinite(AWidth) or (AWidth < 0) or
    (AAlpha = 0) or not DACFinite(AP1.X) or not DACFinite(AP1.Y) or
    not DACFinite(AP2.X) or not DACFinite(AP2.Y) then Exit;
  ACanvas.DrawLine(AP1, AP2, GetStrokePaint(AColor, AWidth, AAlpha));
end;

procedure TDACSkiaRenderer.StrokeLine(const ACanvas: ISkCanvas;
  const AP1, AP2: TPointF; const AColor: TAlphaColor; const AWidth: Single;
  const AAlpha: Byte);
begin
  DrawLine(ACanvas, AP1, AP2, AColor, AWidth, AAlpha);
end;


procedure TDACSkiaRenderer.BeginNativeText(const ASink: IDACNativeTextSink);
begin
  if FTextFrames = nil then
    FTextFrames := TStack<IDACNativeTextSink>.Create;
  FTextFrames.Push(FNativeTextSink);
  FNativeTextSink := ASink;
  try
    if ASink <> nil then ASink.BeginNativeTextFrame;
  except
    FNativeTextSink := FTextFrames.Pop;
    raise;
  end;
end;

procedure TDACSkiaRenderer.EndNativeText;
var
  LSink: IDACNativeTextSink;
begin
  if (FTextFrames = nil) or (FTextFrames.Count = 0) then Exit;
  LSink := FNativeTextSink;
  FNativeTextSink := FTextFrames.Pop;
  if LSink <> nil then LSink.EndNativeTextFrame;
end;

procedure TDACSkiaRenderer.Svg(const ACanvas: ISkCanvas;
  const AIcon: ISkSVGDOM; const ARect: TRectF);
begin
  if (ACanvas = nil) or (AIcon = nil) or not DACValidBounds(ARect) then
    Exit;

  AIcon.SetContainerSize(TSizeF.Create(ARect.Width, ARect.Height));
  ACanvas.Save;
  try
    ACanvas.Translate(ARect.Left, ARect.Top);
    AIcon.Render(ACanvas);
  finally
    ACanvas.Restore;
  end;
end;

procedure TDACSkiaRenderer.Text(const ACanvas: ISkCanvas; const AText,
  AFamily: string; const AX, AY, ASize: Single; const AColor: TAlphaColor;
  const ABold: Boolean; const AMaxWidth: Single);
var
  LItem: TDACNativeTextDrawItem;
begin
  if (ACanvas = nil) or (AText = '') then
    Exit;

  { Visible glyphs are deliberately never rasterized by Skia. A component
    must begin a native-text frame around its Skia draw and provide its owned
    TDACSystemTextOverlay as the sink. This preserves ClearType/hinting in
    both the designer and runtime instead of silently falling back to Skia. }
  if FNativeTextSink = nil then
    Exit;
  LItem.Text := AText;
  LItem.Family := AFamily;
  LItem.Bounds := TRectF.Create(0, 0, 0, 0);
  LItem.Baseline := TPointF.Create(AX, AY);
  LItem.Size := ASize;
  LItem.Color := AColor;
  LItem.Bold := ABold;
  LItem.Centered := False;
  LItem.MaxWidth := AMaxWidth;
  FNativeTextSink.QueueNativeText(LItem);
end;

procedure TDACSkiaRenderer.TextCentered(const ACanvas: ISkCanvas;
  const AText, AFamily: string; const ARect: TRectF; const ASize: Single;
  const AColor: TAlphaColor; const ABold: Boolean; const AMaxWidth: Single);
var
  LItem: TDACNativeTextDrawItem;
begin
  if (ACanvas = nil) or (AText = '') then
    Exit;

  if FNativeTextSink = nil then
    Exit;
  LItem.Text := AText;
  LItem.Family := AFamily;
  LItem.Bounds := ARect;
  LItem.Baseline := TPointF.Create(0, 0);
  LItem.Size := ASize;
  LItem.Color := AColor;
  LItem.Bold := ABold;
  LItem.Centered := True;
  LItem.MaxWidth := AMaxWidth;
  FNativeTextSink.QueueNativeText(LItem);
end;

end.
