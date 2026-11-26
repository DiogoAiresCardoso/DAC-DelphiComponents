unit DACComponentsScrollWheel.Tests;

interface

procedure RunScrollWheelTests;

implementation

uses
  System.Math, System.SysUtils, System.Types, Winapi.Messages, Winapi.Windows,
  Vcl.Controls, Vcl.Forms, DAC.Components.Controls.Memo,
  DAC.Components.Controls.ScrollContainer;

type
  TWheelTestMemo = class(TDACMemo)
  protected
    procedure WndProc(var Message: TMessage); override;
  public
    Moves: Integer;
  end;

procedure TWheelTestMemo.WndProc(var Message: TMessage);
begin
  if Message.Msg = WM_MOVE then
    Inc(Moves);
  inherited;
end;

procedure Require(ACondition: Boolean; const AMessage: string);
begin
  if not ACondition then
    raise Exception.Create(AMessage);
end;

procedure Wheel(AControl: TWinControl; ADelta: SmallInt);
var
  P: TPoint;
begin
  P := AControl.ClientToScreen(Point(6, 6));
  Require(WindowFromPoint(P) = AControl.Handle, 'Wheel target is obscured.');
  SendMessage(AControl.Handle, WM_MOUSEWHEEL, MakeWParam(0, Word(ADelta)),
    MakeLParam(P.X, P.Y));
end;

procedure RunScrollWheelTests;
var
  Form: TForm;
  Scroll: TDACScrollContainer;
  Memo: TWheelTestMemo;
  Lines: Cardinal;
  Step, Baseline, LastLine, I: Integer;
  Content: string;

  function FirstLine: Integer;
  begin
    Result := Memo.MemoControl.Perform(EM_GETFIRSTVISIBLELINE, 0, 0);
  end;

begin
  Form := TForm.Create(nil);
  try
    Form.SetBounds(100, 100, 550, 390);
    Scroll := TDACScrollContainer.Create(Form);
    Scroll.Parent := Form;
    Scroll.Align := alClient;
    Scroll.AutoScroll := False;
    Scroll.VertScrollBar.Range := 10000;
    Memo := TWheelTestMemo.Create(Form);
    Memo.Parent := Scroll;
    Memo.SetBounds(40, 1100, 260, 130);
    Form.Show;
    Form.BringToFront;
    Application.ProcessMessages;
    if not SystemParametersInfo(SPI_GETWHEELSCROLLLINES, 0, @Lines, 0) then
      Lines := 3;
    if Lines = WHEEL_PAGESCROLL then
      Step := Scroll.ClientHeight
    else
      Step := Integer(Min(Lines, Cardinal(100))) * Scroll.VertScrollBar.Increment;

    Memo.Moves := 0;
    Wheel(Scroll, -3 * WHEEL_DELTA);
    Require(Scroll.VertScrollBar.Position = 3 * Step, 'Wrong three-detent distance.');
    Require(Memo.Moves = Ord(Step > 0), 'Wheel moved children through intermediate positions.');
    Wheel(Scroll, WHEEL_DELTA div 2);
    Wheel(Scroll, -WHEEL_DELTA div 2);
    Require(Scroll.VertScrollBar.Position = 3 * Step, 'Partial reversal moved the page.');
    Wheel(Scroll, -WHEEL_DELTA div 2);
    Require(Scroll.VertScrollBar.Position = 4 * Step, 'Two half-detents lost their distance.');
    Wheel(Scroll, 5 * WHEEL_DELTA);
    Memo.Moves := 0;
    Wheel(Scroll, WHEEL_DELTA);
    Require((Scroll.VertScrollBar.Position = 0) and (Memo.Moves = 0), 'Top boundary moved.');
    if Step = 0 then
      Exit;

    Scroll.VertScrollBar.Position := 1000;
    Content := StringOfChar('W', 80) + sLineBreak;
    for I := 1 to 80 do
      Content := Content + 'Line ' + IntToStr(I) + sLineBreak;
    Memo.Text := Content;
    // This font has external leading, which native EDIT excludes from row height.
    Memo.MemoControl.Font.Name := 'Times New Roman';
    Memo.MemoControl.Font.Size := 11;
    Require(Memo.MemoControl.Perform(EM_GETLINECOUNT, 0, 0) > 82,
      'The memo fixture must contain wrapped rows and a trailing empty line.');
    Memo.MemoControl.SetFocus;
    Memo.MemoControl.Perform(EM_LINESCROLL, 0, -1000);
    Baseline := Scroll.VertScrollBar.Position;
    Wheel(Memo.MemoControl, -WHEEL_DELTA div 2);
    Require((FirstLine = 0) and (Scroll.VertScrollBar.Position = Baseline),
      'Partial wheel leaked out of the memo.');
    Wheel(Memo.MemoControl, -WHEEL_DELTA div 2);
    Require((FirstLine > 0) and (Scroll.VertScrollBar.Position = Baseline),
      'Memo with a trailing blank line did not scroll internally.');
    Memo.MemoControl.Perform(EM_LINESCROLL, 0, 1000);
    LastLine := FirstLine;
    Memo.MemoControl.Perform(EM_LINESCROLL, 0, -1);
    Wheel(Memo.MemoControl, -WHEEL_DELTA);
    Require((FirstLine = LastLine) and (Scroll.VertScrollBar.Position = Baseline),
      'Wheel reaching the memo bottom must move only the memo.');
    Wheel(Memo.MemoControl, -WHEEL_DELTA);
    Require((FirstLine = LastLine) and (Scroll.VertScrollBar.Position = Baseline + Step),
      'Wheel at the memo bottom must move only the page.');
    Scroll.VertScrollBar.Position := Baseline;
    Wheel(Memo.MemoControl, WHEEL_DELTA);
    Require((FirstLine < LastLine) and (Scroll.VertScrollBar.Position = Baseline),
      'Wheel upwards inside memo moved the page.');
    Memo.MemoControl.Perform(EM_LINESCROLL, 0, -1000);
    Wheel(Memo.MemoControl, WHEEL_DELTA);
    Require((FirstLine = 0) and (Scroll.VertScrollBar.Position = Baseline - Step),
      'Wheel at the memo top must move only the page.');
  finally
    Form.Free;
  end;
end;

end.
