unit DAC.Components.Controls.DBGrid;

interface

uses
  System.Classes,
  System.Generics.Collections,
  System.Types,
  Data.DB,
  Winapi.Messages,
  Vcl.Controls,
  Vcl.DBGrids,
  Vcl.Grids,
  DAC.Components.Controls.DBGrid.Action,
  DAC.Components.Controls.DBGrid.ActionTypes,
  DAC.Components.Controls.DBGrid.ActionPainter,
  DAC.Components.Controls.DBGrid.Column,
  DAC.Components.Controls.DBGrid.BadgePainter,
  DAC.Components.Controls.DBGrid.CellPainter,
  DAC.Components.Controls.DBGrid.Columns,
  DAC.Components.Controls.DBGrid.DataLink,
  DAC.Components.Controls.DBGrid.FramePainter,
  DAC.Components.Controls.DBGrid.FieldText,
  DAC.Components.Controls.DBGrid.HeaderPainter,
  DAC.Components.Controls.DBGrid.LayoutManager,
  DAC.Components.Controls.DBGrid.LayoutOptions,
  DAC.Components.Controls.DBGrid.SelectionController,
  DAC.Components.Controls.DBGrid.SelectionOptions,
  DAC.Components.Controls.DBGrid.SortController,
  DAC.Components.Controls.DBGrid.SurfaceBuffer,
  DAC.Components.Controls.DBGrid.Types,
  DAC.Components.DesignSystem.Theme;

type
  TDACDBGridActionStateEvent = procedure(Sender: TObject; AColumn: TDACDBGridColumn;
    AAction: TDACDBGridAction; const AContext: TDACDBGridActionContext;
    var AVisible, AEnabled: Boolean) of object;
  TDACDBGridActionExecuteEvent = procedure(Sender: TObject; AColumn: TDACDBGridColumn;
    AAction: TDACDBGridAction; const AContext: TDACDBGridActionContext) of object;

  TDACDBGrid = class(TCustomDBGrid)
  private type
    TCellFrame = record
      RawCol: Integer;
      ActionIds, ActionNames: TArray<string>;
      CanCheck: Boolean;
      Bounds, Clip: TRect;
      Alignment: TAlignment;
      Text: string;
      Hot, ShowFocus, CheckBox, Checked, HasBadge: Boolean;
      Badge: TDACDBGridBadgeFrame;
      Actions: TArray<TDACDBGridActionFrame>;
    end;
    TRowFrame = record
      Bounds: TRect;
      Selected: Boolean;
      Cells: TArray<TCellFrame>;
    end;
  private
    FPage, FOutsidePage: TArray<TRowFrame>;
    FPageFirst: Integer;
    FPagePending, FPageReady: Boolean;
    FPageRevision: Cardinal;
    FWideOffset: Integer;
    FWideKey: string;
    FApplyingPinnedLayout: Boolean;
    FOverlayMouse: Boolean;
    FOverlayDown: TGridCoord;
    FOverlayRevision: Cardinal;
    FResizeKey: string;
    FResizeX, FResizeWidth, FResizeDirection: Integer;
    FTextClips: TList<TRect>;
    FActionPainter: TDACDBGridActionPainter;
    FActionKeyFields: string;
    FOnActionState: TDACDBGridActionStateEvent;
    FOnActionExecute: TDACDBGridActionExecuteEvent;
    FActionMode, FActionMouse, FActionKeyDown, FQueryingAction: Boolean;
    FPressedActionId, FPressedActionColumn: string;
    FFocusedActionId, FFocusedActionColumn: string;
    FPressedActionRow, FHotActionIndex: Integer;
    FDataRevision, FPressedActionRevision: Cardinal;
    function HandleWideScroll(var Message: TMessage): Boolean;
    procedure SyncWideScroll;
    function PinnedWidth(const Side: TDACDBGridPinPosition): Integer;
    function SelectionWidth: Integer;
    function NativeMouseX(const X: Integer): Integer;
    function ColumnClip(const RawColumn: Integer): TRect;
    function DisplayMouseCoord(const X, Y: Integer): TGridCoord;
    function ResizeColumnAt(const X, Y: Integer; out Direction: Integer): Integer;
    procedure FinishColumnPaint(const Clip: TRect);
    procedure CancelPinnedInteraction;
    procedure SelectDisplayColumn(const Index: Integer);
    procedure CancelActionInteraction(const AExitMode: Boolean = False);
    function BuildActionViews(AColumn: TDACDBGridColumn; const ARect: TRect;
      const AContext: TDACDBGridActionContext): TArray<TDACDBGridActionView>;
    function ActionCell(const ACol, ARow: Integer; out AColumn: TDACDBGridColumn;
      out AContext: TDACDBGridActionContext): TArray<TDACDBGridActionView>;
    function ActionHit(const X, Y: Integer; out AColumn: TDACDBGridColumn;
      out AView: TDACDBGridActionView; out AContext: TDACDBGridActionContext): Boolean;
    function FocusAction(const ADirection: Integer; const AEnterMode: Boolean): Boolean;
    procedure ExecuteFocusedAction;
    procedure SetActionKeyFields(const AValue: string);
    procedure CMHintShow(var AMessage: TCMHintShow); message CM_HINTSHOW;
  private
    FClampingColumns, FSorting, FRestoringSort: Boolean;
    FHeaderKey: string;
    FHeaderDown: TPoint;
    FHeaderDragged, FHeaderSizing, FHeaderCancelled, FHeaderReleasing, FAllowTitleClick: Boolean;
    FPendingSortKey, FPendingSortField: string;
    FPendingSortDirection: TDACDBGridSortDirection;
    FObservedDataSet: TDataSet;
    FBadgePainter: TDACDBGridBadgePainter;
    FCellPainter: TDACDBGridCellPainter;
    FDensity: TDACDBGridDensity;
    FEmptyText: string;
    FApplyingDensityMetrics: Boolean;
    FFramePainter: TDACDBGridFramePainter;
    FHeaderPainter: TDACDBGridHeaderPainter;
    FHotCell: TGridCoord;
    FHoverEnabled: Boolean;
    FLayoutManager: TDACDBGridLayoutManager;
    FLayoutOptions: TDACDBGridLayoutOptions;
    FLoading: Boolean;
    FPainting: Boolean;
    FNativeScrollMouseTracking: Boolean;
    FNativeScrollPaintActive: Boolean;
    FNativeScrollPaintPending: Boolean;
    FOnLayoutError: TDACDBGridErrorEvent;
    FOnSelectionChanged: TDACDBGridSelectionChangedEvent;
    FOnSelectionError: TDACDBGridErrorEvent;
    FOnSortRequest: TDACDBGridSortRequestEvent;
    FPressedTitleColumn: Integer;
    FRecalculatingSelection: Boolean;
    FRowSelectionEnabled: Boolean;
    FSelectionController: TDACDBGridSelectionController;
    FSelectionOptions: TDACDBGridSelectionOptions;
    FSelectionState: TDACDBGridSelectionState;
    FSortController: TDACDBGridSortController;
    FSurfaceBuffer: TDACDBGridSurfaceBuffer;
    FTextItems: TList<TDACDBGridTextItem>;
    FThemeMode: TDACThemeMode;
    FZebraEnabled: Boolean;
    procedure ApplyDensityMetrics;
    procedure LoadAccessiblePage;
    procedure ResetAccessiblePage;
    procedure InvalidateHoverCell(const ACell: TGridCoord);
    procedure ClearHover;
    procedure UpdateHover(const X, Y: Integer);
    procedure ClampColumnWidths;
    procedure ColumnsChanged(Sender: TObject);
    function CanSortColumn(AColumn: TDACDBGridColumn): Boolean;
    function GetSortKey: string;
    function GetSortDirection: TDACDBGridSortDirection;
    procedure ValidateSort;
    procedure RestoreLayoutSort(const AKey, AFieldName: string;
      const ADirection: TDACDBGridSortDirection);
    procedure TryPendingSort;
    function BuildLayoutIdentity: string;
    procedure CMEnabledChanged(var AMessage: TMessage); message CM_ENABLEDCHANGED;
    procedure CMMouseLeave(var AMessage: TMessage); message CM_MOUSELEAVE;
    procedure CMParentColorChanged(var AMessage: TMessage);
      message CM_PARENTCOLORCHANGED;
    procedure DataLinkChanged(Sender: TObject; AField: TField);
    procedure DrawDataRows;
    procedure DrawHeaders;
    function EffectiveHeaderHeight: Integer;
    function GetColumns: TDACDBGridColumns;
    function HeaderHeight: Integer;
    procedure LayoutError(Sender: TObject; const AMessage: string);
    procedure LayoutOptionsChanged(Sender: TObject);
    procedure PaintNativeScrollBars;
    function Pixels(const AValue: Integer): Integer;
    procedure QueueNativeScrollPaint;
    procedure RecalculateSelectionState;
    function RowHeightForDensity: Integer;
    procedure SelectionOptionsChanged(Sender: TObject);
    procedure SetColumns(const AValue: TDACDBGridColumns);
    procedure SetDensity(const AValue: TDACDBGridDensity);
    procedure SetEmptyText(const AValue: string);
    procedure SetHoverEnabled(const AValue: Boolean);
    procedure SetLayoutOptions(const AValue: TDACDBGridLayoutOptions);
    procedure SetLoading(const AValue: Boolean);
    procedure SetRowSelectionEnabled(const AValue: Boolean);
    procedure SetSelectionOptions(const AValue: TDACDBGridSelectionOptions);
    procedure SetThemeMode(const AValue: TDACThemeMode);
    procedure SetZebraEnabled(const AValue: Boolean);
    procedure ThemeChanged(Sender: TObject);
    procedure TrackNativeScrollMouseLeave;
    procedure ToggleCurrentSelection;
    procedure ToggleSelectAll;
    procedure UpdateLayoutIdentity;
    procedure UpdateNativeOptions;
    procedure WMEraseBkgnd(var AMessage: TWMEraseBkgnd);
      message WM_ERASEBKGND;
    procedure WMNCPaint(var AMessage: TWMNCPaint); message WM_NCPAINT;
  protected
    function GetClientRect: TRect; override;
    function DisplayCellRect(const ACol, ARow: Integer): TRect;
    function EffectivePPI: Integer; virtual;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure TopLeftChanged; override;
    function SelectCell(ACol, ARow: Longint): Boolean; override;
    function CanGridAcceptKey(Key: Word; Shift: TShiftState): Boolean; override;
    function CanEditAcceptKey(Key: Char): Boolean; override;
    function CanEditModify: Boolean; override;
    function CanEditShow: Boolean; override;
    procedure ChangeScale(M, D: Integer; isDpiChange: Boolean); override;
    procedure ColumnMoved(FromIndex, ToIndex: Longint); override;
    procedure ColWidthsChanged; override;
    function CreateColumns: TDBGridColumns; override;
    function CreateDataLink: TGridDataLink; override;
    procedure CreateWnd; override;
    procedure DestroyWnd; override;
    procedure DrawCell(ACol, ARow: Longint; ARect: TRect;
      AState: TGridDrawState); override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure KeyUp(var Key: Word; Shift: TShiftState); override;
    procedure Click; override;
    procedure Loaded; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer); override;
    procedure Paint; override;
    procedure Resize; override;
    procedure SetColumnAttributes; override;
    procedure TitleClick(Column: TColumn); override;
    procedure WndProc(var Message: TMessage); override;
  public
    function FullClientRect: TRect;
    function ScrollableRect: TRect;
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function ActionRect(const AColumnIndex, AVisibleRowIndex, AActionIndex: Integer): TRect;
    function RequestSort(const AColumnIndex: Integer;
      const ADirection: TDACDBGridSortDirection): Boolean;
    property SortKey: string read GetSortKey;
    property SortDirection: TDACDBGridSortDirection read GetSortDirection;
    procedure LoadLayout;
    procedure Redraw;
    procedure ResetLayout;
    procedure SaveLayout;
    procedure SetColumnVisible(const ALayoutKey: string;
      const AVisible: Boolean);
    property Canvas;
  published
    property ActionKeyFields: string read FActionKeyFields write SetActionKeyFields;
    property OnActionState: TDACDBGridActionStateEvent read FOnActionState write FOnActionState;
    property OnActionExecute: TDACDBGridActionExecuteEvent read FOnActionExecute write FOnActionExecute;
    property Align;
    property Anchors;
    property BiDiMode;
    property Columns: TDACDBGridColumns read GetColumns write SetColumns;
    property Constraints;
    property DataSource;
    property Density: TDACDBGridDensity read FDensity write SetDensity
      default dgdStandard;
    property EmptyText: string read FEmptyText write SetEmptyText;
    property Enabled;
    property HoverEnabled: Boolean read FHoverEnabled write SetHoverEnabled
      default True;
    property Hint;
    property Layout: TDACDBGridLayoutOptions read FLayoutOptions
      write SetLayoutOptions;
    property Loading: Boolean read FLoading write SetLoading default False;
    property ParentBiDiMode;
    property ParentShowHint;
    property PopupMenu;
    property RowSelectionEnabled: Boolean read FRowSelectionEnabled
      write SetRowSelectionEnabled default True;
    property Selection: TDACDBGridSelectionOptions read FSelectionOptions
      write SetSelectionOptions;
    property ShowHint;
    property TabOrder;
    property TabStop default True;
    property ThemeMode: TDACThemeMode read FThemeMode write SetThemeMode
      default dtmInherit;
    property Visible;
    property ZebraEnabled: Boolean read FZebraEnabled write SetZebraEnabled
      default True;
    property OnCellClick;
    property OnClick;
    property OnColumnMoved;
    property OnDblClick;
    property OnEnter;
    property OnExit;
    property OnKeyDown;
    property OnKeyPress;
    property OnKeyUp;
    property OnLayoutError: TDACDBGridErrorEvent read FOnLayoutError
      write FOnLayoutError;
    property OnMouseDown;
    property OnMouseEnter;
    property OnMouseLeave;
    property OnMouseMove;
    property OnMouseUp;
    property OnSelectionChanged: TDACDBGridSelectionChangedEvent
      read FOnSelectionChanged write FOnSelectionChanged;
    property OnSelectionError: TDACDBGridErrorEvent read FOnSelectionError
      write FOnSelectionError;
    property OnSortRequest: TDACDBGridSortRequestEvent read FOnSortRequest
      write FOnSortRequest;
    property OnTitleClick;
  end;

  TDACLocalPageReader = function(Source: TDataSet): TDataSet;

procedure DACRegisterLocalPageReader(Reader: TDACLocalPageReader);

implementation

