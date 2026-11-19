program DACQuickPeriodPickerTests;

{$APPTYPE CONSOLE}

uses
  System.Classes, System.DateUtils, System.SysUtils, System.Types, System.TypInfo,
  Winapi.Messages, Winapi.Windows,
  Vcl.ComCtrls, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls,
  DAC.Components.Controls.Button,
  DAC.Components.Controls.DateTimePicker,
  DAC.Components.Controls.QuickPeriodPicker,
  DAC.Components.Controls.QuickPeriodPickerPopup,
  DAC.Components.Controls.Register,
  DAC.Components.DesignSystem.ColorTokens,
  DAC.Components.DesignSystem.ComponentStyle,
  DAC.Components.DesignSystem.IconAssets,
  DAC.Components.DesignSystem.Theme;

type
  TPeriodProbe = class
  public
    Count: Integer;
    FieldChanges: Integer;
    Kind: TDACQuickPeriodKind;
    procedure FieldChanged(Sender: TObject);
    procedure Selected(Sender: TObject; AKind: TDACQuickPeriodKind;
      const AStartDate, AEndDate: TDateTime);
  end;

  EDateWriteFault = class(Exception);

  TDateWriteFault = class
  public
    Original: TWndMethod;
    Armed: Boolean;
    procedure FailNextWrite(var AMessage: TMessage);
  end;

procedure Check(ACondition: Boolean; const ADescription: string);
begin
  if not ACondition then
    raise Exception.Create(ADescription);
end;

procedure TPeriodProbe.FieldChanged(Sender: TObject);
begin
  Inc(FieldChanges);
end;

procedure TPeriodProbe.Selected(Sender: TObject; AKind: TDACQuickPeriodKind;
  const AStartDate, AEndDate: TDateTime);
var
  LQuick: TDACQuickPeriodPicker;
begin
  LQuick := TDACQuickPeriodPicker(Sender);
  Check(not LQuick.UpdatingPickers, 'UpdatingPickers set during selection event');
  Check(LQuick.StartDatePicker.DateTime = AStartDate, 'Stale start in selection event');
  Check(LQuick.EndDatePicker.DateTime = AEndDate, 'Stale end in selection event');
  Kind := AKind;
  Inc(Count);
end;

procedure TDateWriteFault.FailNextWrite(var AMessage: TMessage);
begin
  if Armed and (AMessage.Msg = WM_SETTEXT) then
  begin
    Armed := False;
    raise EDateWriteFault.Create('Injected date write failure');
  end;
  Original(AMessage);
end;

procedure Pump;
begin
  Application.ProcessMessages;
  Sleep(10);
  Application.ProcessMessages;
end;

procedure Key(AKey: Word; AShift: Boolean = False);
var
  LWindow: HWND;
  LOriginal, LModified: TKeyboardState;
begin
  LWindow := GetFocus;
  Check(LWindow <> 0, 'No window has keyboard focus');
  if AShift then
  begin
    GetKeyboardState(LOriginal);
    LModified := LOriginal;
    LModified[VK_SHIFT] := $80;
    SetKeyboardState(LModified);
  end;
  try
    PostMessage(LWindow, WM_KEYDOWN, AKey, 0);
    PostMessage(LWindow, WM_KEYUP, AKey, 0);
    Pump;
  finally
    if AShift then
      SetKeyboardState(LOriginal);
  end;
end;

procedure Click(const AControl: TWinControl);
var
  LPoint: LPARAM;
begin
  LPoint := MakeLParam(AControl.Width div 2, AControl.Height div 2);
  SendMessage(AControl.Handle, WM_LBUTTONDOWN, MK_LBUTTON, LPoint);
  SendMessage(AControl.Handle, WM_LBUTTONUP, 0, LPoint);
  Pump;
end;

function FindPopup(AQuick: TDACQuickPeriodPicker): TDACQuickPeriodPickerPopup;
var
  I: Integer;
begin
  for I := 0 to AQuick.ComponentCount - 1 do
    if AQuick.Components[I] is TDACQuickPeriodPickerPopup then
      Exit(TDACQuickPeriodPickerPopup(AQuick.Components[I]));
  Result := nil;
end;

function FindButton(APopup: TForm; const ACaption: string): TDACButton;
var
  I: Integer;
begin
  for I := 0 to APopup.ControlCount - 1 do
    if (APopup.Controls[I] is TDACButton) and
      (TDACButton(APopup.Controls[I]).Caption = ACaption) then
      Exit(TDACButton(APopup.Controls[I]));
  raise Exception.Create('Popup button missing: ' + ACaption);
end;

