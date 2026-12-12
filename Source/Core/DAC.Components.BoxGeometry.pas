unit DAC.Components.BoxGeometry;

interface

uses
  System.Types;

type
  { All coordinates are local to the destination. The host owns any scaling.
    Insets are left, top, right, bottom. Corner order is clockwise from TL. }
  TDACCornerRadii = array[0..3] of TPointF;

  TDACContour = record
    Bounds: TRectF;
    Radii: TDACCornerRadii;
    class function Create(const ABounds: TRectF; const ARadii: TDACCornerRadii): TDACContour; static;
    class function Round(const ABounds: TRectF; ARadius: Single): TDACContour; static;
    function Inset(const ASides: TRectF): TDACContour;
    function Empty: Boolean;
    function Contains(const APoint: TPointF): Boolean;
  end;

  TDACBoxGeometry = record
    Outer, Inner: TDACContour;
    HasBorder: Boolean;
    class function Prepare(const AOuter: TDACContour;
      const AWidths: TRectF): TDACBoxGeometry; static;
    function Content(const APadding: TRectF): TRectF;
  end;

function DACFinite(AValue: Single): Boolean; inline;
function DACValidBounds(const ABounds: TRectF): Boolean; inline;
function DACInset(const ABounds: TRectF; ASize: Single): TRectF;
function DACSnapRect(const ABounds: TRectF; AScale: Single): TRectF;

implementation

uses
  System.Math;

function DACFinite(AValue: Single): Boolean;
var
  LBits: Cardinal absolute AValue;
begin
  Result := (LBits and $7F800000) <> $7F800000;
end;

function DACValidBounds(const ABounds: TRectF): Boolean;
begin
  Result := DACFinite(ABounds.Left) and DACFinite(ABounds.Top) and
    DACFinite(ABounds.Right) and DACFinite(ABounds.Bottom) and
    (ABounds.Right > ABounds.Left) and (ABounds.Bottom > ABounds.Top);
end;

function NonNegative(AValue: Single): Single; inline;
begin
  if not DACFinite(AValue) or (AValue < 0) then Exit(0);
  Result := AValue;
end;

function DACInset(const ABounds: TRectF; ASize: Single): TRectF;
begin
  Result := TRectF.Empty;
  if not DACValidBounds(ABounds) or not DACFinite(ASize) then Exit;
  ASize := Max(0, ASize);
  if (ASize >= ABounds.Width / 2) or (ASize >= ABounds.Height / 2) then Exit;
  Result := ABounds;
  Result.Inflate(-ASize, -ASize);
end;

function DACSnapRect(const ABounds: TRectF; AScale: Single): TRectF;
  function Snap(AValue: Single): Single;
  var
    LScaled: Double;
  begin
    LScaled := Double(AValue) * AScale;
    // Above this threshold Single no longer represents subpixel increments.
    if Abs(LScaled) >= 16777216 then Exit(AValue);
    Result := Round(LScaled) / AScale;
  end;
begin
  if not DACValidBounds(ABounds) then Exit(TRectF.Empty);
  if not DACFinite(AScale) or (AScale <= 0) then AScale := 1;
  Result := TRectF.Create(Snap(ABounds.Left), Snap(ABounds.Top),
    Snap(ABounds.Right), Snap(ABounds.Bottom));
  if not DACValidBounds(Result) then Result := TRectF.Empty;
end;

function TDACContour.Empty: Boolean;
begin
  Result := not DACValidBounds(Bounds);
end;

class function TDACContour.Create(const ABounds: TRectF;
  const ARadii: TDACCornerRadii): TDACContour;
var
  I: Integer;
  LFactor: Double;
  procedure Limit(ALength, AFirst, ASecond: Double);
  begin
    if AFirst + ASecond > ALength then
      LFactor := Min(LFactor, ALength / (AFirst + ASecond));
  end;
