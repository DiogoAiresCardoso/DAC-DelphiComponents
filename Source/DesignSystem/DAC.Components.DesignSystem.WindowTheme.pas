unit DAC.Components.DesignSystem.WindowTheme;

interface

uses
  System.UITypes,
  DAC.Components.DesignSystem.Theme;

type
  TDACWindowPalette = record
    Background, Title, Border, Surround, Glyph, DisabledGlyph: TAlphaColor;
    Hover, Pressed, Danger, OnDanger: TAlphaColor;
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
  Result.Background := T.ContainerHeaderBackground;
  Result.Surround := T.ContainerSuiteBackground;
  Result.Title := T.ContainerTitle;
  Result.Border := T.ContainerSuiteBorder;
  if AActive then
  begin
    Result.Background := Mix(Result.Background, T.InputFocus, 8);
    Result.Border := Mix(Result.Border, T.InputFocus, 28);
  end
  else
  begin
    Result.Background := Mix(Result.Background, T.ContainerSuiteBackground, 60);
    Result.Title := Mix(Result.Title, Result.Background, 28);
  end;
  Result.Glyph := Result.Title;
  Result.DisabledGlyph := T.InputDisabledText;
  Result.Hover := Mix(Result.Background, T.InputFocus, 19);
  Result.Pressed := Mix(Result.Background, T.InputFocus, 34);
  Result.Danger := T.ButtonDangerBackground;
  Result.OnDanger := T.ButtonDangerText;
end;

end.
