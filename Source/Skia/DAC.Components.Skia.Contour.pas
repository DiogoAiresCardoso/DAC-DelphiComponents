unit DAC.Components.Skia.Contour;

interface

uses
  System.Skia,
  DAC.Components.BoxGeometry;

function DACRoundRect(const AShape: TDACContour): ISkRoundRect;

implementation

function DACRoundRect(const AShape: TDACContour): ISkRoundRect;
var
  LRadii: TSkRoundRectRadii;
  I: TSkRoundRectCorner;
begin
  for I := Low(TSkRoundRectCorner) to High(TSkRoundRectCorner) do LRadii[I] := AShape.Radii[Ord(I)];
  Result := TSkRoundRect.Create(AShape.Bounds, LRadii);
end;

end.
