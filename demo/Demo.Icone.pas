unit Demo.Icone;

interface

procedure AplicarIconeDaGaleria;

implementation

uses
  System.Skia,
  System.Types,
  Vcl.Forms,
  Winapi.Windows,
  DAC.Components.DesignSystem.ComponentStyle,
  DAC.Components.DesignSystem.Theme,
  DAC.Components.Skia.RasterSurface;

procedure AplicarIconeDaGaleria;
const
  Size = 32;
var
  Buffer: TDACRasterSurface;
  Paint: ISkPaint;
  Path: ISkPathBuilder;
  Info: TIconInfo;
  Mask: array[0..Size-1] of Cardinal;
  Icon: HICON;
begin
  // The window manager always preserves the calling application's own icon.
  Buffer := TDACRasterSurface.Create;
  try
    Buffer.EnsureSize(Size, Size);
    Buffer.Surface.Canvas.Clear(0);
    Paint := TSkPaint.Create;
    Paint.AntiAlias := True;
    Paint.Color := TDACComponentStyle.Resolve(dtmLight).Tokens.Controls.InputFocus;
    Buffer.Surface.Canvas.DrawRoundRect(RectF(0, 0, Size, Size), 9, 9, Paint);
    Path := TSkPathBuilder.Create;
    Path.MoveTo(8, 6);
    Path.LineTo(15, 6);
    Path.CubicTo(29, 6, 29, 26, 15, 26);
    Path.LineTo(8, 26);
    Path.Close;
    Path.MoveTo(13, 10);
    Path.LineTo(13, 22);
    Path.LineTo(15, 22);
    Path.CubicTo(23, 22, 23, 10, 15, 10);
    Path.Close;
    Paint.Color := TDACComponentStyle.Resolve(dtmLight).Tokens.Controls.ContainerSuiteBackground;
    Buffer.Surface.Canvas.DrawPath(Path.Snapshot, Paint);
    Info := Default(TIconInfo);
    Info.fIcon := True;
    Info.hbmColor := CopyImage(GetCurrentObject(Buffer.BeginNativeText, OBJ_BITMAP),
      IMAGE_BITMAP, Size, Size, LR_CREATEDIBSECTION);
    if Info.hbmColor = 0 then Exit;
    try
      FillChar(Mask, SizeOf(Mask), 0);
      Info.hbmMask := CreateBitmap(Size, Size, 1, 1, @Mask);
      if Info.hbmMask = 0 then Exit;
      try
        Icon := CreateIconIndirect(Info);
        if Icon <> 0 then Application.Icon.Handle := Icon;
      finally
        DeleteObject(Info.hbmMask);
      end;
    finally
      DeleteObject(Info.hbmColor);
    end;
  finally
    Buffer.Free;
  end;
end;

end.
