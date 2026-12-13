unit DAC.Components.TitleBarLayout;

interface

uses
  System.Types;

type
  TDACWindowMode = (dwmSystem, dwmObserve, dwmNative, dwmSkia);
  TDACBarAction = (tbaNone, tbaMinimize, tbaMaximize, tbaHelp, tbaClose, tbaTheme);
  TDACBarActions = set of TDACBarAction;
  TDACButtonRects = array[TDACBarAction] of TRect;

  // All rectangles share one physical-pixel coordinate system. Empty
  // regions neither draw nor take part in hit testing.
  TDACTitleLayout = record
    Bounds, TextRect, IconRect, LogoRect: TRect;
    Buttons: TDACButtonRects;
    Dpi: Integer;
    RTL: Boolean;
    class function ExpandedHeight(ANativeHeight: Integer): Integer; static;
    class function Prepare(const ABounds: TRect; ADpi: Integer;
      const AActions: TDACBarActions; AIcon, ARTL: Boolean;
      ALogoWidth: Integer = 0): TDACTitleLayout; static;
    function ActionAt(const P: TPoint): TDACBarAction;
  end;

implementation

uses
  System.Math;

class function TDACTitleLayout.ExpandedHeight(ANativeHeight: Integer): Integer;
begin
  // The native measurement already includes the actual window DPI.
  Result := (Max(0, ANativeHeight) * 7 + 2) div 5;
end;

class function TDACTitleLayout.Prepare(const ABounds: TRect; ADpi: Integer;
  const AActions: TDACBarActions; AIcon, ARTL: Boolean;
  ALogoWidth: Integer): TDACTitleLayout;
var
  A: TDACBarAction;
  X, W, N, H, Gap, IconSize, Y: Integer;
  function Px(V: Integer): Integer;
  begin
    Result := Round(V * (ADpi / 96));
  end;
  procedure Mirror(var R: TRect);
  var
    Left: Integer;
  begin
    if R.IsEmpty then Exit;
    Left := R.Left;
    R.Left := ABounds.Right - (R.Right - ABounds.Left);
    R.Right := ABounds.Right - (Left - ABounds.Left);
  end;
begin
  Result := Default(TDACTitleLayout);
  if ABounds.IsEmpty then Exit;
  ADpi := EnsureRange(ADpi, 48, 960);
  Result.Dpi := ADpi;
  Result.RTL := ARTL;
  Result.Bounds := ABounds;
  H := ABounds.Height;
  Gap := Min(Px(14), ABounds.Width div 8);
  N := 0;
  for A := tbaMinimize to tbaClose do
    if A in AActions then Inc(N);
  W := Min(Px(46), ABounds.Width div Max(1, N));
  X := ABounds.Right;
  for A := tbaClose downto tbaMinimize do
    if A in AActions then
    begin
      Result.Buttons[A] := Rect(X-W, ABounds.Top, X, ABounds.Bottom);
      Dec(X, W);
    end;
  // Native commands keep their full target even on very narrow windows.
  if (tbaTheme in AActions) and (X - ABounds.Left >= Px(195)) then
  begin
    Result.Buttons[tbaTheme] := Rect(X-Px(48), ABounds.Top, X, ABounds.Bottom);
    Dec(X, Px(48));
  end;
  IconSize := Min(Px(16), H - Px(4));
  Y := ABounds.Top + (H - IconSize) div 2;
  if ALogoWidth > 0 then
  begin
    W := Round(EnsureRange(ALogoWidth, 1, 256) * IconSize / 16);
    if (IconSize > 0) and (X - ABounds.Left >= W + Gap + Px(70)) then
    begin
      Result.LogoRect := Rect(ABounds.Left+Gap, Y, ABounds.Left+Gap+W, Y+IconSize);
      Inc(Gap, W+Px(24));
    end;
  end
  else if AIcon and (IconSize > 0) and (X - ABounds.Left >= IconSize + Gap * 3) then
  begin
    Result.IconRect := Rect(ABounds.Left + Gap, Y, ABounds.Left + Gap + IconSize, Y + IconSize);
    Inc(Gap, IconSize + Px(8));
  end;
  if X - Px(6) > ABounds.Left + Gap then
    Result.TextRect := Rect(ABounds.Left + Gap, ABounds.Top, X - Px(6), ABounds.Bottom);
  if ARTL then
  begin
    Mirror(Result.IconRect);
    Mirror(Result.LogoRect);
    Mirror(Result.TextRect);
    for A := tbaMinimize to High(TDACBarAction) do Mirror(Result.Buttons[A]);
  end;
end;

function TDACTitleLayout.ActionAt(const P: TPoint): TDACBarAction;
var
  A: TDACBarAction;
begin
  for A := tbaMinimize to High(TDACBarAction) do
    if Buttons[A].Contains(P) then Exit(A);
  Result := tbaNone;
end;

end.