function AddDate(AForm: TForm; const AName: string; ALeft: Integer): TDACDateTimePicker;
begin
  Result := TDACDateTimePicker.Create(AForm);
  Result.Name := AName;
  Result.Parent := AForm;
  Result.SetBounds(ALeft, 12, 140, 48);
  Result.FormatString := 'dd/MM/yyyy';
  Result.AllowNull := True;
  Result.IsNull := True;
end;

procedure RunContract;
var
  LForm, LLoaded: TForm;
  LStart, LEnd: TDACDateTimePicker;
  LQuick, LLoadedQuick: TDACQuickPeriodPicker;
  LStream: TMemoryStream;
  LProbe: TPeriodProbe;
  LFault: TDateWriteFault;
  LPartial: string;
  LEndBefore: TDateTime;
begin
  LQuick := TDACQuickPeriodPicker.Create(nil);
  try
    Check(not LQuick.HandleAllocated, 'Quick picker allocated a window before parenting');
    Check((LQuick.Kind = mbkGhost) and LQuick.ShowIcon and LQuick.TabStop,
      'Wrong button defaults');
    Check(GetPropInfo(LQuick.ClassInfo, 'StartDatePicker') <> nil, 'StartDatePicker RTTI');
    Check(GetPropInfo(LQuick.ClassInfo, 'EndDatePicker') <> nil, 'EndDatePicker RTTI');
    Check(GetPropInfo(LQuick.ClassInfo, 'OnPeriodSelected') <> nil, 'OnPeriodSelected RTTI');
  finally
    LQuick.Free;
  end;

  LForm := TForm.CreateNew(nil);
  LLoaded := TForm.CreateNew(nil);
  LStream := TMemoryStream.Create;
  LProbe := TPeriodProbe.Create;
  try
    LStart := AddDate(LForm, 'DateStart', 12);
    LEnd := AddDate(LForm, 'DateEnd', 160);
    LQuick := TDACQuickPeriodPicker.Create(LForm);
    LQuick.Name := 'QuickPeriod';
    LQuick.Parent := LForm;
    LQuick.StartDatePicker := LStart;
    LQuick.EndDatePicker := LEnd;
    LQuick.OnPeriodSelected := LProbe.Selected;
    LStart.OnChange := LProbe.FieldChanged;
    LEnd.OnChange := LProbe.FieldChanged;

    LStart.DateTime := EncodeDate(2026, 10, 1);
    LStart.EditControl.EditText := '01/10/20__';
    LPartial := LStart.EditControl.EditText;
    LEndBefore := LEnd.DateTime;
    LFault := TDateWriteFault.Create;
    try
      LFault.Original := LEnd.EditControl.WindowProc;
      LFault.Armed := True;
      LEnd.EditControl.WindowProc := LFault.FailNextWrite;
      try
        LQuick.SelectMonth(2027, 2);
        raise Exception.Create('Expected the second date write to fail');
      except
        on EDateWriteFault do
          Check((LStart.DateTime = EncodeDate(2026, 10, 1)) and
            (LStart.EditControl.EditText = LPartial) and
            (LEnd.DateTime = LEndBefore) and LEnd.IsNull and
            (LProbe.Count = 0) and not LQuick.UpdatingPickers, 'Incomplete rollback');
      end;
    finally
      LEnd.EditControl.WindowProc := LFault.Original;
      LFault.Free;
    end;

    LQuick.SelectMonth(2027, 2);
    Check((LStart.DateTime = EncodeDate(2027, 2, 1)) and
      (LEnd.DateTime = EncodeDate(2027, 2, 28)), 'February 2027');
    LQuick.SelectMonth(2028, 2);
    Check(LEnd.DateTime = EncodeDate(2028, 2, 29), 'Leap February 2028');
    LQuick.SelectMonth(2028, 2);
    Check((LProbe.Count = 2) and (LProbe.Kind = qpkMonth), 'Repeated month event');
    LQuick.SelectMonth(2026, 11);
    Check((LStart.DateTime = EncodeDate(2026, 11, 1)) and
      (LEnd.DateTime = EncodeDate(2026, 11, 30)), 'Full month with future end');
    LQuick.SelectYear(1);
    Check((LStart.DateTime = EncodeDate(1, 1, 1)) and
      (LEnd.DateTime = EncodeDate(1, 12, 31)), 'First civil year');
    LQuick.SelectYear(9999);
    Check((LStart.DateTime = EncodeDate(9999, 1, 1)) and
      (LEnd.DateTime = EncodeDate(9999, 12, 31)), 'Last civil year');
    LQuick.SelectMonth(9999, 12);
    Check(LEnd.DateTime = EncodeDate(9999, 12, 31), 'Last civil month');
    LQuick.SelectMonth(2028, 13);
    LQuick.SelectYear(0);
    LEnd.ReadOnly := True;
    LQuick.SelectYear(2026);
    LEnd.ReadOnly := False;
    LEnd.Enabled := False;
    LQuick.SelectYear(2026);
    LEnd.Enabled := True;
    LEnd.Loading := True;
    LQuick.SelectYear(2026);
    LEnd.Loading := False;
    LEnd.PickerKind := dtkTime;
    LQuick.SelectYear(2026);
    LEnd.PickerKind := dtkDate;
    LQuick.EndDatePicker := LStart;
    LQuick.SelectYear(2026);
    LQuick.EndDatePicker := nil;
    LQuick.SelectYear(2026);
    Check((LProbe.Count = 6) and (LProbe.FieldChanges = 0) and
      (LStart.DateTime = EncodeDate(9999, 12, 1)), 'Invalid inputs wrote or notified');

    LQuick.EndDatePicker := LEnd;
    LQuick.OnPeriodSelected := nil;
    LStart.OnChange := nil;
    LEnd.OnChange := nil;
    LStream.WriteComponent(LForm);
    LStream.Position := 0;
    LStream.ReadComponent(LLoaded);
    LLoadedQuick := TDACQuickPeriodPicker(LLoaded.FindComponent('QuickPeriod'));
    Check((LLoadedQuick <> nil) and
      (LLoadedQuick.StartDatePicker = LLoaded.FindComponent('DateStart')) and
      (LLoadedQuick.EndDatePicker = LLoaded.FindComponent('DateEnd')),
      'Date targets did not survive DFM streaming');
    Writeln('PASS programmatic selection, RTTI and streaming');
  finally
    LProbe.Free;
    LStream.Free;
    LLoaded.Free;
    LForm.Free;
  end;
