unit DAC.Components.Skia.BoxBorder;

interface

uses
  System.Skia,
  System.Types,
  DAC.Components.BoxGeometry;

type
  TDACBoxBorder = record
    { AFill is a solid fill paint. Drawing the ring in one operation avoids
      stacking translucent colors at the corners of asymmetric borders. }
    class procedure Draw(const ACanvas: ISkCanvas; const ABox: TDACBoxGeometry;
      const AFill: ISkPaint); static;
    { Legacy callers pass a centerline, including explicit zero-width strokes. }
    class procedure Stroke(const ACanvas: ISkCanvas; const APath: TRectF;
      ARadius: Single; const AStroke: ISkPaint); static;
  end;

implementation

uses
  System.Math,
  DAC.Components.Skia.Contour;

class procedure TDACBoxBorder.Draw(const ACanvas: ISkCanvas;
  const ABox: TDACBoxGeometry; const AFill: ISkPaint);
var
  LOuter: ISkRoundRect;
begin
  if (ACanvas = nil) or (AFill = nil) or not ABox.HasBorder or ABox.Outer.Empty then Exit;
  LOuter := DACRoundRect(ABox.Outer);
  if ABox.Inner.Empty then
    ACanvas.DrawRoundRect(LOuter, AFill)
  else
    ACanvas.DrawRoundRectDifference(LOuter, DACRoundRect(ABox.Inner), AFill);
end;

class procedure TDACBoxBorder.Stroke(const ACanvas: ISkCanvas;
  const APath: TRectF; ARadius: Single; const AStroke: ISkPaint);
begin
  if (ACanvas = nil) or (AStroke = nil) or not DACValidBounds(APath) or
    not DACFinite(ARadius) then Exit;
  if ARadius <= 0 then
    ACanvas.DrawRect(APath, AStroke)
  else
  begin
    ARadius := Min(ARadius, Min(APath.Width, APath.Height) / 2);
    ACanvas.DrawRoundRect(APath, ARadius, ARadius, AStroke);
  end;
end;

end.