uses
  DAC.Components.Accessibility.Model, DAC.Components.UIA.Host,
  System.Math,
  System.Skia,
  System.SysUtils,
  System.UITypes,
  Winapi.Windows,
  Vcl.Forms,
  Vcl.Graphics,
  DAC.Components.Controls.DBGrid.NativeText,
  DAC.Components.Controls.NativeWindowTheme,
  DAC.Components.DesignSystem.ColorTokens,
  DAC.Components.DesignSystem.ComponentStyle,
  DAC.Components.DesignSystem.ControlTokens,
  DAC.Components.Skia.ScrollBarRenderer;

const
  WM_DAC_DBGRID_PAINT_NATIVE_SCROLL = WM_APP + $4D7;
  WM_DAC_LOAD_UIA_PAGE = WM_APP + $4D8;

function CurrentWindowsUser: string;
var
  LBuffer: array[0..255] of Char;
  LSize: Cardinal;
begin
  LSize := Length(LBuffer);
  if GetUserName(LBuffer, LSize) then
    Result := LBuffer
  else
    Result := GetEnvironmentVariable('USERNAME');
end;

function MakeGridCoord(const AX, AY: Integer): TGridCoord;
begin
  Result.X := AX;
  Result.Y := AY;
end;

function SameGridCoord(const ALeft, ARight: TGridCoord): Boolean;
begin
  Result := (ALeft.X = ARight.X) and (ALeft.Y = ARight.Y);
end;

procedure TDACDBGrid.CancelPinnedInteraction;
var Captured: Boolean;
begin
  Captured := FOverlayMouse or (FResizeKey <> '');
  FOverlayMouse := False; FResizeKey := '';
  if Captured and HandleAllocated and (GetCapture = Handle) then MouseCapture := False;
end;

procedure TDACDBGrid.SyncWideScroll;
var I: Integer; Info: TScrollInfo;
begin
  if not HandleAllocated or (FWideKey = '') then Exit;
  for I := 0 to Columns.Count - 1 do
    if Columns[I].Visible and (Columns[I].PinPosition = dgpNone) and
      (Columns[I].EffectiveLayoutKey = FWideKey) then
    begin
      if Columns[I].Width <= ScrollableRect.Width then
      begin FWideKey := ''; FWideOffset := 0; Exit; end;
      FWideOffset := EnsureRange(FWideOffset, 0, Max(0, Columns[I].Width - ScrollableRect.Width));
      Info := Default(TScrollInfo); Info.cbSize := SizeOf(Info);
      Info.fMask := SIF_RANGE or SIF_PAGE or SIF_POS;
      Info.nMax := Max(0, Columns[I].Width - 1);
      Info.nPage := Max(1, ScrollableRect.Width); Info.nPos := FWideOffset;
      SetScrollInfo(Handle, SB_HORZ, Info, True);
      Exit;
    end;
  FWideKey := ''; FWideOffset := 0;
end;

function TDACDBGrid.HandleWideScroll(var Message: TMessage): Boolean;
var I, Index, Code, Pos, Maximum, Direction: Integer; Info: TScrollInfo;
begin
  Result := False;
  if PinnedWidth(dgpLeft) + PinnedWidth(dgpRight) = 0 then Exit;
  Index := -1;
  for I := 0 to Columns.Count - 1 do
    if Columns[I].Visible and (Columns[I].PinPosition = dgpNone) and
      (DataToRawColumn(I) >= LeftCol) then begin Index := I; Break; end;
  if (Index < 0) or (ScrollableRect.Width <= 0) or
    (Columns[Index].Width <= ScrollableRect.Width) then Exit;
  Code := LoWord(Message.WParam); Direction := 1;
  if UseRightToLeftAlignment then Direction := -1;
  if FWideKey <> Columns[Index].EffectiveLayoutKey then
  begin FWideKey := Columns[Index].EffectiveLayoutKey; FWideOffset := 0; end;
  Maximum := Columns[Index].Width - ScrollableRect.Width;
  Pos := FWideOffset;
  case Code of
    SB_LINELEFT: Dec(Pos, Pixels(16) * Direction);
    SB_LINERIGHT: Inc(Pos, Pixels(16) * Direction);
    SB_PAGELEFT: Dec(Pos, ScrollableRect.Width * Direction);
    SB_PAGERIGHT: Inc(Pos, ScrollableRect.Width * Direction);
    SB_LEFT: Pos := 0;
    SB_RIGHT: Pos := Maximum;
    SB_THUMBPOSITION, SB_THUMBTRACK:
      begin
        Info := Default(TScrollInfo); Info.cbSize := SizeOf(Info); Info.fMask := SIF_TRACKPOS;
        if GetScrollInfo(Handle, SB_HORZ, Info) then Pos := Info.nTrackPos
        else Pos := HiWord(Message.WParam);
      end;
  end;
  // Once the pixel edge is reached, native navigation can reach another column.
  if ((Pos < 0) or (Pos > Maximum)) then
    for I := 0 to Columns.Count - 1 do
      if Columns[I].Visible and (Columns[I].PinPosition = dgpNone) and
        (((Pos < 0) and (I < Index)) or ((Pos > Maximum) and (I > Index))) then
      begin FWideKey := ''; FWideOffset := 0; Exit; end;
  FWideOffset := EnsureRange(Pos,0,Maximum);
  SyncWideScroll; Redraw; PaintNativeScrollBars; QueueNativeScrollPaint;
  Message.Result := 0; Result := True;
end;

function TDACDBGrid.FullClientRect: TRect;
begin
  if HandleAllocated then Winapi.Windows.GetClientRect(Handle, Result)
  else Result := Rect(0, 0, Width, Height);
end;

function TDACDBGrid.PinnedWidth(const Side: TDACDBGridPinPosition): Integer;
var I: Integer;
begin
  Result := 0;
  if GetColumns = nil then Exit;
  for I := 0 to Columns.Count - 1 do
    if Columns[I].Visible and (Columns[I].PinPosition = Side) then
      Inc(Result, Columns[I].Width);
end;

function TDACDBGrid.SelectionWidth: Integer;
begin
  Result := 0;
  if (FSelectionOptions <> nil) and FSelectionOptions.Enabled then
    Result := Pixels(FSelectionOptions.Width);
end;

function TDACDBGrid.GetClientRect: TRect;
begin
  Result := inherited GetClientRect;
  // Reserve fixed bands in the native grid's logical viewport. The OS client
  // and non-client scrollbars retain their real bounds (FullClientRect).
  Result.Right := Max(Result.Left + 1, Result.Right -
    PinnedWidth(dgpLeft) - PinnedWidth(dgpRight));
end;

function TDACDBGrid.ScrollableRect: TRect;
begin
  Result := FullClientRect;
  Result.Left := Min(Result.Right, SelectionWidth + PinnedWidth(dgpLeft));
  Result.Right := Max(Result.Left, Result.Right - PinnedWidth(dgpRight));
end;

function TDACDBGrid.NativeMouseX(const X: Integer): Integer;
begin
  Result := X - PinnedWidth(dgpLeft);
  if UseRightToLeftAlignment then Dec(Result, SelectionWidth);
end;

function TDACDBGrid.ColumnClip(const RawColumn: Integer): TRect;
var Index, LeftEnd: Integer;
begin
  Result := FullClientRect;
  if (SelectionWidth > 0) and (RawColumn = 0) then
  begin Result.Right := Min(Result.Right, SelectionWidth); Exit; end;
  Index := RawToDataColumn(RawColumn);
  if (Index < 0) or (Index >= Columns.Count) then Exit(TRect.Empty);
  LeftEnd := Min(Result.Right, SelectionWidth + PinnedWidth(dgpLeft));
  case Columns[Index].PinPosition of
    dgpLeft:
      begin Result.Left := Min(Result.Right, SelectionWidth); Result.Right := LeftEnd; end;
    dgpRight: Result.Left := Max(LeftEnd, Result.Right - PinnedWidth(dgpRight));
  else Result := ScrollableRect;
  end;
end;

function TDACDBGrid.DisplayCellRect(const ACol, ARow: Integer): TRect;
var I, X, Index, LineWidth: Integer; Origin: TRect; Side: TDACDBGridPinPosition;
begin
  Result := TRect.Empty;
  if (ACol < 0) or (ACol >= ColCount) or (ARow < 0) or (ARow >= RowCount) then Exit;
  Origin := CellRect(LeftCol, ARow);
  if Origin.Bottom <= Origin.Top then
  begin
    Origin.Top := 0;
    for I := 0 to ARow - 1 do Inc(Origin.Top, RowHeights[I]);
    Origin.Bottom := Origin.Top + RowHeights[ARow];
  end;
  if (SelectionWidth > 0) and (ACol = 0) then
    Exit(Rect(0, Origin.Top, SelectionWidth, Origin.Bottom));
  Index := RawToDataColumn(ACol);
  if (Index < 0) or (Index >= Columns.Count) or not Columns[Index].Visible then Exit;
  Side := Columns[Index].PinPosition;
  if Side <> dgpNone then
  begin
    if Side = dgpLeft then X := SelectionWidth
    else X := FullClientRect.Right - PinnedWidth(dgpRight);
    for I := 0 to Index - 1 do
      if Columns[I].Visible and (Columns[I].PinPosition = Side) then Inc(X, Columns[I].Width);
    Exit(Rect(X, Origin.Top, X + Columns[Index].Width, Origin.Bottom));
  end;
  if ACol < LeftCol then Exit;
  Origin := CellRect(LeftCol, ARow);
  LineWidth := 0;
  if dgColLines in Options then LineWidth := GridLineWidth;
  if UseRightToLeftAlignment then
  begin
    X := Origin.Right;
    for I := LeftCol to ACol - 1 do Dec(X, Max(0, ColWidths[I] + LineWidth));
    Inc(X, PinnedWidth(dgpLeft) + SelectionWidth + FWideOffset);
    Exit(Rect(X - Max(0, ColWidths[ACol]), Origin.Top, X, Origin.Bottom));
  end;
  X := Origin.Left;
  for I := LeftCol to ACol - 1 do Inc(X, Max(0, ColWidths[I] + LineWidth));
  Inc(X, PinnedWidth(dgpLeft) - FWideOffset);
  Result := Rect(X, Origin.Top, X + Max(0, ColWidths[ACol]), Origin.Bottom);
end;

function TDACDBGrid.DisplayMouseCoord(const X, Y: Integer): TGridCoord;
var I, R: Integer; Bounds, Clipped: TRect;
begin
  Result := MakeGridCoord(-1, -1);
  if not FullClientRect.Contains(Point(X,Y)) then Exit;
  R := inherited MouseCoord(0, Y).Y;
  if (R < 0) or (R >= RowCount) then Exit;
  for I := 0 to ColCount - 1 do
  begin
    Bounds := DisplayCellRect(I, R);
    IntersectRect(Clipped, Bounds, ColumnClip(I));
    if Clipped.Contains(Point(X,Y)) then Exit(MakeGridCoord(I,R));
  end;
end;

function TDACDBGrid.ResizeColumnAt(const X, Y: Integer; out Direction: Integer): Integer;
var I: Integer; R, Clip: TRect;
begin
  Result := -1; Direction := 1;
  if (Y < 0) or (Y >= EffectiveHeaderHeight) then Exit;
  for I := 0 to Columns.Count - 1 do
  begin
    if not Columns[I].Visible then Continue;
    R := DisplayCellRect(DataToRawColumn(I), 0); Clip := ColumnClip(DataToRawColumn(I));
    if R.IsEmpty then Continue;
    if Columns[I].PinPosition = dgpRight then
    begin
      if (R.Left >= Clip.Left) and (Abs(X - R.Left) <= Pixels(3)) then
      begin Direction := -1; Exit(I); end;
    end
    else if (R.Right <= Clip.Right) and (Abs(X - R.Right) <= Pixels(3)) then Exit(I);
  end;
end;

procedure TDACDBGrid.FinishColumnPaint(const Clip: TRect);
begin
  FSurfaceBuffer.Surface.Canvas.Restore;
  while FTextClips.Count < FTextItems.Count do FTextClips.Add(Clip);
end;

procedure TDACDBGrid.SelectDisplayColumn(const Index: Integer);
begin
  if (Index < 0) or (Index >= Columns.Count) or not Columns[Index].AllowFocus then Exit;
  if Columns[Index].PinPosition = dgpNone then SelectedIndex := Index
  else if SelectedIndex <> Index then
  begin
    ColExit;
    MoveColRow(DataToRawColumn(Index), Row, True, False);
    ColEnter;
  end;
end;

function TDACDBGrid.EffectivePPI: Integer;
begin
  // VCL tracks the DPI applied to the parent hierarchy, including monitor changes.
  // LOGPIXELSX from a window DC can still report the system DPI.
  Result := GetParentCurrentDpi;
  if Result <= 0 then Result := Screen.PixelsPerInch;
  if Result <= 0 then Result := 96;
end;

constructor TDACDBGrid.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csOpaque, csClickEvents];
  Width := DACDBGridDefaultWidth;
  Height := DACDBGridDefaultHeight;
  BorderStyle := bsNone;
  Ctl3D := False;
  DoubleBuffered := True;
  ParentColor := False;
  StyleElements := [];
  ReadOnly := True;
  TabStop := True;
  DefaultDrawing := False;

  FDensity := dgdStandard;
  FEmptyText := 'Nenhum registro encontrado.';
  FHotCell := MakeGridCoord(-1, -1);
  FHoverEnabled := True;
  FPressedTitleColumn := -1;
  FRowSelectionEnabled := True;
  FThemeMode := dtmInherit;
  FZebraEnabled := True;

  FSelectionOptions := TDACDBGridSelectionOptions.Create;
  FSelectionOptions.OnChange := SelectionOptionsChanged;
  FLayoutOptions := TDACDBGridLayoutOptions.Create;
  FLayoutOptions.OnChange := LayoutOptionsChanged;
  FSelectionController := TDACDBGridSelectionController.Create;
  FSortController := TDACDBGridSortController.Create;
  FSurfaceBuffer := TDACDBGridSurfaceBuffer.Create;
  FFramePainter := TDACDBGridFramePainter.Create;
  FHeaderPainter := TDACDBGridHeaderPainter.Create;
  FCellPainter := TDACDBGridCellPainter.Create;
  FBadgePainter := TDACDBGridBadgePainter.Create;
  FActionPainter := TDACDBGridActionPainter.Create;
  FPressedActionRow := -1;
  FHotActionIndex := -1;
  FTextItems := TList<TDACDBGridTextItem>.Create;
  FTextClips := TList<TRect>.Create;
  FLayoutManager := TDACDBGridLayoutManager.Create(Self, GetColumns,
    FLayoutOptions, FSortController);
  FLayoutManager.OnError := LayoutError;
  FLayoutManager.OnRestoreSort := RestoreLayoutSort;
  GetColumns.OnChange := ColumnsChanged;

  if DataLink is TDACDBGridDataLink then
    TDACDBGridDataLink(DataLink).OnChanged := DataLinkChanged;
  TDACThemeManager.RegisterListener(Self, ThemeChanged);
  UpdateNativeOptions;
  ThemeChanged(Self);
