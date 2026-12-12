unit DAC.Components.Skia.BoxFill;

interface

uses
  System.Skia,
  System.Types,
  DAC.Components.BoxGeometry;

type
  TDACBoxFill = record
    class procedure Draw(const ACanvas: ISkCanvas; const ARect: TRectF;
      ARadius: Single; const APaint: ISkPaint); static;
    class procedure DrawContour(const ACanvas: ISkCanvas;
      const AShape: TDACContour; const APaint: ISkPaint); static;
  end;

implementation

uses
  System.Math,
  DAC.Components.Skia.Contour;

class procedure TDACBoxFill.DrawContour(const ACanvas: ISkCanvas;
  const AShape: TDACContour; const APaint: ISkPaint);
begin
  if (ACanvas = nil) or (APaint = nil) or AShape.Empty then Exit;
  ACanvas.DrawRoundRect(DACRoundRect(AShape), APaint);
end;

class procedure TDACBoxFill.Draw(const ACanvas: ISkCanvas;
  const ARect: TRectF; ARadius: Single; const APaint: ISkPaint);
begin
  if (ACanvas = nil) or (APaint = nil) or not DACValidBounds(ARect) or
    not DACFinite(ARadius) then Exit;
  if ARadius <= 0 then
    ACanvas.DrawRect(ARect, APaint)
  else
  begin
    ARadius := Min(ARadius, Min(ARect.Width, ARect.Height) / 2);
    ACanvas.DrawRoundRect(ARect, ARadius, ARadius, APaint);
  end;
end;

end.