end;

procedure RunPopup(AMode: TDACThemeMode; ADpi: Integer);
var
  LForm: TForm;
  LPopup: TDACQuickPeriodPickerPopup;
  LQuick: TDACQuickPeriodPicker;
  LStart, LEnd: TDACDateTimePicker;
  LOutside: TEdit;
  LProbe: TPeriodProbe;
  LYear, LJan, LFeb, LJun, LYearAction: TDACButton;
  LPrevious, LNext, LYearCell: TDACButton;
  LWork, LAnchor, LBounds, LYearBounds: TRect;
  LPartial: string;
  I: Integer;
  LDC: HDC;
  LSurfacePixel: COLORREF;
  LOtherMode: TDACThemeMode;
  LFormat: TFormatSettings;
begin
  Writeln(Format('RUN theme %d at %d DPI', [Ord(AMode), ADpi]));
  TDACThemeManager.SetApplicationMode(AMode);
  LForm := TForm.CreateNew(nil);
  LProbe := TPeriodProbe.Create;
  try
    LForm.Position := poDesigned;
    LForm.BorderStyle := bsNone;
    LWork := Screen.PrimaryMonitor.WorkareaRect;
    LForm.SetBounds(LWork.Right - 460, LWork.Bottom - 105, 460, 105);
    LStart := AddDate(LForm, 'DateStart', 12);
    LEnd := AddDate(LForm, 'DateEnd', 156);
    LQuick := TDACQuickPeriodPicker.Create(LForm);
    LQuick.Parent := LForm;
    LQuick.SetBounds(306, 12, 150, 32);
    LQuick.StartDatePicker := LStart;
    LQuick.EndDatePicker := LEnd;
    LQuick.ThemeMode := AMode;
    LQuick.OnPeriodSelected := LProbe.Selected;
    LOutside := TEdit.Create(LForm);
    LOutside.Parent := LForm;
    LOutside.SetBounds(12, 70, 120, 24);
    LForm.Show;
    Pump;
    LForm.ScaleForPPI(ADpi);
    LForm.SetBounds(LWork.Right - LForm.Width, LWork.Bottom - LForm.Height,
      LForm.Width, LForm.Height);
    LEnd.DateTime := EncodeDate(2026, 10, 19);
    LStart.DateTime := EncodeDate(2025, 10, 1);
    LStart.SetFocus;
    LStart.EditControl.EditText := '01/10/20__';
    LPartial := LStart.EditControl.EditText;
    Click(LQuick);
    LPopup := FindPopup(LQuick);
    Check((LPopup <> nil) and LPopup.Visible, 'Click with incomplete date did not open popup');
    Check(LStart.EditControl.EditText = LPartial, 'Opening rewrote pending input');
    Check(LPopup.Color = TDACComponentColors.ToVclColor(
      TDACComponentStyle.Resolve(AMode).Tokens.Controls.DateTimePopupBackground), 'Popup theme');
    GetWindowRect(LQuick.Handle, LAnchor);
    GetWindowRect(LPopup.Handle, LBounds);
    Check((LBounds.Left >= LWork.Left) and (LBounds.Right <= LWork.Right) and
      (LBounds.Top >= LWork.Top) and (LBounds.Bottom <= LAnchor.Top), 'Popup above/bounds');
    Check(LBounds.Width = MulDiv(Round(TDACComponentStyle.Resolve(AMode)
      .Tokens.Controls.DateTimePopupWidth), ADpi, 96), 'Popup width did not scale');
    LYear := FindButton(LPopup, '2026');
    Check(LYear.Focused, 'Initial focus should be on year for a free range');
    Check(LYear.ShowIcon and (LYear.IconKind = mikChevronDown) and
      (LYear.IconPosition = mipRight), 'The month header lacks the DAC year chevron');

    Key(VK_TAB);
    Check((LPopup.ActiveControl is TDACButton) and
      (LPopup.ActiveControl.Tag = 1), 'Tab from year did not focus next year');
    LNext := TDACButton(LPopup.ActiveControl);
    Key(VK_TAB, True);
    Check(LYear.Focused, 'Shift+Tab did not return focus to year');
    Key(VK_TAB, True);
    Check((LPopup.ActiveControl is TDACButton) and
      (LPopup.ActiveControl.Tag = -1), 'Tab did not reach previous year');
    LPrevious := TDACButton(LPopup.ActiveControl);
    Key(VK_TAB);

    LFormat := TFormatSettings.Create;
    LJan := FindButton(LPopup, LFormat.ShortMonthNames[1]);
    LYearAction := FindButton(LPopup, 'Usar ano inteiro');
    Key(VK_RETURN);
    Check((LYear.Caption = '2020 - 2031') and not LYear.ShowIcon and
      (LYearAction.Caption = 'Voltar aos meses'),
      'Year grid did not show its range');
    GetWindowRect(LPopup.Handle, LYearBounds);
    Check(LYearBounds = LBounds, 'Year grid moved or resized the popup');
    Check(FindButton(LPopup, '2020') = LJan, 'Years did not reuse month cells');
    for I := 2020 to 2031 do
      Check(FindButton(LPopup, IntToStr(I)).Visible, 'Missing year in four-column grid');
    LYearCell := FindButton(LPopup, '2026');
    Check(LYearCell.Focused and (LYearCell.Kind = mbkPrimary) and not LYearCell.ShowIcon,
      'Current year was not focused and marked with room for all four digits');
    Key(VK_UP);
    Check(FindButton(LPopup, '2022').Focused, 'Up did not move four years');
    Key(VK_DOWN);
    Check(LYearCell.Focused, 'Down did not return to the current year');
    Click(LNext);
    Check((LYear.Caption = '2032 - 2043') and FindButton(LPopup, '2043').Visible,
      'Next arrow did not advance a group');
    Click(LPrevious);
    Check(LYear.Caption = '2020 - 2031', 'Previous arrow did not return to the year group');
    LYearCell.SetFocus;
    Key(VK_LEFT);
    Key(VK_LEFT);
    Key(VK_DOWN);
    Check(FindButton(LPopup, '2028').Focused, 'Keyboard did not reach 2028');
    Key(VK_RETURN);
    Check((LYear.Caption = '2028') and LYear.Focused and LYear.ShowIcon and
      (LYearAction.Caption = 'Usar ano inteiro') and
      (LJan.Caption = LFormat.ShortMonthNames[1]), 'Choosing a year did not return to months');
    Check((LStart.EditControl.EditText = LPartial) and
      (LEnd.DateTime = EncodeDate(2026, 10, 19)) and (LProbe.Count = 0),
      'Navigating years wrote dates');
    Click(LYear);
    Click(LYearAction);
    Check((LYear.Caption = '2028') and (LYearAction.Caption = 'Usar ano inteiro') and
      (LProbe.Count = 0), 'Back from the year grid changed the chosen year or dates');
    Click(LYear);
    Key(VK_ESCAPE);
    Check(not LPopup.Visible and LQuick.Focused and
      (LStart.EditControl.EditText = LPartial), 'Esc did not preserve edit and focus');

    Key(VK_SPACE);
    Check(LPopup.Visible and FindButton(LPopup, '2026').Focused, 'Space or year reset');
    Click(LQuick);
    Check(not LPopup.Visible and LQuick.Focused, 'Anchor click did not close popup');
    Key(VK_SPACE);
    LFeb := FindButton(LPopup, LFormat.ShortMonthNames[2]);
    LJun := FindButton(LPopup, LFormat.ShortMonthNames[6]);
    LJan.SetFocus;
    Key(VK_RIGHT);
    Check(LFeb.Focused, 'Right did not reach February');
    Key(VK_DOWN);
    Check(LJun.Focused, 'Down did not reach June');
    Key(VK_UP);
    Key(VK_RETURN);
    Check(not LPopup.Visible and (LProbe.Count = 1) and
      (LEnd.DateTime = EncodeDate(2026, 2, 28)), 'Month confirmation');

    Key(VK_RETURN);
    Check(LPopup.Visible and LFeb.ShowIcon and LFeb.Focused, 'Exact month highlight');
    LYearAction := FindButton(LPopup, 'Usar ano inteiro');
    Click(LYearAction);
    Check(not LPopup.Visible and (LProbe.Kind = qpkYear) and (LProbe.Count = 2) and
      (LEnd.DateTime = EncodeDate(2026, 12, 31)), 'Full year confirmation');
    LEnd.SetFocus;
    LEnd.EditControl.EditText := '20/12/2026';
    Click(LQuick);
    Check(LPopup.Visible and not LYearAction.ShowIcon, 'Manual date did not clear highlight');
    SetActiveWindow(LForm.Handle);
    Click(LOutside);
    Check(not LPopup.Visible and LOutside.Focused and
      (LEnd.DateTime = EncodeDate(2026, 12, 20)), 'Outside click stole focus or rewrote dates');

    LForm.SetBounds(LWork.Left, LWork.Top, LForm.Width, LForm.Height);
    LQuick.OpenPopup;
    Pump;
    GetWindowRect(LQuick.Handle, LAnchor);
    GetWindowRect(LPopup.Handle, LBounds);
    Check(LBounds.Top > LAnchor.Bottom, 'Popup should prefer below when it fits');
    LQuick.ClosePopup;
    if AMode = dtmLight then
      LOtherMode := dtmDark
    else
      LOtherMode := dtmLight;
    LQuick.ThemeMode := LOtherMode;
    LQuick.OpenPopup;
    Pump;
    LDC := GetDC(LPopup.Handle);
    try
      LSurfacePixel := GetPixel(LDC, LJan.Left div 2, LPopup.ClientHeight div 2);
    finally
      ReleaseDC(LPopup.Handle, LDC);
    end;
    Check(LSurfacePixel = COLORREF(TDACComponentColors.ToVclColor(
      TDACComponentStyle.Resolve(LOtherMode).Tokens.Controls.DateTimePopupBackground)),
      'Reopened popup painted the previous theme');
    LQuick.ClosePopup;
    LQuick.SelectYear(1);
    LQuick.OpenPopup;
    Click(LYear);
    Check((LYear.Caption = '1 - 3') and not LPrevious.Enabled and
      FindButton(LPopup, '1').Focused, 'First year page allowed a previous group');
    Click(LNext);
    Check((LYear.Caption = '4 - 15') and FindButton(LPopup, '4').Visible,
      'The first full page did not follow the shortened page');
    LQuick.ClosePopup;
    LQuick.SelectYear(9999);
    LQuick.OpenPopup;
    Click(LYear);
    Check((LYear.Caption = '9988 - 9999') and not LNext.Enabled and
      FindButton(LPopup, '9999').Focused, 'Last page offered a year beyond 9999');
    Click(FindButton(LPopup, '9998'));
    Check((LYear.Caption = '9998') and (LYearAction.Caption = 'Usar ano inteiro') and
      (LEnd.DateTime = EncodeDate(9999, 12, 31)), 'Mouse year selection committed a date');
    LEnd.Free;
    Check((LQuick.EndDatePicker = nil) and not LPopup.Visible, 'Target removal did not close popup');
    Writeln(Format('PASS popup theme %d at %d DPI', [Ord(AMode), ADpi]));
  finally
    LForm.Free;
    LProbe.Free;
    Pump;
  end;
end;

begin
  Application.Initialize;
  FormatSettings.ShortDateFormat := 'dd/MM/yyyy';
  FormatSettings.DateSeparator := '/';
  try
    RunContract;
    RunPopup(dtmLight, 96);
    RunPopup(dtmLight, 144);
    RunPopup(dtmDark, 96);
    RunPopup(dtmDark, 144);
    Writeln('DACQuickPeriodPickerTests: PASS');
  except
    on E: Exception do
    begin
      Writeln(E.ClassName + ': ' + E.Message);
      ExitCode := 1;
    end;
  end;
end.