end;

destructor TDACDBGrid.Destroy;
begin
  CancelActionInteraction(True);
  GetColumns.OnChange := nil;
  if FObservedDataSet <> nil then FObservedDataSet.RemoveFreeNotification(Self);
  FObservedDataSet := nil;
  FOnActionState := nil;
  FOnActionExecute := nil;
  TDACThemeManager.UnregisterListener(Self);
  if DataLink is TDACDBGridDataLink then
    TDACDBGridDataLink(DataLink).OnChanged := nil;
  FLayoutManager.Free;
  FTextClips.Free;
  FTextItems.Free;
  FBadgePainter.Free;
  FreeAndNil(FActionPainter);
  FCellPainter.Free;
  FHeaderPainter.Free;
  FFramePainter.Free;
  FSurfaceBuffer.Free;
  FSortController.Free;
  FSelectionController.Free;
  FLayoutOptions.Free;
  FSelectionOptions.Free;
  inherited;
end;

function TDACDBGrid.BuildLayoutIdentity: string;
var
  LForm: TCustomForm;
  LScreenName: string;
begin
  LScreenName := '';
  LForm := GetParentForm(Self);
  if LForm <> nil then
    LScreenName := LForm.ClassName
  else if Owner <> nil then
    LScreenName := Owner.ClassName;
  Result := LowerCase(CurrentWindowsUser + '|' + LScreenName + '|' + Name);
end;

function TDACDBGrid.CanEditAcceptKey(Key: Char): Boolean;
begin
  Result := False;
end;

function TDACDBGrid.CanEditModify: Boolean;
begin
  Result := False;
end;

function TDACDBGrid.CanEditShow: Boolean;
begin
  Result := False;
end;

procedure TDACDBGrid.ChangeScale(M, D: Integer; isDpiChange: Boolean);
var I: Integer; Widths: TArray<Integer>;
begin
  SetLength(Widths, Columns.Count);
  for I := 0 to Columns.Count - 1 do Widths[I] := Columns[I].Width;
  inherited;
  // Frozen columns have zero native scroll width; scale their physical width.
  Columns.BeginUpdate;
  try
    for I := 0 to Min(Length(Widths), Columns.Count) - 1 do
      if Columns[I].PinPosition <> dgpNone then Columns[I].Width := MulDiv(Widths[I], M, D);
  finally Columns.EndUpdate; end;
  ThemeChanged(Self);
end;

procedure TDACDBGrid.CMEnabledChanged(var AMessage: TMessage);
begin
  CancelPinnedInteraction;
  CancelActionInteraction(True);
  ClearHover;
  FHeaderCancelled := True;
  FPressedTitleColumn := -1;
  inherited;
  ApplyDACNativeScrollBarTheme(Self, FThemeMode);
  Redraw;
end;

procedure TDACDBGrid.CMMouseLeave(var AMessage: TMessage);
begin
  FHeaderCancelled := True;
  FPressedTitleColumn := -1;
  CancelActionInteraction;
  ClearHover;
  inherited;
end;

procedure TDACDBGrid.CMParentColorChanged(var AMessage: TMessage);
begin
  inherited;
  ThemeChanged(Self);
end;

procedure TDACDBGrid.ColumnMoved(FromIndex, ToIndex: Integer);
begin
  CancelActionInteraction(True);
  ClearHover;
  if FHeaderKey <> '' then FHeaderDragged := True;
  inherited;
  FLayoutManager.ScheduleSave;
  Redraw;
end;

procedure TDACDBGrid.ColWidthsChanged;
var I: Integer;
begin
  if FApplyingPinnedLayout then Exit;
  CancelActionInteraction;
  ClearHover;
  ClampColumnWidths;
  if PinnedWidth(dgpLeft) + PinnedWidth(dgpRight) = 0 then inherited
  else
  begin
    Columns.BeginUpdate;
    try
      for I := 0 to Columns.Count - 1 do
        if (Columns[I].PinPosition = dgpNone) and Columns[I].Visible then
          Columns[I].Width := ColWidths[DataToRawColumn(I)];
    finally Columns.EndUpdate; end;
    inherited RowHeightsChanged;
  end;
  ApplyDensityMetrics;
  if (FLayoutManager <> nil) and not FLayoutManager.Applying then
    FLayoutManager.ScheduleSave;
end;

function TDACDBGrid.CreateColumns: TDBGridColumns;
begin
  Result := TDACDBGridColumns.Create(Self);
end;

function TDACDBGrid.CreateDataLink: TGridDataLink;
begin
  Result := TDACDBGridDataLink.Create(Self);
end;

var
  LocalPageReader: TDACLocalPageReader;

procedure DACRegisterLocalPageReader(Reader: TDACLocalPageReader);
begin
  LocalPageReader := Reader;
end;

procedure TDACDBGrid.ResetAccessiblePage;
begin
  FOutsidePage := nil;
  FPage := nil;
  FPageFirst := 0;
  FPageReady := False;
  DacUIAChanged(Self);
end;

procedure TDACDBGrid.LoadAccessiblePage;
var
  Source,Cursor: TDataSet;
  Revision: Cardinal;
  Page: TArray<TRowFrame>;
  First,I,J,K: Integer;
  Col: TDACDBGridColumn;
  Field,Original: TField;
  Cell: TCellFrame;
begin
  FPagePending := False;
  if not Assigned(LocalPageReader) or not DacUIAInstalled(Self) or
    not DataLink.Active or (Length(FPage) = 0) or
    (FPageRevision <> FDataRevision) then Exit;
  Revision := FDataRevision;
  Source := DataLink.DataSet;
  if (Source = nil) or (Source.State <> dsBrowse) then Exit;
  FPageReady := True;
  // Never change ActiveRecord or request remote records from an accessibility query.
  try
    Cursor := LocalPageReader(Source);
    if Cursor = nil then Exit;
    try
      First := Source.RecNo - DataLink.ActiveRecord - 1;
      if (First < 0) or (Cursor.RecordCount <= Length(FPage)) or
         (First + Length(FPage) > Cursor.RecordCount) then Exit;
      SetLength(Page,Cursor.RecordCount);
      for I := 0 to High(Page) do
      begin
        if (I >= First) and (I < First + Length(FPage)) then Continue;
        Cursor.RecNo := I+1;
        SetLength(Page[I].Cells,Length(FPage[0].Cells));
        for J := 0 to High(Page[I].Cells) do
        begin
          Cell := Default(TCellFrame);
          Cell.RawCol := FPage[0].Cells[J].RawCol;
          Cell.CheckBox := FPage[0].Cells[J].CheckBox;
          if Cell.CheckBox then
          begin
            Field := Cursor.FindField(FSelectionOptions.FieldName);
            Cell.Checked := (Field is TBooleanField) and Field.AsBoolean;
          end
          else
          begin
            K := RawToDataColumn(Cell.RawCol);
            if (K < 0) or (K >= GetColumns.Count) then Exit;
            Col := GetColumns[K];
            Original := Col.Field;
            if (Col.Actions.Count = 0) and (Original <> nil) then
            begin
              if (Original.FieldKind <> fkData) or Original.IsBlob or
                 Assigned(Original.OnGetText) then Exit;
              Field := Cursor.FindField(Col.FieldName);
              if Field = nil then Exit;
              if (Field is TNumericField) and (Original is TNumericField) then
                TNumericField(Field).DisplayFormat := TNumericField(Original).DisplayFormat;
              Cell.Text := TDACDBGridFieldTextResolver.Resolve(Field);
            end;
          end;
          Page[I].Cells[J] := Cell;
        end;
      end;
      if (Revision <> FDataRevision) or (Source <> DataLink.DataSet) then Exit;
      FOutsidePage := Page;
      FPageFirst := First;
      DacUIAChanged(Self);
    finally
      Cursor.Free;
    end;
  except
    // The visible snapshot remains usable if the optional reader is unavailable.
    FOutsidePage := nil;
    FPageFirst := 0;
  end;
end;

procedure DescribeDBGrid(Control: TObject; M: TDACAccessibilityModel);
var C: TDACDBGrid;
    R: TDACDBGrid.TRowFrame; F: TDACDBGrid.TCellFrame; I,J,K,H: Integer; Revision: Cardinal;
    Title,Prefix,Id: string; B: TRect; Head,Line,Cell,N: TDACAccessibleItem;
    Col: TDACDBGridColumn;

  function Command(RawRow,RawCol: Integer; const ActionId: string): TDACAction;
  begin
    Result := procedure(Op: TDACOperation; const Key: string; X,Y: Double; const Text: string)
      var View: TDACDBGridActionView; Column: TDACDBGridColumn;
          Context: TDACDBGridActionContext; Index: Integer;
      begin
        if (Revision <> C.FDataRevision) or C.FLoading or not C.DataLink.Active or
           (C.DataLink.DataSet.State <> dsBrowse) then Exit;
        if Op = opScrollIntoView then
        begin
          if (RawRow < C.FixedRows) or (RawRow >= C.FixedRows + Length(C.FPage)) then
            TDACDBGridDataLink(C.DataLink).MoveViewport(RawRow - C.Row);
          Exit;
        end;
        if RawRow < 0 then
        begin
          if Op = opToggle then C.ToggleSelectAll
          else
          begin
            Index := C.RawToDataColumn(RawCol);
            if (Index >= 0) and (Index < C.GetColumns.Count) then
              C.RequestSort(Index,C.FSortController.NextDirection(
                C.GetColumns[Index].EffectiveLayoutKey));
          end;
          Exit;
        end;
        if Op = opToggle then
        begin
          if C.Row = RawRow then C.ToggleCurrentSelection;
          Exit;
        end;
        if Op = opSelect then
        begin
          if C.Row <> RawRow then
            TDACDBGridDataLink(C.DataLink).MoveViewport(RawRow - C.Row);
          Exit;
        end;
        for View in C.ActionCell(RawCol,RawRow,Column,Context) do
          if View.Enabled and (Revision = C.FDataRevision) and
            (Column.Actions[View.ActionIndex].ActionId = ActionId) and
            Assigned(C.FOnActionExecute) then
          begin
            Context.ActionId := ActionId;
            C.FOnActionExecute(C,Column,Column.Actions[View.ActionIndex],Context);
            Exit;
          end;
      end;
  end;
begin
  C := TDACDBGrid(Control);
  M.Root.Kind := acDataGrid;
  M.Root.Name := C.Hint;
  M.Root.Enabled := M.Root.Enabled and not C.FLoading;
  M.Root.Patterns := [apGrid,apTable];
  if C.FRowSelectionEnabled then Include(M.Root.Patterns,apSelection);
  Revision := C.FDataRevision;
  if (Revision <> C.FPageRevision) or (Length(C.FPage) = 0) then Exit;
  Prefix := IntToStr(Revision) + '.';
  M.Root.Rows := Max(Length(C.FPage),Length(C.FOutsidePage));
  M.Root.Cols := Length(C.FPage[0].Cells);
  H := C.EffectiveHeaderHeight;
  if (dgTitles in C.Options) and (C.FixedRows > 0) then
  begin
    Head := M.Add('header','Colunas',acHeader,Rect(0,0,C.ClientWidth,H));
    for J := 0 to M.Root.Cols - 1 do
    begin
      F := C.FPage[0].Cells[J];
      B := F.Clip;
      B.Top := 0;
      B.Bottom := H;
      Col := nil;
      Title := 'Selecionar';
      if not F.CheckBox then
      begin
        K := C.RawToDataColumn(F.RawCol);
        if (K < 0) or (K >= C.GetColumns.Count) then Exit;
        Col := C.GetColumns[K];
        Title := Col.Title.Caption;
      end;
      N := M.Add('column.' + IntToStr(F.RawCol) + '.' + Title,Title,acHeaderItem,B,Head.Index);
      N.Col := J;
      if F.CheckBox and C.FSelectionOptions.AllowSelectAll then
      begin
        N.Patterns := [apToggle];
        if C.FSelectionState = dgssMixed then N.State := 2
        else N.State := Ord(C.FSelectionState = dgssChecked);
      end
      else if (Col <> nil) and Assigned(C.FOnSortRequest) and C.CanSortColumn(Col) then
        N.Patterns := [apInvoke];
      N.Act := Command(-1,F.RawCol,'');
    end;
  end;
  for I := 0 to M.Root.Rows - 1 do
  begin
    if (I >= C.FPageFirst) and (I < C.FPageFirst + Length(C.FPage)) then
      R := C.FPage[I - C.FPageFirst]
    else R := C.FOutsidePage[I];
    Line := M.Add(Prefix + 'row.' + IntToStr(I),'Linha ' + IntToStr(I+1),acDataItem,R.Bounds);
    Line.ID := C.Name + '.row.' + IntToStr(I);
    Line.Patterns := [apScrollItem];
    Line.Act := Command(I - C.FPageFirst + C.FixedRows,0,'');
    if C.FRowSelectionEnabled and not R.Bounds.IsEmpty then
    begin
      Line.Selected := R.Selected;
      Include(Line.Patterns,apSelect);
    end;
    for J := 0 to High(R.Cells) do
    begin
      F := R.Cells[J];
      Title := F.Text;
      if F.HasBadge then Title := F.Badge.TextItem.Text;
      if F.CheckBox then Title := 'Selecionar';
      Cell := M.Add(Line.Key + '.cell.' + IntToStr(F.RawCol),Title,acDataItem,F.Clip,Line.Index);
      Cell.ID := Line.ID + '.cell.' + IntToStr(F.RawCol);
      Cell.Row := I;
      Cell.Col := J;
      Cell.Patterns := [apGridItem,apTableItem,apScrollItem];
      Cell.Act := Line.Act;
      if F.CheckBox then
      begin
        N := M.Add(Cell.Key + '.check',Title,acCheckBox,F.Clip,Cell.Index);
        N.State := Ord(F.Checked);
        N.Patterns := [apToggle];
        N.Enabled := N.Enabled and F.CanCheck and (C.Row = I - C.FPageFirst + C.FixedRows);
        N.Act := Command(I - C.FPageFirst + C.FixedRows,F.RawCol,'');
      end;
      for K := 0 to High(F.Actions) do
      begin
        Id := F.ActionIds[K];
        N := M.Add(Cell.Key + '.' + Id,F.ActionNames[K],acButton,
          F.Actions[K].View.Bounds,Cell.Index);
        N.ID := Cell.ID + '.' + Id;
        N.Enabled := N.Enabled and F.Actions[K].View.Enabled and Assigned(C.FOnActionExecute);
        N.Patterns := [apInvoke];
        N.Act := Command(I - C.FPageFirst + C.FixedRows,F.RawCol,Id);
      end;
    end;
  end;