begin
  Result := Default(TDACContour);
  if not DACValidBounds(ABounds) then Exit;
  Result.Bounds := ABounds;
  for I := 0 to 3 do
    if (NonNegative(ARadii[I].X) > 0) and (NonNegative(ARadii[I].Y) > 0) then
      Result.Radii[I] := ARadii[I];
  LFactor := 1;
  with Result do
  begin
    Limit(Bounds.Width, Radii[0].X, Radii[1].X);
    Limit(Bounds.Width, Radii[3].X, Radii[2].X);
    Limit(Bounds.Height, Radii[0].Y, Radii[3].Y);
    Limit(Bounds.Height, Radii[1].Y, Radii[2].Y);
    if LFactor < 1 then
      for I := 0 to 3 do
        Radii[I] := PointF(Radii[I].X * LFactor, Radii[I].Y * LFactor);
  end;
end;

class function TDACContour.Round(const ABounds: TRectF; ARadius: Single): TDACContour;
var
  I: Integer;
begin
  Result := Default(TDACContour);
  if not DACValidBounds(ABounds) then Exit;
  Result.Bounds := ABounds;
  ARadius := Min(NonNegative(ARadius), Min(ABounds.Width, ABounds.Height) / 2);
  for I := 0 to 3 do Result.Radii[I] := PointF(ARadius, ARadius);
end;

function TDACContour.Inset(const ASides: TRectF): TDACContour;
var
  L, T, R, B: Single;
  LBounds: TRectF;
  LRadii: TDACCornerRadii;
begin
  Result := Default(TDACContour);
  if Empty then Exit;
  L := NonNegative(ASides.Left);
  T := NonNegative(ASides.Top);
  R := NonNegative(ASides.Right);
  B := NonNegative(ASides.Bottom);
  if (L + R >= Bounds.Width) or (T + B >= Bounds.Height) then Exit;
  LBounds := RectF(Bounds.Left + L, Bounds.Top + T, Bounds.Right - R, Bounds.Bottom - B);
  LRadii[0] := PointF(Radii[0].X - L, Radii[0].Y - T);
  LRadii[1] := PointF(Radii[1].X - R, Radii[1].Y - T);
  LRadii[2] := PointF(Radii[2].X - R, Radii[2].Y - B);
  LRadii[3] := PointF(Radii[3].X - L, Radii[3].Y - B);
  Result := TDACContour.Create(LBounds, LRadii);
end;

function TDACContour.Contains(const APoint: TPointF): Boolean;
var
  I: Integer;
  X, Y: Double;
begin
  Result := False;
  if Empty or not DACFinite(APoint.X) or not DACFinite(APoint.Y) or
    not Bounds.Contains(APoint) then Exit;
  for I := 0 to 3 do
  begin
    if (Radii[I].X <= 0) or (Radii[I].Y <= 0) then Continue;
    if I in [0,3] then X := APoint.X - Bounds.Left else X := Bounds.Right - APoint.X;
    if I in [0,1] then Y := APoint.Y - Bounds.Top else Y := Bounds.Bottom - APoint.Y;
    if (X < Radii[I].X) and (Y < Radii[I].Y) and
      (Sqr(1 - X / Radii[I].X) + Sqr(1 - Y / Radii[I].Y) > 1) then Exit;
  end;
  Result := True;
end;

class function TDACBoxGeometry.Prepare(const AOuter: TDACContour;
  const AWidths: TRectF): TDACBoxGeometry;
begin
  Result.Outer := AOuter;
  Result.Inner := AOuter.Inset(AWidths);
  Result.HasBorder := not AOuter.Empty and
    ((NonNegative(AWidths.Left) > 0) or (NonNegative(AWidths.Top) > 0) or
     (NonNegative(AWidths.Right) > 0) or (NonNegative(AWidths.Bottom) > 0));
end;

function TDACBoxGeometry.Content(const APadding: TRectF): TRectF;
begin
  Result := Inner.Inset(APadding).Bounds;
end;

end.
