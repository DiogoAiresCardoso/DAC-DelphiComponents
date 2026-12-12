unit DAC.Components.WindowDwm;

interface

uses
  Winapi.Windows, DAC.Components.DesignSystem.WindowTheme;

type
  TDACDwmWrite = function(W: HWND; Attribute: DWORD; Value: Pointer;
    Size: DWORD): HRESULT; stdcall;

  TDACWindowDwm = record
  private
    FWindow: HWND;
    FWrite: TDACDwmWrite;
    FSaved: array[0..2] of COLORREF;
    FChanged: set of 0..2;
    FCustom: Boolean;
    FPolicy: DWORD;
  public
    procedure Attach(AWindow: HWND; AWrite: TDACDwmWrite = nil);
    function ApplyColors(const APalette: TDACWindowPalette): Boolean;
    function UseCustomFrame: Boolean;
    procedure Restore;
  end;

function DACWindowHighContrast: Boolean;
function DACWindowDpi(W: HWND): Integer;

implementation

uses
  Winapi.DwmApi, DAC.Components.DesignSystem.ColorTokens;

const
  // Windows 11 attributes absent from the Tokyo headers.
  DWMWA_BORDER_COLOR = 34;
  DWMWA_CAPTION_COLOR = 35;
  DWMWA_TEXT_COLOR = 36;
  ColorAttributes: array[0..2] of DWORD =
    (DWMWA_CAPTION_COLOR, DWMWA_TEXT_COLOR, DWMWA_BORDER_COLOR);
  ColorDefault = $FFFFFFFF;

function DACWindowHighContrast: Boolean;
var
  HC: THighContrast;
begin
  HC := Default(THighContrast);
  HC.cbSize := SizeOf(HC);
  Result := not SystemParametersInfo(SPI_GETHIGHCONTRAST, HC.cbSize, @HC, 0)
    or ((HC.dwFlags and HCF_HIGHCONTRASTON) <> 0);
end;

function DACWindowDpi(W: HWND): Integer;
type
  TDpiForWindow = function(AWindow: HWND): UINT; stdcall;
var
  Proc: TDpiForWindow;
  DC: HDC;
begin
  @Proc := GetProcAddress(GetModuleHandle('user32.dll'), 'GetDpiForWindow');
  if Assigned(Proc) then
  begin
    Result := Proc(W);
    if Result > 0 then Exit;
  end;
  DC := GetDC(W);
  try
    Result := GetDeviceCaps(DC, LOGPIXELSY);
    if Result = 0 then Result := 96;
  finally
    if DC <> 0 then ReleaseDC(W, DC);
  end;
end;

procedure TDACWindowDwm.Attach(AWindow: HWND; AWrite: TDACDwmWrite);
begin
  FWindow := AWindow;
  FWrite := AWrite;
  if not Assigned(FWrite) then FWrite := DwmSetWindowAttribute;
end;

function TDACWindowDwm.ApplyColors(const APalette: TDACWindowPalette): Boolean;
var
  Values: array[0..2] of COLORREF;
  I: Integer;
begin
  Result := False;
  Values[0] := TDACComponentColors.ToVclColor(APalette.Background);
  Values[1] := TDACComponentColors.ToVclColor(APalette.Title);
  Values[2] := TDACComponentColors.ToVclColor(APalette.Border);
  for I := 0 to 2 do
  begin
    if not (I in FChanged) then
      if DwmGetWindowAttribute(FWindow, ColorAttributes[I], @FSaved[I], SizeOf(COLORREF)) < 0 then
        FSaved[I] := ColorDefault;
    if FWrite(FWindow, ColorAttributes[I], @Values[I], SizeOf(COLORREF)) >= 0 then
      Include(FChanged, I)
    else if I < 2 then
    begin
      // Caption and text are a pair. The outer border is optional.
      Restore;
      Exit;
    end;
  end;
  Result := True;
end;

function TDACWindowDwm.UseCustomFrame: Boolean;
var
  Policy: DWORD;
begin
  if FCustom then Exit(True);
  if DwmGetWindowAttribute(FWindow, DWMWA_NCRENDERING_POLICY,
      @FPolicy, SizeOf(FPolicy)) < 0 then FPolicy := DWMNCRP_USEWINDOWSTYLE;
  Policy := DWMNCRP_DISABLED;
  FCustom := FWrite(FWindow, DWMWA_NCRENDERING_POLICY,
    @Policy, SizeOf(Policy)) >= 0;
  Result := FCustom;
end;

procedure TDACWindowDwm.Restore;
var
  I: Integer;
begin
  if FCustom then
  begin
    FCustom := False;
    FWrite(FWindow, DWMWA_NCRENDERING_POLICY, @FPolicy, SizeOf(FPolicy));
  end;
  for I := 2 downto 0 do
    if I in FChanged then
    begin
      Exclude(FChanged, I);
      FWrite(FWindow, ColorAttributes[I], @FSaved[I], SizeOf(COLORREF));
    end;
end;

end.