end;

procedure TDACDBGrid.CreateWnd;
begin
  inherited;
  DacUIAAttach(Self,DescribeDBGrid);
  UpdateNativeOptions;
  ApplyDACNativeScrollBarTheme(Self, FThemeMode);
  UpdateLayoutIdentity;
  FLayoutManager.Load;
  Redraw;
end;

procedure TDACDBGrid.DestroyWnd;
var
  LPendingMessage: TMsg;
  LTrack: TTrackMouseEvent;
begin
  FPagePending := False;
  ResetAccessiblePage;
  CancelPinnedInteraction;
  CancelActionInteraction(True);
  if FNativeScrollMouseTracking and HandleAllocated then
  begin
    FillChar(LTrack, SizeOf(LTrack), 0);
    LTrack.cbSize := SizeOf(LTrack);
    LTrack.dwFlags := TME_CANCEL or TME_LEAVE or TME_NONCLIENT;
    LTrack.hwndTrack := Handle;
    TrackMouseEvent(LTrack);
  end;
  if HandleAllocated then
    while PeekMessage(LPendingMessage, Handle,
      WM_DAC_DBGRID_PAINT_NATIVE_SCROLL,
      WM_DAC_DBGRID_PAINT_NATIVE_SCROLL, PM_REMOVE) do
      ;
  FNativeScrollMouseTracking := False;
  FNativeScrollPaintPending := False;
  FNativeScrollPaintActive := False;
  inherited;
end;

procedure TDACDBGrid.DataLinkChanged(Sender: TObject; AField: TField);
var Current: TDataSet;
begin
  if csDestroying in ComponentState then
    Exit;
  ResetAccessiblePage;
  Inc(FDataRevision);
  CancelPinnedInteraction;
  CancelActionInteraction;
  ClearHover;
  Current := DataLink.DataSet;
  if Current <> FObservedDataSet then
  begin
    if FObservedDataSet <> nil then
    begin
      FObservedDataSet.RemoveFreeNotification(Self);
      FPendingSortKey := '';
    end;
    FObservedDataSet := Current;
    if Current <> nil then Current.FreeNotification(Self);
    FSortController.Clear;
  end;
  if not DataLink.Active then FSortController.Clear else ValidateSort;
  RecalculateSelectionState;
  UpdateLayoutIdentity;
  FLayoutManager.Load;
  TryPendingSort;
  Redraw;
end;

procedure TDACDBGrid.DrawCell(ACol, ARow: Integer; ARect: TRect;
  AState: TGridDrawState);
begin
  { Paint owns the complete client rendering. Keeping DrawCell empty prevents
    the inherited DBGrid painter from overwriting the Skia frame. }
end;

procedure TDACDBGrid.DrawDataRows;
var
  LRevision: Cardinal;
  LRows: TArray<TRowFrame>;
  LTokens: TDACControlTokens;
  LSelectionField: TField;
  LOldActiveRecord, LRow, LPPI: Integer;
  LEnabled, LFocused, LZebra: Boolean;
  LCanvas: ISkCanvas;

  procedure PrepareActions(var ACell: TCellFrame; AColumn: TDACDBGridColumn;
    ARawRow: Integer);
  var
    LContext: TDACDBGridActionContext;
    LViews: TArray<TDACDBGridActionView>;
    LAction: TDACDBGridAction;
    I: Integer;
    LCurrent: Boolean;
  begin
    LContext := TDACDBGridActionContext.Capture(DataLink.DataSet,
      FActionKeyFields, AColumn.EffectiveLayoutKey);
    LViews := BuildActionViews(AColumn, ACell.Bounds, LContext);
    SetLength(ACell.ActionIds, Length(LViews));
    SetLength(ACell.ActionNames, Length(LViews));
    SetLength(ACell.Actions, Length(LViews));
    for I := 0 to High(LViews) do
    begin
      LAction := AColumn.Actions[LViews[I].ActionIndex];
      ACell.ActionIds[I] := LAction.ActionId;
      ACell.ActionNames[I] := LAction.Hint;
      if ACell.ActionNames[I] = '' then ACell.ActionNames[I] := LAction.Caption;
      if ACell.ActionNames[I] = '' then ACell.ActionNames[I] := LAction.ActionId;
      LCurrent := FActionMode and (ARawRow = Row) and
        (FFocusedActionId = LAction.ActionId) and
        (FFocusedActionColumn = AColumn.EffectiveLayoutKey);
      ACell.Actions[I] := TDACDBGridActionFrame.Prepare(LViews[I], LAction,
        ACell.Hot and (FHotActionIndex = LViews[I].ActionIndex),
        ((FPressedActionRow = ARawRow) and (FPressedActionId = LAction.ActionId) and
        (FPressedActionColumn = AColumn.EffectiveLayoutKey)) or
        (FActionKeyDown and LCurrent), LFocused and LCurrent);
    end;
  end;

  procedure PrepareRow(var ARow: TRowFrame; ARawRow: Integer);
  var
    LColumn: TDACDBGridColumn;
    LField: TField;
    LRawColumn, LDataColumn, LCount: Integer;
    LCell: TCellFrame;
  begin
    ARow.Selected := FRowSelectionEnabled and (ARawRow = Row);
    ARow.Bounds := CellRect(LeftCol, ARawRow);
    ARow.Bounds.Left := 0;
    ARow.Bounds.Right := FullClientRect.Right;
    LCount := 0;
    for LRawColumn := 0 to ColCount - 1 do
    begin
      LCell := Default(TCellFrame);
      LCell.RawCol := LRawColumn;
      LCell.Bounds := DisplayCellRect(LRawColumn, ARawRow);
      if LCell.Bounds.IsEmpty or (LCell.Bounds.Right <= 0) or
        (LCell.Bounds.Left >= Width) or (LCell.Bounds.Bottom <= 0) or
        (LCell.Bounds.Top >= Height) then Continue;
      LCell.Clip := ColumnClip(LRawColumn);
      if not IntersectRect(LCell.Clip, LCell.Clip, LCell.Bounds) then Continue;
      LCell.Hot := FHoverEnabled and SameGridCoord(FHotCell, MakeGridCoord(LRawColumn, ARawRow));
      LCell.CheckBox := FSelectionOptions.Enabled and (LRawColumn = 0);
      if LCell.CheckBox then
      begin
        LCell.Alignment := taCenter;
        LCell.CanCheck := (LSelectionField is TBooleanField) and LSelectionField.CanModify;
        LCell.Checked := (LSelectionField is TBooleanField) and
          TBooleanField(LSelectionField).AsBoolean;
      end
      else
      begin
        LDataColumn := RawToDataColumn(LRawColumn);
        if (LDataColumn < 0) or (LDataColumn >= GetColumns.Count) then Continue;
        LColumn := GetColumns[LDataColumn];
        LCell.Alignment := LColumn.Alignment;
        LField := LColumn.Field;
        LCell.Text := TDACDBGridFieldTextResolver.Resolve(LField);
        if LColumn.Actions.Count > 0 then
        begin
          LCell.Text := '';
          PrepareActions(LCell, LColumn, ARawRow);
        end
        else if (LColumn.BadgeMode <> dbmNone) and (LField <> nil) then
        begin
          LCell.HasBadge := FBadgePainter.Prepare(Canvas.Handle, LPPI,
            TRectF.Create(LCell.Bounds), LColumn, LField, LTokens, LCell.Badge);
          if LCell.HasBadge then LCell.Text := '';
        end;
        LCell.ShowFocus := LFocused and LColumn.AllowFocus and not FActionMode and
          (LRawColumn = Col) and (ARawRow = Row);
      end;
      if LCount = Length(ARow.Cells) then SetLength(ARow.Cells, LCount + 8);
      ARow.Cells[LCount] := LCell;
      Inc(LCount);
    end;
    SetLength(ARow.Cells, LCount);
  end;

  procedure DrawRow(const ARow: TRowFrame; AIndex: Integer);
  var
    I, J: Integer;
  begin
    FCellPainter.DrawRowBackground(LCanvas, TRectF.Create(ARow.Bounds),
      AIndex, ARow.Selected, LEnabled, LZebra, LTokens, LPPI);
    for I := 0 to High(ARow.Cells) do
      with ARow.Cells[I] do
      begin
        LCanvas.Save;
        try
          LCanvas.ClipRect(TRectF.Create(Clip));
          FCellPainter.Draw(LCanvas, TRectF.Create(Bounds), Text, Alignment, AIndex,
            ARow.Selected, Hot, LEnabled, CheckBox, Checked, False, LZebra,
            LTokens, FTextItems, LPPI);
          if HasBadge then FBadgePainter.DrawPrepared(LCanvas, Badge, FTextItems);
          for J := 0 to High(Actions) do
            FActionPainter.DrawPrepared(LCanvas, Actions[J], LPPI, LTokens, FTextItems);
          if ShowFocus then FCellPainter.DrawFocus(LCanvas, TRectF.Create(Bounds), LTokens, LPPI);
        finally
          FinishColumnPaint(Clip);
        end;
      end;
    if ARow.Selected then
      FCellPainter.DrawRowMarker(LCanvas, TRectF.Create(ARow.Bounds), LTokens, LPPI);
  end;

begin
  if not DataLink.Active or (DataLink.DataSet = nil) or (DataLink.RecordCount <= 0) then Exit;
  LTokens := TDACComponentStyle.ResolveForSurface(Self, FThemeMode).Tokens.Controls;
  LPPI := EffectivePPI;
  LEnabled := Enabled and not FLoading;
  LFocused := Focused;
  LZebra := FZebraEnabled;
  LSelectionField := nil;
  if FSelectionOptions.Enabled then
    LSelectionField := DataLink.DataSet.FindField(FSelectionOptions.FieldName);
  SetLength(LRows, Max(0, Min(RowCount - FixedRows, DataLink.RecordCount)));
  LRevision := FDataRevision;
  LOldActiveRecord := DataLink.ActiveRecord;
  try
    for LRow := 0 to High(LRows) do
    begin
      DataLink.ActiveRecord := LRow;
      PrepareRow(LRows[LRow], FixedRows + LRow);
    end;
  finally
    DataLink.ActiveRecord := LOldActiveRecord;
  end;
  // Publish the prepared buffer. UIA never walks the data link.
  if (LRevision = FDataRevision) and DacUIAInstalled(Self) then
  begin
    if (Length(FPage) <> Length(LRows)) or
       ((Length(LRows) > 0) and (Length(FPage) > 0) and
        (Length(FPage[0].Cells) <> Length(LRows[0].Cells))) then
      ResetAccessiblePage;
    FPage := LRows;
    FPageRevision := LRevision;
    if Assigned(LocalPageReader) and not FPageReady and not FPagePending then
      FPagePending := PostMessage(Handle,WM_DAC_LOAD_UIA_PAGE,0,0);
    DacUIAChanged(Self);
  end;
  // No cursor, field or action notification survives into the drawing pass.
  LCanvas := FSurfaceBuffer.Surface.Canvas;
  for LRow := 0 to High(LRows) do DrawRow(LRows[LRow], LRow);
end;

procedure TDACDBGrid.DrawHeaders;
var
  LAlignment: TAlignment;
  LCaption: string;
  LColumn: TDACDBGridColumn;
  LDataColumn: Integer;
  LDirection: TDACDBGridSortDirection;
  LRawColumn: Integer;
  LRect, Clip: TRect;
  LTokens: TDACControlTokens;
begin
  if not (dgTitles in Options) or (FixedRows = 0) then
    Exit;
  LTokens := TDACComponentStyle.ResolveForSurface(Self,
    FThemeMode).Tokens.Controls;
  for LRawColumn := 0 to ColCount - 1 do
  begin
    LRect := DisplayCellRect(LRawColumn, 0);
    if LRect.IsEmpty or (LRect.Right <= 0) or (LRect.Left >= Width) then
      Continue;
    Clip := ColumnClip(LRawColumn);
    if not IntersectRect(Clip, Clip, LRect) then Continue;
    FSurfaceBuffer.Surface.Canvas.Save;
    try
      FSurfaceBuffer.Surface.Canvas.ClipRect(TRectF.Create(Clip));
      if FSelectionOptions.Enabled and (LRawColumn = 0) then
      begin
        FHeaderPainter.Draw(FSurfaceBuffer.Surface.Canvas, TRectF.Create(LRect),
          '', taCenter, SameGridCoord(FHotCell, MakeGridCoord(LRawColumn, 0)),
          FPressedTitleColumn = LRawColumn, True, FSelectionState, dgsNone,
          LTokens, FTextItems, EffectivePPI);
        Continue;
      end;
      LDataColumn := RawToDataColumn(LRawColumn);
      if (LDataColumn < 0) or (LDataColumn >= GetColumns.Count) then
        Continue;
      LColumn := GetColumns[LDataColumn];
      LCaption := LColumn.Title.Caption;
      LAlignment := LColumn.Title.Alignment;
      LDirection := dgsNone;
      if SameText(FSortController.Key, LColumn.EffectiveLayoutKey) then
        LDirection := FSortController.Direction;
      FHeaderPainter.Draw(FSurfaceBuffer.Surface.Canvas, TRectF.Create(LRect),
        LCaption, LAlignment,
        SameGridCoord(FHotCell, MakeGridCoord(LRawColumn, 0)),
        FPressedTitleColumn = LRawColumn, False, dgssUnchecked, LDirection,
        LTokens, FTextItems, EffectivePPI);
    finally
      FinishColumnPaint(Clip);
    end;
  end;
end;

function TDACDBGrid.GetColumns: TDACDBGridColumns;
begin
  Result := inherited Columns as TDACDBGridColumns;
end;

procedure TDACDBGrid.ApplyDensityMetrics;
var
  LHeaderHeight: Integer;
  LRowHeight: Integer;
