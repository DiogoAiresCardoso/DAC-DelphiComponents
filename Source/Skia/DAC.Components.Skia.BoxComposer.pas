unit DAC.Components.Skia.BoxComposer;

interface

uses
  System.Skia,
  System.Types,
  DAC.Components.Skia.BackgroundPainter,
  DAC.Components.Skia.BorderPainter;

type
  { Local logical units. TSkPaintBox already applies the device transform.
    The host owns clearing, optional header decoration and focus. }
  TDACBoxFrame = record
    Bounds, FillBounds: TRectF;
    class function Prepare(AWidth, AHeight, AInset: Single;
      ASnapScale: Single = 1): TDACBoxFrame; static;
    procedure Draw(const ACanvas: ISkCanvas;
      ABackground: TDACSkiaBackgroundPainter; ABorder: TDACSkiaBorderPainter;
      const AFill: TDACBackgroundStyle; const AStroke: TDACBorderStyle);
  end;

implementation

uses
  DAC.Components.BoxGeometry;

class function TDACBoxFrame.Prepare(AWidth, AHeight, AInset,
  ASnapScale: Single): TDACBoxFrame;
begin
  if not DACFinite(ASnapScale) or (ASnapScale <= 0) then ASnapScale := 1;
  Result.Bounds := DACSnapRect(RectF(0, 0, AWidth, AHeight), ASnapScale);
  Result.FillBounds := DACInset(Result.Bounds, AInset / ASnapScale);
end;

procedure TDACBoxFrame.Draw(const ACanvas: ISkCanvas;
  ABackground: TDACSkiaBackgroundPainter; ABorder: TDACSkiaBorderPainter;
  const AFill: TDACBackgroundStyle; const AStroke: TDACBorderStyle);
begin
  if (ACanvas = nil) or not DACValidBounds(Bounds) then Exit;
  if AFill.Alpha <> 0 then ABackground.Draw(ACanvas, FillBounds, AFill);
  if AStroke.Alpha <> 0 then ABorder.Draw(ACanvas, Bounds, AStroke);
end;

end.
