unit DAC.Components.DesignSystem.WindowTheme;

interface

uses
  System.UITypes,
  DAC.Components.DesignSystem.Theme;

type
  TDACWindowPalette = record
    Background, Title, Border, Surround, Glyph, DisabledGlyph: TAlphaColor;
    Hover, Pressed, Danger, OnDanger: TAlphaColor;
    Logo, Divider: TAlphaColor;
    Dark: Boolean;
    Family: string;
    class function Resolve(AMode: TDACThemeMode; AActive: Boolean): TDACWindowPalette; static;
  end;

implementation

uses
  DAC.Components.DesignSystem.ComponentStyle,
  DAC.Components.DesignSystem.ControlTokens;

function Mix(A, B: TAlphaColor; W: Integer): TAlphaColor;
var
  I, Shift: Integer;
begin
  Result := TAlphaColor($FF000000);
  for I := 0 to 2 do
  begin
    Shift := I * 8;
    Result := Result or TAlphaColor((((Integer((A shr Shift) and 255) * (100-W)) +
      Integer((B shr Shift) and 255) * W + 50) div 100) shl Shift);
  end;
end;

class function TDACWindowPalette.Resolve(AMode: TDACThemeMode;
  AActive: Boolean): TDACWindowPalette;
var
  T: TDACControlTokens;
begin
  T := TDACComponentStyle.Resolve(AMode).Tokens.Controls;
  Result.Family := TDACComponentStyle.FontFamily;
  Result.Dark := TDACThemeManager.ResolveMode(AMode) = dtmDark;
  Result.Surround := T.ContainerSuiteBackground;
  if Result.Dark then
  begin
    Result.Background := $FF006B49;
    if not AActive then Result.Background := Mix(Result.Background, Result.Surround, 18);
    Result.Title := $FFFFFFFF;
    Result.Logo := Result.Title;
    Result.Border := Mix(Result.Background, Result.Surround, 30);
    Result.Divider := Mix(Result.Background, Result.Title, 55);
    Result.Hover := Mix(Result.Background, Result.Title, 14);
    Result.Pressed := Mix(Result.Background, Result.Title, 25);
  end
  else
  begin
    Result.Background := $FFFFFFFF;
    Result.Title := T.ContainerTitle;
    Result.Logo := $FF00714D;
    Result.Border := T.ContainerSuiteBorder;
    Result.Divider := Mix(Result.Background, Result.Title, 30);
    Result.Hover := Mix(Result.Background, Result.Logo, 10);
    Result.Pressed := Mix(Result.Background, Result.Logo, 20);
  end;
  if not AActive then Result.Title := Mix(Result.Title, Result.Background, 18);
  Result.Glyph := Result.Title;
  Result.DisabledGlyph := Mix(Result.Background, Result.Title, 44);
  Result.Danger := T.ButtonDangerBackground;
  Result.OnDanger := T.ButtonDangerText;
end;

end.