begin
  if FLayoutManager <> nil then FLayoutManager.PixelsPerInch := EffectivePPI;
  if FApplyingDensityMetrics or (csDestroying in ComponentState) then
    Exit;
  FApplyingDensityMetrics := True;
  try
    LRowHeight := RowHeightForDensity;
    if DefaultRowHeight <> LRowHeight then
      DefaultRowHeight := LRowHeight;
    if (dgTitles in Options) and (FixedRows > 0) and (RowCount > 0) then
    begin
      LHeaderHeight := HeaderHeight;
      if RowHeights[0] <> LHeaderHeight then
        RowHeights[0] := LHeaderHeight;
    end;
  finally
    FApplyingDensityMetrics := False;
  end;
end;

function TDACDBGrid.EffectiveHeaderHeight: Integer;
begin
  if not (dgTitles in Options) then
    Exit(0);
  Result := HeaderHeight;
  if (dgTitles in Options) and (FixedRows > 0) and (RowCount > 0) and
    (RowHeights[0] > 0) then
    Result := RowHeights[0];
end;

function TDACDBGrid.HeaderHeight: Integer;
var
  LTokens: TDACControlTokens;
begin
  LTokens := TDACComponentStyle.ResolveForSurface(Self,
    FThemeMode).Tokens.Controls;
  case FDensity of
    dgdCompact: Result := Pixels(Round(LTokens.DataGridSmallHeaderHeight));
    dgdComfortable: Result := Pixels(Round(LTokens.DataGridLargeHeaderHeight));
  else
    Result := Pixels(Round(LTokens.DataGridMediumHeaderHeight));
  end;
end;

procedure TDACDBGrid.CancelActionInteraction(const AExitMode: Boolean);
begin
  FPressedActionId := '';
  FPressedActionColumn := '';
  FPressedActionRow := -1;
  FHotActionIndex := -1;
  if AExitMode then
  begin
    FActionMode := False;
    FActionKeyDown := False;
    FFocusedActionId := '';
    FFocusedActionColumn := '';
  end;
  if FActionMouse and HandleAllocated and (GetCapture = Handle) then
    MouseCapture := False;
end;

procedure TDACDBGrid.SetActionKeyFields(const AValue: string);
begin
  if FActionKeyFields = AValue then Exit;
  FActionKeyFields := AValue;
  CancelActionInteraction(True);
  Redraw;
end;

function TDACDBGrid.BuildActionViews(AColumn: TDACDBGridColumn;
  const ARect: TRect; const AContext: TDACDBGridActionContext): TArray<TDACDBGridActionView>;
var
  I, X, W, H, Gap, Inset, Count: Integer;
  Visible, ActionEnabled: Boolean;
  Action: TDACDBGridAction;
  Context: TDACDBGridActionContext;
  Tokens: TDACControlTokens;
  Revision: Cardinal;
  Clip: TRect;
begin
  Result := nil;
  if AColumn = nil then Exit;
  Tokens := TDACComponentStyle.ResolveForSurface(Self, FThemeMode).Tokens.Controls;
  Inset := Pixels(Round(Tokens.DataGridActionInset));
  Gap := Pixels(Round(Tokens.ButtonContentGap));
  H := Min(Pixels(Round(Tokens.ButtonSmall.Height)), ARect.Height - Inset);
  if H <= 0 then Exit;
  Clip := ColumnClip(DataToRawColumn(AColumn.Index));
  X := ARect.Left + Inset;
  SetLength(Result, AColumn.Actions.Count);
  Count := 0;
  for I := 0 to AColumn.Actions.Count - 1 do
  begin
    Action := AColumn.Actions[I];
    Visible := Action.Visible;
    ActionEnabled := Action.Enabled and Enabled and not FLoading;
    Context := AContext;
    Context.ActionId := Action.ActionId;
    if Visible and not FLoading and not (csDesigning in ComponentState) and
      Assigned(FOnActionState) and not FQueryingAction then
    begin
      Revision := FDataRevision;
      FQueryingAction := True;
      try
        FOnActionState(Self, AColumn, Action, Context, Visible, ActionEnabled);
      finally FQueryingAction := False; end;
      if Revision <> FDataRevision then
        raise EInvalidOperation.Create('OnActionState must not navigate or modify the dataset.');
    end;
    Visible := Visible and Action.Visible;
    ActionEnabled := ActionEnabled and Action.Enabled and Enabled and not FLoading;
    if not Visible then Continue;
    W := Pixels(Action.Width);
    // Never display or activate a button partially outside its own cell.
    if (X + W > ARect.Right - Inset) or (X + W > Clip.Right - Inset) then Break;
    if X < Clip.Left + Inset then begin Inc(X, W + Gap); Continue; end;
    Result[Count].ActionIndex := I;
    Result[Count].Bounds := Rect(X, ARect.Top + (ARect.Height - H) div 2,
      X + W, ARect.Top + (ARect.Height + H) div 2);
    Result[Count].Enabled := ActionEnabled;
    Inc(Count);
    Inc(X, W + Gap);
  end;
  SetLength(Result, Count);
end;

function TDACDBGrid.ActionCell(const ACol, ARow: Integer;
  out AColumn: TDACDBGridColumn; out AContext: TDACDBGridActionContext): TArray<TDACDBGridActionView>;
var I, OldRecord: Integer;
begin
  Result := nil;
  AColumn := nil;
  AContext := Default(TDACDBGridActionContext);
  if FLoading or FQueryingAction or not Enabled or
    ([csLoading, csDestroying, csDesigning] * ComponentState <> []) or
    not DataLink.Active or (DataLink.DataSet = nil) or
    (DataLink.DataSet.State <> dsBrowse) or (DataLink.RecordCount <= 0) or
    (ARow < FixedRows) or (ARow >= RowCount) or
    (ARow - FixedRows >= DataLink.RecordCount) or
    (ACol < 0) or (ACol >= ColCount) then Exit;
  if FSelectionOptions.Enabled and (ACol = 0) then Exit;
  I := RawToDataColumn(ACol);
  if (I < 0) or (I >= GetColumns.Count) then Exit;
  AColumn := GetColumns[I];
  if not AColumn.Visible or (AColumn.Actions.Count = 0) then Exit;
  OldRecord := DataLink.ActiveRecord;
  try
    DataLink.ActiveRecord := ARow - FixedRows;
    AContext := TDACDBGridActionContext.Capture(DataLink.DataSet,
      FActionKeyFields, AColumn.EffectiveLayoutKey);
    Result := BuildActionViews(AColumn, DisplayCellRect(ACol, ARow), AContext);
  finally DataLink.ActiveRecord := OldRecord; end;
end;

function TDACDBGrid.ActionHit(const X, Y: Integer; out AColumn: TDACDBGridColumn;
  out AView: TDACDBGridActionView; out AContext: TDACDBGridActionContext): Boolean;
var Cell: TGridCoord; View: TDACDBGridActionView;
begin
  Result := False;
  AColumn := nil;
  AView := Default(TDACDBGridActionView);
  AContext := Default(TDACDBGridActionContext);
  if not HandleAllocated or (X < 0) or (Y < 0) or (X >= FullClientRect.Right) or
    (Y >= ClientHeight) then Exit;
  Cell := DisplayMouseCoord(X, Y);
  for View in ActionCell(Cell.X, Cell.Y, AColumn, AContext) do
    if PtInRect(View.Bounds, Point(X, Y)) then
    begin
      AView := View;
      AContext.ActionId := AColumn.Actions[View.ActionIndex].ActionId;
      Exit(True);
    end;
end;

procedure TDACDBGrid.InvalidateHoverCell(const ACell: TGridCoord);
var R: TRect;
begin
  if not HandleAllocated or (csDestroying in ComponentState) then Exit;
  R := DisplayCellRect(ACell.X, ACell.Y);
  if not R.IsEmpty then Winapi.Windows.InvalidateRect(Handle, @R, False);
end;

procedure TDACDBGrid.ClearHover;
var Old: TGridCoord;
begin
  Old := FHotCell;
  FHotCell := MakeGridCoord(-1, -1);
  FHotActionIndex := -1;
  if Cursor <> crDefault then Cursor := crDefault;
  if (Old.X >= 0) and HandleAllocated then
  begin
    InvalidateHoverCell(Old);
    if not (csDestroying in ComponentState) then Application.CancelHint;
  end;
end;

procedure TDACDBGrid.UpdateHover(const X, Y: Integer);
var Cell, Old: TGridCoord; Column: TDACDBGridColumn;
  View: TDACDBGridActionView; Context: TDACDBGridActionContext;
  Hot, Direction: Integer; NewCursor: TCursor; Hit: Boolean;
begin
  Cell := MakeGridCoord(-1, -1);
  Hot := -1; NewCursor := crDefault; Hit := False;
  if Enabled and not FLoading and HandleAllocated and
    (X >= 0) and (Y >= 0) and (X < FullClientRect.Right) and (Y < ClientHeight) then
  begin
    Cell := DisplayMouseCoord(X, Y);
    if (Cell.Y >= FixedRows) and (not DataLink.Active or
      (Cell.Y - FixedRows >= DataLink.RecordCount)) then Cell := MakeGridCoord(-1, -1);
    if (Cell.Y = 0) and (ResizeColumnAt(X, Y, Direction) >= 0) then
    begin Cell := MakeGridCoord(-1, -1); NewCursor := crHSplit; end
    else if (Cell.Y = 0) and (RawToDataColumn(Cell.X) >= 0) and
      (RawToDataColumn(Cell.X) < GetColumns.Count) and
      CanSortColumn(GetColumns[RawToDataColumn(Cell.X)]) and DataLink.Active then
      NewCursor := crHandPoint;
    Hit := ActionHit(X, Y, Column, View, Context);
    if Hit then
    begin
      Hot := View.ActionIndex;
      if View.Enabled then NewCursor := crHandPoint;
    end;
  end;
  if FActionMouse and (FPressedActionId <> '') and
    (not Hit or not View.Enabled or (Context.ActionId <> FPressedActionId) or
      (Context.ColumnKey <> FPressedActionColumn) or (Cell.Y <> FPressedActionRow)) then
    CancelActionInteraction;
  if not FHoverEnabled or FHeaderDragged or FHeaderSizing then
  begin Cell := MakeGridCoord(-1, -1); Hot := -1; end;
  if Cursor <> NewCursor then Cursor := NewCursor;
  if not SameGridCoord(Cell, FHotCell) or (Hot <> FHotActionIndex) then
  begin
    Old := FHotCell;
    FHotCell := Cell; FHotActionIndex := Hot;
    InvalidateHoverCell(Old);
    if not SameGridCoord(Old, Cell) then InvalidateHoverCell(Cell);
    Application.CancelHint;
  end;
end;

procedure TDACDBGrid.ClampColumnWidths;
var I, Minimum: Integer;
begin
  if FClampingColumns or (csLoading in ComponentState) or
    (csDestroying in ComponentState) then Exit;
  FClampingColumns := True;
  try
    for I := 0 to GetColumns.Count - 1 do
    begin
      Minimum := Pixels(GetColumns[I].MinWidth);
      if GetColumns[I].Width < Minimum then GetColumns[I].Width := Minimum;
    end;
  finally FClampingColumns := False; end;
end;

procedure TDACDBGrid.ColumnsChanged(Sender: TObject);
begin
  ResetAccessiblePage;
  FHeaderCancelled := True;
  FPressedTitleColumn := -1;
  CancelActionInteraction;
  ClearHover;
  ClampColumnWidths;
  SetColumnAttributes;
  Redraw;
  if (FLayoutManager <> nil) and not FLayoutManager.Applying then ValidateSort;
end;

function TDACDBGrid.CanSortColumn(AColumn: TDACDBGridColumn): Boolean;
begin
  Result := (AColumn <> nil) and AColumn.Sortable and
    (AColumn.FieldName <> '') and (AColumn.Field <> nil) and
    not AColumn.Field.IsBlob and (AColumn.Field.FieldKind = fkData);
end;

function TDACDBGrid.GetSortKey: string;
begin Result := FSortController.Key; end;

function TDACDBGrid.GetSortDirection: TDACDBGridSortDirection;
begin Result := FSortController.Direction; end;

procedure TDACDBGrid.ValidateSort;
var I: Integer;
begin
  if (FSortController = nil) or (FSortController.Direction = dgsNone) then Exit;
  for I := 0 to GetColumns.Count - 1 do
    if SameText(GetColumns[I].EffectiveLayoutKey, FSortController.Key) and
      CanSortColumn(GetColumns[I]) and
      SameText(GetColumns[I].FieldName, FSortController.FieldName) then Exit;
  FSortController.Clear;
end;

function TDACDBGrid.RequestSort(const AColumnIndex: Integer;
  const ADirection: TDACDBGridSortDirection): Boolean;
var Accepted: Boolean; Key, FieldName: string; I: Integer;
begin
  Result := False;
  if FSorting or not Enabled or FLoading or
    ([csLoading, csDesigning, csDestroying] * ComponentState <> []) or
    not DataLink.Active or (DataLink.DataSet = nil) or
    (DataLink.DataSet.State <> dsBrowse) or (AColumnIndex < 0) or
    (AColumnIndex >= GetColumns.Count) or not Assigned(FOnSortRequest) or
    not CanSortColumn(GetColumns[AColumnIndex]) then Exit;
  Key := GetColumns[AColumnIndex].EffectiveLayoutKey;
  FieldName := GetColumns[AColumnIndex].FieldName;
  CancelActionInteraction;
  ClearHover;
  Accepted := False;
  FSorting := True;
  try
    FOnSortRequest(Self, GetColumns[AColumnIndex], FieldName, ADirection, Accepted);
  finally FSorting := False; end;
  if not Accepted then Exit;
  // Resolve by identity again; a handler may have reorganized the columns.
  for I := 0 to GetColumns.Count - 1 do
    if SameText(Key, GetColumns[I].EffectiveLayoutKey) and
      SameText(FieldName, GetColumns[I].FieldName) and CanSortColumn(GetColumns[I]) then
    begin
      FSortController.Accept(Key, ADirection, FieldName);
      FPendingSortKey := '';
      if not FRestoringSort then FLayoutManager.ScheduleSave;
      Redraw;
      Exit(True);
    end;
  FSortController.Clear;
end;

procedure TDACDBGrid.RestoreLayoutSort(const AKey, AFieldName: string;
  const ADirection: TDACDBGridSortDirection);
begin
  FPendingSortKey := AKey; FPendingSortField := AFieldName;
  FPendingSortDirection := ADirection;
  TryPendingSort;
end;

