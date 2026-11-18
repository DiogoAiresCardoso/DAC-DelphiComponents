unit DAC.Components.Controls.Backdrop.Window;

interface

uses
  System.Classes,
  System.Skia,
  System.Types,
  System.UITypes,
  Winapi.Messages,
  Winapi.Windows,
  Vcl.Controls,
  Vcl.Forms,
  Vcl.Skia,
  DAC.Components.Controls.Backdrop.Types,
  DAC.Components.Skia.Renderer;

type
  TDACBackdropWindow = class(TCustomForm)
  private
    FPaintBox: TSkPaintBox;
    FRenderer: TDACSkiaRenderer;
    FMaskColor: TAlphaColor;
    FNativeCornerPreference: Integer;
    procedure Draw(Sender: TObject; const ACanvas: ISkCanvas;
      const ADest: TRectF; const AOpacity: Single);
    procedure WMMouseActivate(var AMessage: TWMMouseActivate); message WM_MOUSEACTIVATE;
  protected
    procedure CreateParams(var Params: TCreateParams); override;
  public
    constructor CreateMask(const ARequest: TDACBackdropRequest);
    destructor Destroy; override;
    procedure HideMask;
    procedure ShowMask(const ABounds: TRect);
  end;

implementation

uses
  Winapi.DwmApi, DAC.Components.DesignSystem.ColorTokens,
  DAC.Components.DesignSystem.OpacityTokens;

constructor TDACBackdropWindow.CreateMask(const ARequest: TDACBackdropRequest);
begin
  inherited CreateNew(nil);
  BorderStyle := bsNone;
  FormStyle := fsNormal;
  Position := poDesigned;
  StyleElements := [];
  Color := ARequest.Color;
  FMaskColor := TDACComponentColors.FromVclColor(ARequest.Color);
  PopupMode := pmExplicit;
  PopupParent := ARequest.HostWindow;
  if (ARequest.TargetControl = ARequest.HostWindow) and ARequest.HostWindow.HandleAllocated then
    DwmGetWindowAttribute(ARequest.HostWindow.Handle, 33, @FNativeCornerPreference,
      SizeOf(FNativeCornerPreference));
  AlphaBlend := True;
  AlphaBlendValue := ARequest.Opacity;
  FRenderer := TDACSkiaRenderer.Create;
  FPaintBox := TSkPaintBox.Create(Self);
  FPaintBox.Parent := Self;
  FPaintBox.Align := alClient;
  FPaintBox.OnDraw := Draw;
end;

destructor TDACBackdropWindow.Destroy;
begin
  HideMask;
  FPaintBox.Free;
  FRenderer.Free;
  inherited;
end;

procedure TDACBackdropWindow.CreateParams(var Params: TCreateParams);
begin
  inherited;
  Params.WindowClass.Style := Params.WindowClass.Style and not CS_DROPSHADOW;
  Params.ExStyle := (Params.ExStyle or WS_EX_TOOLWINDOW or WS_EX_NOACTIVATE)
    and not WS_EX_APPWINDOW;
end;

procedure TDACBackdropWindow.Draw(Sender: TObject; const ACanvas: ISkCanvas;
  const ADest: TRectF; const AOpacity: Single);
begin
  ACanvas.Clear(TAlphaColorRec.Null);
  FRenderer.FillRoundRect(ACanvas, ADest, FMaskColor, 0, DACOpacityOpaque);
end;

procedure TDACBackdropWindow.HideMask;
begin
  if HandleAllocated then ShowWindow(Handle, SW_HIDE);
end;

procedure TDACBackdropWindow.ShowMask(const ABounds: TRect);
var
  LNativeBounds: TRect;
begin
  HandleNeeded;
  if FNativeCornerPreference in [2, 3] then
    DwmSetWindowAttribute(Handle, 33, @FNativeCornerPreference, SizeOf(FNativeCornerPreference));
  GetWindowRect(Handle, LNativeBounds);
  if (LNativeBounds <> ABounds) or not IsWindowVisible(Handle) then
  begin
    { Deliberately use the native visibility path: TCustomForm.Show also
      performs activation/focus work, which a passive mask must never do. }
    SetWindowPos(Handle, 0, ABounds.Left, ABounds.Top, ABounds.Width,
      ABounds.Height, SWP_NOACTIVATE or SWP_NOZORDER or SWP_SHOWWINDOW);
    FPaintBox.Redraw;
  end;
end;

procedure TDACBackdropWindow.WMMouseActivate(var AMessage: TWMMouseActivate);
begin
  AMessage.Result := MA_NOACTIVATE;
end;

end.
