unit DAC.Components.Skia.TitleBarPainter;

interface

uses
  System.Skia,
  DAC.Components.TitleBarLayout,
  DAC.Components.DesignSystem.WindowTheme,
  DAC.Components.Skia.Renderer;

type
  TDACTitleBarPainter = class sealed
  public
    class procedure Draw(const C: ISkCanvas; R: TDACSkiaRenderer;
      const Layout: TDACTitleLayout; const Palette: TDACWindowPalette;
      const Disabled: TDACBarActions; Hot, Pressed: TDACBarAction;
      Maximized: Boolean); static;
  end;

implementation

uses
  System.Math,
  System.Types,
  System.UITypes;

class procedure TDACTitleBarPainter.Draw(const C: ISkCanvas; R: TDACSkiaRenderer;
  const Layout: TDACTitleLayout; const Palette: TDACWindowPalette;
  const Disabled: TDACBarActions; Hot, Pressed: TDACBarAction;
  Maximized: Boolean);
var
  A: TDACBarAction;
  Box: TRect;
  Face: TRectF;
  Ink, Fill: TAlphaColor;
  X, Y, D, S, Weight: Single;
  procedure Line(X1, Y1, X2, Y2: Single);
  begin
    R.DrawLine(C, PointF(X1, Y1), PointF(X2, Y2), Ink, Weight);
  end;
begin
  S := Layout.Dpi / 96;
  C.Clear(Palette.Background);
  Weight := Max(1.0, S * 1.15);
  R.FillRoundRect(C, RectF(0, Layout.Bounds.Bottom - Max(1, Round(S)),
    Layout.Bounds.Right, Layout.Bounds.Bottom), Palette.Border, 0);
  for A := tbaMinimize to tbaClose do
  begin
    Box := Layout.Buttons[A];
    if Box.IsEmpty then Continue;
    Ink := Palette.Glyph;
    if A in Disabled then Ink := Palette.DisabledGlyph
    else if (A = Hot) and (Pressed in [tbaNone, A]) then
    begin
      if A = tbaClose then
      begin
        Fill := Palette.Danger;
        Ink := Palette.OnDanger;
      end
      else if A = Pressed then Fill := Palette.Pressed
      else Fill := Palette.Hover;
      Face := RectF(Box.Left + 3*S, Box.Top + 3*S, Box.Right - 3*S, Box.Bottom - 3*S);
      R.FillRoundRect(C, Face, Fill, 6*S);
    end;
    X := Box.CenterPoint.X + 0.5;
    Y := Box.CenterPoint.Y + 0.5;
    if (A = Pressed) and (A = Hot) then Y := Y + S;
    D := Min(Round(5*S), Min(Box.Width, Box.Height) div 3);
    if D < 1 then Continue;
    case A of
      tbaMinimize: Line(X-D, Y, X+D, Y);
      tbaMaximize:
        if Maximized then
        begin
          R.StrokeRoundRect(C, RectF(X-D,Y-D+2*S,X+D-2*S,Y+D), Ink, S, Weight);
          Line(X-D+2*S, Y-D+2*S, X-D+2*S, Y-D);
          Line(X-D+2*S, Y-D, X+D, Y-D);
          Line(X+D, Y-D, X+D, Y+D-2*S);
          Line(X+D, Y+D-2*S, X+D-2*S, Y+D-2*S);
        end
        else R.StrokeRoundRect(C, RectF(X-D,Y-D,X+D,Y+D), Ink, S, Weight);
      tbaClose:
        begin
          Line(X-D, Y-D, X+D, Y+D);
          Line(X-D, Y+D, X+D, Y-D);
        end;
    end;
  end;
end;

end.