procedure TDACDBGrid.TryPendingSort;
var I: Integer; Key, FieldName: string; Direction: TDACDBGridSortDirection;
begin
  if FSorting or FRestoringSort or (FPendingSortKey = '') or
    not DataLink.Active or (DataLink.DataSet = nil) then Exit;
  Key := FPendingSortKey; FieldName := FPendingSortField; Direction := FPendingSortDirection;
  FPendingSortKey := '';
  for I := 0 to GetColumns.Count - 1 do
    if SameText(GetColumns[I].EffectiveLayoutKey, Key) and
      ((FieldName = '') or SameText(FieldName, GetColumns[I].FieldName)) then
    begin
      FRestoringSort := True;
      try RequestSort(I, Direction); finally FRestoringSort := False; end;
      Exit;
    end;
end;

procedure TDACDBGrid.Notification(AComponent: TComponent; Operation: TOperation);
begin
  if (Operation = opRemove) and (AComponent = FObservedDataSet) then
  begin
    FObservedDataSet := nil;
    if FSortController <> nil then FSortController.Clear;
    FPendingSortKey := '';
  end;
  inherited;
end;

function TDACDBGrid.SelectCell(ACol, ARow: Longint): Boolean;
var Index: Integer;
begin
  Result := inherited SelectCell(ACol, ARow);
  if not Result or FRowSelectionEnabled or (ACol = Col) then Exit;
  Index := RawToDataColumn(ACol);
  if (Index >= 0) and (Index < Columns.Count) then
    Result := Columns[Index].AllowFocus;
end;

function TDACDBGrid.CanGridAcceptKey(Key: Word; Shift: TShiftState): Boolean;
var I, J, N, Current, Step, Target, NavKey: Integer;
  Order: TArray<Integer>;
  Sides: array[0..2] of TDACDBGridPinPosition; Restricted, WrapRow: Boolean;
begin
  Result := inherited CanGridAcceptKey(Key, Shift);
  if not Result or FRowSelectionEnabled or not DataLink.Active or
    (ssAlt in Shift) then Exit;
  if not (Key in [VK_LEFT, VK_RIGHT, VK_HOME, VK_END, VK_TAB]) then Exit;
  if (ssCtrl in Shift) and (Key in [VK_HOME, VK_END, VK_TAB]) then Exit;
  Restricted := False;
  for I := 0 to Columns.Count - 1 do
    if Columns[I].Visible and (not Columns[I].AllowFocus or
      (Columns[I].PinPosition <> dgpNone)) then Restricted := True;
  if not Restricted then Exit;
  // Called by native KeyDown after OnKeyDown, so the consumer still sees one event.
  Result := False;
  NavKey := Key;
  if UseRightToLeftAlignment then
    if Key = VK_LEFT then NavKey := VK_RIGHT
    else if Key = VK_RIGHT then NavKey := VK_LEFT;
  Step := 1;
  if (NavKey = VK_LEFT) or (NavKey = VK_END) or
    ((NavKey = VK_TAB) and (ssShift in Shift)) then Step := -1;
  SetLength(Order, Columns.Count);
  Sides[0] := dgpLeft; Sides[1] := dgpNone; Sides[2] := dgpRight;
  N := 0; Current := 0;
  for J := 0 to 2 do
    for I := 0 to Columns.Count - 1 do
      if Columns[I].PinPosition = Sides[J] then
      begin
        Order[N] := I;
        if I = SelectedIndex then Current := N;
        Inc(N);
      end;
  Target := Current + Step;
  if NavKey = VK_HOME then
  begin Target := 0; Step := 1; end;
  if NavKey = VK_END then
  begin Target := Columns.Count - 1; Step := -1; end;
  // Ctrl+Left/Right use the native first/last-column semantics.
  if (ssCtrl in Shift) and (NavKey = VK_LEFT) then begin Target := 0; Step := 1; end;
  if (ssCtrl in Shift) and (NavKey = VK_RIGHT) then begin Target := Columns.Count - 1; Step := -1; end;
  WrapRow := False;
  for I := 0 to Columns.Count * 2 - 1 do
  begin
    if (Target < 0) or (Target >= Columns.Count) then
    begin
      if (NavKey <> VK_TAB) or WrapRow then Exit;
      WrapRow := True;
      if Step > 0 then Target := 0 else Target := Columns.Count - 1;
    end;
    if Columns[Order[Target]].Visible and Columns[Order[Target]].AllowFocus then
    begin
      CancelActionInteraction(True);
      if WrapRow then
        if Step > 0 then DataLink.DataSet.Next else DataLink.DataSet.Prior;
      SelectDisplayColumn(Order[Target]);
      Exit;
    end;
    Inc(Target, Step);
  end;
end;

procedure TDACDBGrid.TopLeftChanged;
begin
  FWideKey := ''; FWideOffset := 0;
  CancelActionInteraction;
  ClearHover;
  inherited;
  Invalidate;
end;

procedure TDACDBGrid.CMHintShow(var AMessage: TCMHintShow);
var Column: TDACDBGridColumn; View: TDACDBGridActionView;
  Context: TDACDBGridActionContext; Cell: TGridCoord;
  Text: string; R, FullBounds: TRect; OldRecord, Index: Integer;
begin
  if not Enabled or FLoading or FHeaderDragged or FHeaderSizing then
  begin AMessage.Result := 1; Exit; end;
  if ActionHit(AMessage.HintInfo^.CursorPos.X, AMessage.HintInfo^.CursorPos.Y,
    Column, View, Context) then
  begin
    AMessage.HintInfo^.HintStr := Column.Actions[View.ActionIndex].Hint;
    AMessage.HintInfo^.CursorRect := View.Bounds;
    AMessage.Result := Ord(AMessage.HintInfo^.HintStr = '');
    Exit;
  end;
  Cell := DisplayMouseCoord(AMessage.HintInfo^.CursorPos.X, AMessage.HintInfo^.CursorPos.Y);
  Index := RawToDataColumn(Cell.X);
  if (Index < 0) or (Index >= GetColumns.Count) or (Cell.Y < 0) then
  begin inherited; Exit; end;
  Column := GetColumns[Index];
  FullBounds := DisplayCellRect(Cell.X, Cell.Y);
  IntersectRect(R, FullBounds, ColumnClip(Cell.X));
  Text := '';
  if Cell.Y = 0 then
  begin
    Text := Column.TitleHint;
    if Text = '' then Text := Column.Title.Caption;
  end
  else if DataLink.Active and (Cell.Y - FixedRows < DataLink.RecordCount) then
  begin
    Text := Column.Hint;
    if (Text = '') and (Column.Actions.Count = 0) then
    begin
      OldRecord := DataLink.ActiveRecord;
      try
        DataLink.ActiveRecord := Cell.Y - FixedRows;
        if (Column.Field <> nil) and Column.Field.IsBlob then Text := Column.Field.AsString
        else Text := TDACDBGridFieldTextResolver.Resolve(Column.Field);
      finally DataLink.ActiveRecord := OldRecord; end;
      if EqualRect(R, FullBounds) and (DACMeasureDBGridText(Canvas.Handle, TDACComponentStyle.FontFamily,
        Text, DACDBGridDefaultFontSize, False, EffectivePPI).cx <= R.Width - Pixels(24)) and
        (Pos(#13, Text) = 0) and (Pos(#10, Text) = 0) then Text := '';
    end;
  end;
  AMessage.HintInfo^.HintStr := Text;
  AMessage.HintInfo^.CursorRect := R;
  AMessage.Result := Ord(Text = '');
end;

function TDACDBGrid.FocusAction(const ADirection: Integer;
  const AEnterMode: Boolean): Boolean;
var I, J, Current, Next, RawColumn: Integer;
  CellBounds: TRect;
  Column: TDACDBGridColumn; Context: TDACDBGridActionContext;
  Views: TArray<TDACDBGridActionView>;
  Eligible: TList<Integer>;
begin
  Result := False;
  if not HandleAllocated or FLoading or not Enabled or not DataLink.Active or
    (DataLink.RecordCount <= 0) then Exit;
  Eligible := TList<Integer>.Create;
  try
    for I := 0 to GetColumns.Count - 1 do
    begin
      if not GetColumns[I].Visible or (GetColumns[I].Actions.Count = 0) then Continue;
      if not AEnterMode and (GetColumns[I].EffectiveLayoutKey <> FFocusedActionColumn) then Continue;
      if AEnterMode and (SelectedIndex >= 0) and (SelectedIndex < GetColumns.Count) and
        (GetColumns[SelectedIndex].Actions.Count > 0) and (I <> SelectedIndex) then Continue;
      RawColumn := DataToRawColumn(I);
      if AEnterMode and (GetColumns[I].PinPosition = dgpNone) then
      begin
        CellBounds := DisplayCellRect(RawColumn, Row);
        if CellBounds.IsEmpty or (RawColumn < LeftCol) or
          (CellBounds.Left < 0) or (CellBounds.Right > ClientWidth) then
          LeftCol := Max(FixedCols, RawColumn);
      end;
      Views := ActionCell(RawColumn, Row, Column, Context);
      Eligible.Clear;
      Current := -1;
      for J := 0 to Length(Views) - 1 do
        if Views[J].Enabled then
        begin
          if GetColumns[I].Actions[Views[J].ActionIndex].ActionId = FFocusedActionId then
            Current := Eligible.Count;
          Eligible.Add(Views[J].ActionIndex);
        end;
      if Eligible.Count = 0 then Continue;
      if AEnterMode then Next := 0
      else Next := (Current + ADirection + Eligible.Count) mod Eligible.Count;
      FActionMode := True;
      FFocusedActionColumn := Column.EffectiveLayoutKey;
      FFocusedActionId := Column.Actions[Eligible[Next]].ActionId;
      if not FRowSelectionEnabled then SelectDisplayColumn(I);
      Redraw;
      Exit(True);
    end;
  finally Eligible.Free; end;
end;

procedure TDACDBGrid.ExecuteFocusedAction;
var I: Integer; Column: TDACDBGridColumn; View: TDACDBGridActionView;
  Context: TDACDBGridActionContext;
begin
  if not FActionMode then Exit;
  for I := 0 to GetColumns.Count - 1 do
    if GetColumns[I].EffectiveLayoutKey = FFocusedActionColumn then
    begin
      for View in ActionCell(DataToRawColumn(I), Row, Column, Context) do
        if View.Enabled and (Column.Actions[View.ActionIndex].ActionId = FFocusedActionId) then
        begin
          Context.ActionId := FFocusedActionId;
          if Assigned(FOnActionExecute) then
            FOnActionExecute(Self, Column, Column.Actions[View.ActionIndex], Context);
          Exit;
        end;
      Exit;
    end;
end;

procedure TDACDBGrid.Click;
begin
  if not FActionMouse then inherited;
end;

procedure TDACDBGrid.KeyDown(var Key: Word; Shift: TShiftState);
var Direction: Integer;
begin
  if not FActionMode and (Key = VK_RETURN) and (Shift = [ssCtrl]) and
    (SelectedIndex >= 0) and (SelectedIndex < GetColumns.Count) then
  begin
    RequestSort(SelectedIndex, FSortController.NextDirection(GetColumns[SelectedIndex].EffectiveLayoutKey));
    Key := 0; Exit;
  end;
  if (Key = VK_F2) and (Shift = []) and FocusAction(1, True) then
  begin Key := 0; Exit; end;
  if FActionMode then
  begin
    case Key of
      VK_ESCAPE:
        begin CancelActionInteraction(True); Redraw; Key := 0; Exit; end;
      VK_LEFT, VK_RIGHT, VK_TAB:
        if not (ssCtrl in Shift) and not (ssAlt in Shift) then
        begin
          Direction := 1;
          if (Key = VK_LEFT) or ((Key = VK_TAB) and (ssShift in Shift)) then Direction := -1;
          FocusAction(Direction, False);
          Key := 0; Exit;
        end;
      VK_RETURN, VK_SPACE:
        if Shift = [] then
        begin
          Key := 0;
          if not FActionKeyDown then
          begin
            FActionKeyDown := True;
            Redraw;
            ExecuteFocusedAction;
          end;
          Exit;
        end;
    else
      CancelActionInteraction(True);
    end;
  end;
  if (Key = VK_SPACE) and FSelectionOptions.Enabled and Enabled and not FLoading then
  begin
    ToggleCurrentSelection;
    Key := 0; Exit;
  end;
  inherited;
end;

procedure TDACDBGrid.KeyUp(var Key: Word; Shift: TShiftState);
begin
  if Key in [VK_RETURN, VK_SPACE] then
  begin FActionKeyDown := False; Redraw; end;
  inherited;
end;

procedure TDACDBGrid.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var Cell: TGridCoord; Column: TDACDBGridColumn; View: TDACDBGridActionView;
  ViewportColumn, ResizeIndex, Direction, DataIndex: Integer;
  Context: TDACDBGridActionContext;
begin
  CancelActionInteraction;
  FActionMouse := False;
  FOverlayMouse := False; FResizeKey := '';
  FHeaderKey := ''; FHeaderDragged := False; FHeaderSizing := False;
  FHeaderCancelled := False;
  Cell := DisplayMouseCoord(X, Y);
  if (Button = mbLeft) and ActionHit(X, Y, Column, View, Context) then
  begin
    FActionMouse := True;
    if not View.Enabled or (ssDouble in Shift) or not CanFocus then Exit;
    ViewportColumn := LeftCol;
    if not Focused then SetFocus;
    // Native row navigation can clamp a row-select grid to its first column.
    // Keep the horizontal viewport of the action that was actually clicked.
    if Cell.Y <> Row then
      TDACDBGridDataLink(DataLink).MoveViewport(Cell.Y - Row);
    if FRowSelectionEnabled and (LeftCol <> ViewportColumn) then
      LeftCol := Min(ColCount - 1, Max(FixedCols, ViewportColumn));
    if not ActionHit(X, Y, Column, View, Context) or not View.Enabled or
      (DisplayMouseCoord(X, Y).Y <> Row) then Exit;
    if not FRowSelectionEnabled then SelectDisplayColumn(Column.Index);
    FActionMode := True;
    FFocusedActionId := Context.ActionId;
    FFocusedActionColumn := Context.ColumnKey;
    FPressedActionId := Context.ActionId;
    FPressedActionColumn := Context.ColumnKey;
    FPressedActionRow := Row;
    FPressedActionRevision := FDataRevision;
    MouseCapture := True;
    Redraw;
    Exit;
  end;
  FActionMode := False;
  if (Button = mbLeft) and (PinnedWidth(dgpLeft) + PinnedWidth(dgpRight) > 0) then
  begin
    ResizeIndex := ResizeColumnAt(X, Y, Direction);
    if ResizeIndex >= 0 then
    begin
      FResizeKey := Columns[ResizeIndex].EffectiveLayoutKey;
      FResizeX := X; FResizeWidth := Columns[ResizeIndex].Width;
      FResizeDirection := Direction;
      if CanFocus then SetFocus;
      MouseCapture := True;
      Exit;
    end;
  end;
  DataIndex := RawToDataColumn(Cell.X);
  if ((Cell.Y = 0) and (PinnedWidth(dgpLeft) + PinnedWidth(dgpRight) > 0)) or
    ((Cell.X = 0) and (SelectionWidth > 0)) or
    ((DataIndex >= 0) and (DataIndex < Columns.Count) and
      (Columns[DataIndex].PinPosition <> dgpNone)) then
  begin
    if not Enabled or FLoading or not CanFocus then Exit;
    if not Focused then SetFocus;
    if ssDouble in Shift then
    begin
      if Cell.Y >= FixedRows then DblClick;
      FOverlayMouse := True; FOverlayDown := MakeGridCoord(-1,-1);
      MouseCapture := True;
      Exit;
    end;
    if Cell.Y >= FixedRows then
    begin
      if not DataLink.Active or (DataLink.DataSet.State <> dsBrowse) or
        (Cell.Y - FixedRows >= DataLink.RecordCount) then Exit;
      ViewportColumn := LeftCol;
      if Cell.Y <> Row then TDACDBGridDataLink(DataLink).MoveViewport(Cell.Y - Row);
      if LeftCol <> ViewportColumn then LeftCol := ViewportColumn;
      if not FRowSelectionEnabled and (DataIndex >= 0) then SelectDisplayColumn(DataIndex);
    end;
    FOverlayMouse := (Button = mbLeft) and not (ssDouble in Shift);
    FOverlayDown := Cell;
    FOverlayRevision := FDataRevision;
    if (Cell.Y = 0) and (DataIndex >= 0) and (DataIndex < Columns.Count) then
    begin
      FHeaderKey := Columns[DataIndex].EffectiveLayoutKey;
      FHeaderDown := Point(X,Y); FPressedTitleColumn := Cell.X;
    end;
    if FOverlayMouse then MouseCapture := True;
    Redraw;
    Exit;
  end;
  if (Button = mbLeft) and (Cell.Y = 0) and not (ssDouble in Shift) and
    (RawToDataColumn(Cell.X) >= 0) and (RawToDataColumn(Cell.X) < GetColumns.Count) then
  begin
    FHeaderKey := GetColumns[RawToDataColumn(Cell.X)].EffectiveLayoutKey;
    FHeaderDown := Point(X, Y);
    FHeaderSizing := Sizing(NativeMouseX(X), Y);
    if not FHeaderSizing then FPressedTitleColumn := Cell.X;
  end;
  ViewportColumn := LeftCol;
  inherited MouseDown(Button, Shift, NativeMouseX(X), Y);
  if FRowSelectionEnabled and (Cell.Y >= FixedRows) and (LeftCol <> ViewportColumn) then
    LeftCol := ViewportColumn;
  FHeaderSizing := FHeaderSizing or (FGridState = gsColSizing);
  Redraw;
end;

procedure TDACDBGrid.MouseMove(Shift: TShiftState; X, Y: Integer);
var I: Integer;
begin
  if FResizeKey <> '' then
  begin
    for I := 0 to Columns.Count - 1 do
      if Columns[I].EffectiveLayoutKey = FResizeKey then
      begin
        Columns[I].Width := Max(Pixels(Columns[I].MinWidth),
          FResizeWidth + FResizeDirection * (X - FResizeX));
        Break;
      end;
    Exit;
  end;
  if not FActionMouse and not FOverlayMouse then
  begin
    // Native fixed-cell tracking invalidates on every move, even inside the
    // same header. Chrome tracking is owned here; retain native drag/resize.
    if FGridState <> gsNormal then inherited MouseMove(Shift, NativeMouseX(X), Y)
    else if Assigned(OnMouseMove) then OnMouseMove(Self, Shift, X, Y);
  end;
  if (FHeaderKey <> '') and ((Abs(X - FHeaderDown.X) > GetSystemMetrics(SM_CXDRAG)) or
    (Abs(Y - FHeaderDown.Y) > GetSystemMetrics(SM_CYDRAG))) then
  begin
    FHeaderDragged := True;
    FPressedTitleColumn := -1;
  end;
  UpdateHover(X, Y);
end;

procedure TDACDBGrid.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var Cell: TGridCoord; Column: TDACDBGridColumn; View: TDACDBGridActionView;
  Context: TDACDBGridActionContext; Execute: Boolean;
  I, Target, Source: Integer;
begin
  if FResizeKey <> '' then
  begin
    FResizeKey := ''; MouseCapture := False;
    FLayoutManager.ScheduleSave; Redraw; Exit;
  end;
  if FOverlayMouse then
  begin
    Cell := DisplayMouseCoord(X,Y);
    FOverlayMouse := False;
    FHeaderReleasing := True;
    try
      MouseCapture := False;
      if Button = mbLeft then
      begin
        if (FOverlayDown.Y = 0) and (Cell.Y = 0) and not FHeaderCancelled then
        begin
          Source := -1;
          for I := 0 to Columns.Count - 1 do
            if Columns[I].EffectiveLayoutKey = FHeaderKey then Source := I;
          Target := RawToDataColumn(Cell.X);
          if (Source >= 0) and (Target >= 0) and (Target < Columns.Count) then
            if FHeaderDragged then
            begin
              if Columns[Source].PinPosition = Columns[Target].PinPosition then
                ColumnMoved(DataToRawColumn(Source), DataToRawColumn(Target));
            end
            else if Source = Target then
            begin FAllowTitleClick := True; TitleClick(Columns[Source]); end;
        end;
        if (Cell.X = FOverlayDown.X) and (FOverlayRevision = FDataRevision) then
          if (Cell.X = 0) and (SelectionWidth > 0) then
          begin
            if (Cell.Y = 0) and FSelectionOptions.AllowSelectAll then ToggleSelectAll
            else if (Cell.Y = Row) and DataLink.Active then ToggleCurrentSelection;
          end
          else if (Cell.Y = Row) and (Cell.Y = FOverlayDown.Y) and DataLink.Active then
          begin
            I := RawToDataColumn(Cell.X);
            if (I >= 0) and (I < Columns.Count) then CellClick(Columns[I]);
          end;
      end;
    finally
      FHeaderReleasing := False; FAllowTitleClick := False;
      FHeaderKey := ''; FPressedTitleColumn := -1; FHeaderDragged := False;
    end;
    UpdateHover(X,Y); Redraw; Exit;
  end;
  if FActionMouse and (Button = mbLeft) then
  begin
    Execute := (FPressedActionId <> '') and (FPressedActionRevision = FDataRevision) and
      ActionHit(X, Y, Column, View, Context);
    if Execute then
      Execute := View.Enabled and (Context.ActionId = FPressedActionId) and
        (Context.ColumnKey = FPressedActionColumn) and
        (DisplayMouseCoord(X, Y).Y = FPressedActionRow) and (FPressedActionRow = Row);
    CancelActionInteraction;
    FActionMouse := False;
    UpdateHover(X, Y);
    Redraw;
    if Execute and Assigned(FOnActionExecute) then
      FOnActionExecute(Self, Column, Column.Actions[View.ActionIndex], Context);
    Exit;
  end;
  Cell := DisplayMouseCoord(X, Y);
  FAllowTitleClick := (Button = mbLeft) and (FHeaderKey <> '') and
    not FHeaderDragged and not FHeaderSizing and not FHeaderCancelled and (Cell.Y = 0) and
    (RawToDataColumn(Cell.X) >= 0) and (RawToDataColumn(Cell.X) < GetColumns.Count) and
    SameText(GetColumns[RawToDataColumn(Cell.X)].EffectiveLayoutKey, FHeaderKey);
  FHeaderReleasing := True;
  try
    if MouseCapture then MouseCapture := False;
    inherited MouseUp(Button, Shift, NativeMouseX(X), Y);
  finally
    FHeaderReleasing := False; FAllowTitleClick := False; FHeaderKey := '';
    FHeaderSizing := False; FHeaderDragged := False;
  end;
  if (Button = mbLeft) and FSelectionOptions.Enabled and (Cell.X = 0) and
    Enabled and not FLoading then
  begin
    if (Cell.Y = 0) and FSelectionOptions.AllowSelectAll then ToggleSelectAll
    else if Cell.Y >= FixedRows then ToggleCurrentSelection;
  end;
  FPressedTitleColumn := -1;
  UpdateHover(X, Y);
  Redraw;
end;

procedure TDACDBGrid.LayoutError(Sender: TObject; const AMessage: string);
begin
  if Assigned(FOnLayoutError) then
    FOnLayoutError(Self, AMessage);
end;

procedure TDACDBGrid.LayoutOptionsChanged(Sender: TObject);
begin
  FLayoutManager.DiscardPendingSave;
  UpdateLayoutIdentity;
  FLayoutManager.Reload;
end;

procedure TDACDBGrid.PaintNativeScrollBars;
var
  LDC: HDC;
  LTokens: TDACControlTokens;
begin
  if FNativeScrollPaintActive or not HandleAllocated or
    (csDestroying in ComponentState) or
    (DACNativeScrollBarHookAuthorityCount(Handle) <> 0) or
    DACScrollHighContrastEnabled then
    Exit;
  FNativeScrollPaintActive := True;
  try
    LDC := GetWindowDC(Handle);
    if LDC = 0 then
      Exit;
    try
      LTokens := TDACComponentStyle.ResolveForSurface(Self,
        FThemeMode).Tokens.Controls;
      PaintDACNativeScrollBarThemeProfile(Self, FThemeMode, LDC, True,
        svpMaxxRuralMD, LTokens.DataGridBackground);
    finally
      ReleaseDC(Handle, LDC);
    end;
  finally
    FNativeScrollPaintActive := False;
  end;
end;

procedure TDACDBGrid.QueueNativeScrollPaint;
begin
  if FNativeScrollPaintPending or not HandleAllocated or
    (csDestroying in ComponentState) or
    (DACNativeScrollBarHookAuthorityCount(Handle) <> 0) or
    DACScrollHighContrastEnabled then
    Exit;
  // DefWindowProc may finish a native hover transition after the current
  // non-client dispatch. Reassert the DAC surface once the queue is drained.
  if PostMessage(Handle, WM_DAC_DBGRID_PAINT_NATIVE_SCROLL, 0, 0) then
    FNativeScrollPaintPending := True;
end;

procedure TDACDBGrid.Loaded;
begin
  inherited;
  UpdateNativeOptions;
  ApplyDACNativeScrollBarTheme(Self, FThemeMode);
  UpdateLayoutIdentity;
  FLayoutManager.Load;
  RecalculateSelectionState;
end;

function TDACDBGrid.ActionRect(const AColumnIndex, AVisibleRowIndex,
  AActionIndex: Integer): TRect;
var Column: TDACDBGridColumn; Context: TDACDBGridActionContext;
  View: TDACDBGridActionView;
begin
  Result := TRect.Empty;
  if (AColumnIndex < 0) or (AColumnIndex >= GetColumns.Count) then Exit;
  for View in ActionCell(DataToRawColumn(AColumnIndex),
    FixedRows + AVisibleRowIndex, Column, Context) do
    if View.ActionIndex = AActionIndex then Exit(View.Bounds);
end;

procedure TDACDBGrid.LoadLayout;
begin
  ClearHover;
  CancelActionInteraction(True);
  UpdateLayoutIdentity;
  FLayoutManager.Reload;
  Redraw;
end;

procedure TDACDBGrid.Paint;
var
  LBounds: TRectF;
  LHasRows: Boolean;
  LParentSurface: TAlphaColor;
  LRadius: Single;
  LTokens: TDACControlTokens;
begin
  if FPainting or (Width <= 0) or (Height <= 0) then Exit;
  FPainting := True;
  try
    FSurfaceBuffer.EnsureSize(Width, Height);
    FTextItems.Clear;
    FTextClips.Clear;
    LTokens := TDACComponentStyle.ResolveForSurface(Self,
      FThemeMode).Tokens.Controls;
    LBounds := TRectF.Create(0, 0, Width, Height);
    LRadius := Pixels(Round(LTokens.DataGridRadius));
    LParentSurface := TDACComponentColors.ResolveParentSurface(Self);
    FFramePainter.DrawBackground(FSurfaceBuffer.Surface.Canvas, LBounds,
      EffectiveHeaderHeight, LRadius, LTokens, LParentSurface);
    DrawHeaders;
    LHasRows := DataLink.Active and (DataLink.DataSet <> nil) and
      (DataLink.RecordCount > 0);
    if FLoading or not LHasRows then
      FFramePainter.DrawState(FSurfaceBuffer.Surface.Canvas, TRectF.Create(ScrollableRect),
        EffectiveHeaderHeight, FLoading, FEmptyText, LTokens, FTextItems)
    else
      DrawDataRows;
    while FTextClips.Count < FTextItems.Count do FTextClips.Add(ScrollableRect);
    FFramePainter.DrawBorder(FSurfaceBuffer.Surface.Canvas, LBounds, LRadius,
      LTokens);
    DACDrawDBGridTextItems(FSurfaceBuffer.BeginNativeText,
      TDACComponentStyle.FontFamily, EffectivePPI, FTextItems, FTextClips);
    FSurfaceBuffer.Present(Canvas.Handle);
  finally
    FPainting := False;
  end;
end;

function TDACDBGrid.Pixels(const AValue: Integer): Integer;
begin
  Result := MulDiv(AValue, Max(96, EffectivePPI), 96);
end;

procedure TDACDBGrid.RecalculateSelectionState;
var Viewport: Integer;
begin
  if FRecalculatingSelection then
    Exit;
  FRecalculatingSelection := True;
  Viewport := LeftCol;
  try
  FSelectionState := dgssUnchecked;
  if not FSelectionOptions.Enabled or (DataLink.DataSet = nil) or
    not DataLink.Active then
    Exit;
  try
    FSelectionState := FSelectionController.CalculateState(DataLink.DataSet,
      FSelectionOptions);
  except
    on E: Exception do
      if Assigned(FOnSelectionError) then
        FOnSelectionError(Self, E.Message);
  end;
  finally
    FRecalculatingSelection := False;
    if (Viewport >= FixedCols) and (Viewport < ColCount) and (LeftCol <> Viewport) then LeftCol := Viewport;
    SyncWideScroll;
  end;
end;

procedure TDACDBGrid.Redraw;
begin
  if HandleAllocated then
    Invalidate;
end;

procedure TDACDBGrid.ResetLayout;
begin
  FLayoutManager.Reset;
  Redraw;
end;

procedure TDACDBGrid.Resize;
begin
  inherited;
  SyncWideScroll;
  ApplyDACNativeScrollBarTheme(Self, FThemeMode);
  Redraw;
end;

function TDACDBGrid.RowHeightForDensity: Integer;
var
  LTokens: TDACControlTokens;
begin
  LTokens := TDACComponentStyle.ResolveForSurface(Self,
    FThemeMode).Tokens.Controls;
  case FDensity of
    dgdCompact: Result := Pixels(Round(LTokens.DataGridSmallRowHeight));
    dgdComfortable: Result := Pixels(Round(LTokens.DataGridLargeRowHeight));
  else
    Result := Pixels(Round(LTokens.DataGridMediumRowHeight));
  end;
end;

procedure TDACDBGrid.SaveLayout;
begin
  FLayoutManager.Save;
end;

procedure TDACDBGrid.SelectionOptionsChanged(Sender: TObject);
begin
  UpdateNativeOptions;
  RecalculateSelectionState;
  Redraw;
end;

procedure TDACDBGrid.SetColumnAttributes;
var I: Integer;
begin
  if FApplyingPinnedLayout or ([csLoading, csDestroying] * ComponentState <> []) then Exit;
  CancelActionInteraction;
  ClearHover;
  FApplyingPinnedLayout := True;
  try
    inherited;
    ClampColumnWidths;
    for I := 0 to Columns.Count - 1 do
      if Columns[I].PinPosition <> dgpNone then ColWidths[DataToRawColumn(I)] := 0;
    if (SelectionWidth > 0) and (ColCount > 0) then ColWidths[0] := SelectionWidth;
    // VCL buffers use the reduced logical viewport and would clip fixed bands.
    // FSurfaceBuffer composes chrome AND native text for the physical client.
    if PinnedWidth(dgpLeft) + PinnedWidth(dgpRight) > 0 then DoubleBuffered := False;
  finally FApplyingPinnedLayout := False; end;
  // The base row-metrics hook refreshes native ranges/editor bounds without
  // copying the zero scroll extents back into persistent column Width values.
  inherited RowHeightsChanged;
  ApplyDensityMetrics;
  SyncWideScroll;
end;

procedure TDACDBGrid.SetColumns(const AValue: TDACDBGridColumns);
begin
  FLayoutManager.DiscardPendingSave;
  GetColumns.Assign(AValue);
  UpdateNativeOptions;
  FLayoutManager.SetIdentity('');
  UpdateLayoutIdentity;
  FLayoutManager.Load;
end;

procedure TDACDBGrid.SetColumnVisible(const ALayoutKey: string;
  const AVisible: Boolean);
var
  I: Integer;
  J: Integer;
  LTargetIndex: Integer;
  LVisibleCount: Integer;
begin
  LTargetIndex := -1;
  for I := 0 to GetColumns.Count - 1 do
    if SameText(GetColumns[I].EffectiveLayoutKey, ALayoutKey) then
    begin
      LTargetIndex := I;
      Break;
    end;
  if LTargetIndex < 0 then
    Exit;
  if not AVisible and not GetColumns[LTargetIndex].UserHideable then
    Exit;
  if not AVisible then
  begin
    LVisibleCount := 0;
    for J := 0 to GetColumns.Count - 1 do
      if GetColumns[J].Visible then
        Inc(LVisibleCount);
    if LVisibleCount <= 1 then
      Exit;
  end;
  GetColumns[LTargetIndex].Visible := AVisible;
  FLayoutManager.ScheduleSave;
  Redraw;
end;

procedure TDACDBGrid.SetDensity(const AValue: TDACDBGridDensity);
begin
  if FDensity = AValue then Exit;
  FDensity := AValue;
  ThemeChanged(Self);
end;

procedure TDACDBGrid.SetEmptyText(const AValue: string);
begin
  if FEmptyText = AValue then Exit;
  FEmptyText := AValue;
  Redraw;
end;

procedure TDACDBGrid.SetHoverEnabled(const AValue: Boolean);
begin
  if FHoverEnabled = AValue then Exit;
  FHoverEnabled := AValue;
  ClearHover;
  Redraw;
end;

procedure TDACDBGrid.SetLayoutOptions(
  const AValue: TDACDBGridLayoutOptions);
begin
  FLayoutOptions.Assign(AValue);
end;

procedure TDACDBGrid.SetLoading(const AValue: Boolean);
begin
  if FLoading = AValue then Exit;
  FLoading := AValue;
  CancelActionInteraction(True);
  ClearHover;
  FHeaderCancelled := True;
  FPressedTitleColumn := -1;
  Redraw;
end;

procedure TDACDBGrid.SetRowSelectionEnabled(const AValue: Boolean);
begin
  if FRowSelectionEnabled = AValue then Exit;
  FRowSelectionEnabled := AValue;
  UpdateNativeOptions;
  Redraw;
end;

procedure TDACDBGrid.SetSelectionOptions(
  const AValue: TDACDBGridSelectionOptions);
begin
  FSelectionOptions.Assign(AValue);
end;

procedure TDACDBGrid.SetThemeMode(const AValue: TDACThemeMode);
begin
  FThemeMode := AValue;
  ThemeChanged(Self);
end;

procedure TDACDBGrid.SetZebraEnabled(const AValue: Boolean);
begin
  if FZebraEnabled = AValue then Exit;
  FZebraEnabled := AValue;
  Redraw;
end;

procedure TDACDBGrid.ThemeChanged(Sender: TObject);
var
  LTokens: TDACControlTokens;
begin
  LTokens := TDACComponentStyle.ResolveForSurface(Self,
    FThemeMode).Tokens.Controls;
  Font.Name := TDACComponentStyle.FontFamily;
  Font.Size := DACDBGridDefaultFontSize;
  Font.Color := TDACComponentColors.ToVclColor(LTokens.DataGridText);
  TitleFont.Assign(Font);
  TitleFont.Style := [fsBold];
  TitleFont.Color := TDACComponentColors.ToVclColor(LTokens.DataGridHeaderText);
  Color := TDACComponentColors.ToVclColor(LTokens.DataGridBackground);
  FixedColor := TDACComponentColors.ToVclColor(LTokens.DataGridHeader);
  UpdateNativeOptions;
  ApplyDensityMetrics;
  ApplyDACNativeScrollBarTheme(Self, FThemeMode);
  Redraw;
end;

procedure TDACDBGrid.TrackNativeScrollMouseLeave;
var
  LTrack: TTrackMouseEvent;
begin
  if FNativeScrollMouseTracking or not HandleAllocated or
    (csDestroying in ComponentState) or
    (DACNativeScrollBarHookAuthorityCount(Handle) <> 0) or
    DACScrollHighContrastEnabled then
    Exit;
  FillChar(LTrack, SizeOf(LTrack), 0);
  LTrack.cbSize := SizeOf(LTrack);
  LTrack.dwFlags := TME_LEAVE or TME_NONCLIENT;
  LTrack.hwndTrack := Handle;
  LTrack.dwHoverTime := HOVER_DEFAULT;
  if TrackMouseEvent(LTrack) then
    FNativeScrollMouseTracking := True
  else
    FNativeScrollMouseTracking := False;
end;

procedure TDACDBGrid.TitleClick(Column: TColumn);
begin
  if not FAllowTitleClick then Exit;
  FAllowTitleClick := False;
  inherited;
  if not (Column is TDACDBGridColumn) then Exit;
  RequestSort(Column.Index, FSortController.NextDirection(TDACDBGridColumn(Column).EffectiveLayoutKey));
end;

procedure TDACDBGrid.ToggleCurrentSelection;
var
  Viewport: Integer;
  LChecked: Boolean;
  LField: TField;
begin
  if not FSelectionOptions.Enabled or not Enabled or FLoading or
    not DataLink.Active or (DataLink.DataSet = nil) then
    Exit;
  Viewport := LeftCol;
  try
    if FSelectionController.ToggleCurrent(DataLink.DataSet,
      FSelectionOptions, LField, LChecked) then
    begin
      RecalculateSelectionState;
      if Assigned(FOnSelectionChanged) then
        FOnSelectionChanged(Self, LField, LChecked);
      Redraw;
    end;
  except
    on E: Exception do
      if Assigned(FOnSelectionError) then
        FOnSelectionError(Self, E.Message);
  end;
  if (Viewport >= FixedCols) and (Viewport < ColCount) and (LeftCol <> Viewport) then LeftCol := Viewport;
  SyncWideScroll;
end;

procedure TDACDBGrid.ToggleSelectAll;
var
  Viewport: Integer;
  LChecked: Boolean;
  LField: TField;
begin
  if not FSelectionOptions.Enabled or not FSelectionOptions.AllowSelectAll or
    not Enabled or FLoading or not DataLink.Active or
    (DataLink.DataSet = nil) then
    Exit;
  LChecked := FSelectionState <> dgssChecked;
  Viewport := LeftCol;
  try
    FSelectionController.SetAll(DataLink.DataSet, FSelectionOptions, LChecked);
    RecalculateSelectionState;
    LField := DataLink.DataSet.FindField(FSelectionOptions.FieldName);
    if Assigned(FOnSelectionChanged) then
      FOnSelectionChanged(Self, LField, LChecked);
    Redraw;
  except
    on E: Exception do
      if Assigned(FOnSelectionError) then
        FOnSelectionError(Self, E.Message);
  end;
  if (Viewport >= FixedCols) and (Viewport < ColCount) and (LeftCol <> Viewport) then LeftCol := Viewport;
  SyncWideScroll;
end;

procedure TDACDBGrid.UpdateLayoutIdentity;
begin
  if FLayoutManager <> nil then
    FLayoutManager.SetIdentity(BuildLayoutIdentity);
end;

procedure TDACDBGrid.UpdateNativeOptions;
var
  LOptions: TDBGridOptions;
begin
  LOptions := [dgTitles, dgColumnResize, dgRowSelect, dgAlwaysShowSelection,
    dgTitleClick, dgTitleHotTrack];
  if not FRowSelectionEnabled then
    Exclude(LOptions, dgRowSelect);
  if FSelectionOptions.Enabled then
    Include(LOptions, dgIndicator);
  Options := LOptions;
  ReadOnly := True;
  DefaultDrawing := False;
  SetColumnAttributes;
  ApplyDensityMetrics;
end;

procedure TDACDBGrid.WMEraseBkgnd(var AMessage: TWMEraseBkgnd);
begin
  AMessage.Result := 1;
end;

procedure TDACDBGrid.WMNCPaint(var AMessage: TWMNCPaint);
begin
  inherited;
  PaintNativeScrollBars;
end;

procedure TDACDBGrid.WndProc(var Message: TMessage);
var
  Column: TDACDBGridColumn;
  View: TDACDBGridActionView;
  Context: TDACDBGridActionContext;
  P: TPoint;
begin
  if Message.Msg = WM_DAC_LOAD_UIA_PAGE then
  begin
    LoadAccessiblePage;
    Message.Result := 0;
    Exit;
  end;
  // TControl releases mouse capture before MouseUp. Route action releases first,
  // so an ordinary release is not mistaken for a lost-capture cancellation.
  if (Message.Msg = WM_LBUTTONUP) and (FActionMouse or FOverlayMouse or (FResizeKey <> '') or (FHeaderKey <> '')) then
  begin
    ControlState := ControlState - [csClicked];
    P := SmallPointToPoint(TSmallPoint(Message.LParam));
    Message.Result := 0;
    MouseUp(mbLeft, KeysToShiftState(Message.WParam), P.X, P.Y);
    Exit;
  end;
  if Message.Msg = WM_LBUTTONDBLCLK then
  begin
    P := SmallPointToPoint(TSmallPoint(Message.LParam));
    if ActionHit(P.X, P.Y, Column, View, Context) then
    begin
      CancelActionInteraction;
      FActionMouse := True;
      Message.Result := 0;
      Exit;
    end;
  end;
  case Message.Msg of
    WM_HSCROLL, WM_VSCROLL, WM_MOUSEWHEEL, WM_MOUSEHWHEEL,
    WM_CANCELMODE, CM_CANCELMODE, WM_CAPTURECHANGED, WM_SIZE,
    WM_KILLFOCUS, CM_DEACTIVATE:
      begin
        CancelActionInteraction((Message.Msg = WM_KILLFOCUS) or (Message.Msg = CM_DEACTIVATE));
        ClearHover;
        if not FHeaderReleasing then
        CancelPinnedInteraction;
        if not FHeaderReleasing then
        begin
          if FPressedTitleColumn >= 0 then InvalidateHoverCell(MakeGridCoord(FPressedTitleColumn, 0));
          FHeaderCancelled := True;
          FPressedTitleColumn := -1;
        end;
      end;
  end;
  if (Message.Msg = WM_HSCROLL) and HandleWideScroll(Message) then Exit;
  if Message.Msg = WM_DAC_DBGRID_PAINT_NATIVE_SCROLL then
  begin
    FNativeScrollPaintPending := False;
    PaintNativeScrollBars;
    Message.Result := 0;
    Exit;
  end;

  if Message.Msg = WM_NCMOUSEMOVE then
    TrackNativeScrollMouseLeave
  else if Message.Msg = WM_NCMOUSELEAVE then
    FNativeScrollMouseTracking := False;

  // The Skia surface and native text form one complete frame. ScrollWindowEx
  // can leave copied pixels outside its exposed strip (also with FColOffset).
  // Expand the update region before BeginPaint, without erasing the background.
  if (Message.Msg = WM_PAINT) and (Message.WParam = 0) and HandleAllocated then
    Winapi.Windows.InvalidateRect(Handle, nil, False);
  inherited;

  if (Message.Msg = WM_GETDLGCODE) and (FActionMode or
    ((Message.WParam = VK_RETURN) and (GetKeyState(VK_CONTROL) < 0))) then
    Message.Result := Message.Result or DLGC_WANTALLKEYS or DLGC_WANTTAB or DLGC_WANTARROWS;

  case Message.Msg of
    WM_NCMOUSEMOVE,
    WM_NCMOUSELEAVE,
    WM_NCLBUTTONDOWN,
    WM_NCLBUTTONUP,
    WM_CAPTURECHANGED,
    WM_HSCROLL,
    WM_VSCROLL,
    WM_MOUSEWHEEL:
      begin
        PaintNativeScrollBars;
        QueueNativeScrollPaint;
      end;
    WM_MOUSEMOVE:
      if HandleAllocated and (GetCapture = Handle) then
      begin
        PaintNativeScrollBars;
        QueueNativeScrollPaint;
      end;
  end;
end;

end.
