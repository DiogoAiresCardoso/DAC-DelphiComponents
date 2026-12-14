unit Demo.ValidacaoUIA.Cliente;

interface

uses
  Winapi.Windows, Winapi.ActiveX, System.Types;

const
  CUIAutomation8: TGUID = '{E22AD333-B25F-460C-83D0-0581107395C9}';
  CUIAutomation: TGUID = '{FF48DBA4-60EF-4201-AA87-54103EEF594E}';

type
  { Win32 SDK UIAutomationClient.h. Reserved slots preserve the COM vtable.
    Only the methods used inside the official gallery are declared. }
  IUIAutomationElement = interface(IUnknown)
    ['{D22108AA-8AC5-49A5-837B-37BBB3D7591E}']
    procedure SetFocus; safecall;
    procedure Reserved1; safecall;
    procedure Reserved2; safecall;
    procedure Reserved3; safecall;
    procedure Reserved4; safecall;
    procedure Reserved5; safecall;
    procedure Reserved6; safecall;
    function Prop(Id: Integer): OleVariant; safecall;
    procedure Reserved8; safecall;
    procedure Reserved9; safecall;
    procedure Reserved10; safecall;
    procedure Reserved11; safecall;
    procedure Reserved12; safecall;
    function Pattern(Id: Integer): IUnknown; safecall;
    procedure Reserved14; safecall;
    procedure Reserved15; safecall;
    procedure Reserved16; safecall;
    procedure Reserved17; safecall;
    function Kind: Integer; safecall;
    procedure Reserved19; safecall;
    function Name: WideString; safecall;
    procedure Reserved21; safecall;
    procedure Reserved22; safecall;
    procedure Reserved23; safecall;
    procedure Reserved24; safecall;
    function Enabled: LongBool; safecall;
    function Id: WideString; safecall;
  end;

  IUIAutomationTreeWalker = interface(IUnknown)
    ['{4042C624-389C-4AFC-A630-9DF854A541FC}']
    function Parent(const E: IUIAutomationElement): IUIAutomationElement; safecall;
    function First(const E: IUIAutomationElement): IUIAutomationElement; safecall;
    procedure Reserved2; safecall;
    function Next(const E: IUIAutomationElement): IUIAutomationElement; safecall;
  end;

  IUIAutomationPropertyChangedEventHandler = interface(IUnknown)
    ['{40cd37d4-c756-4b0c-8c6f-bddfeeb13b50}']
    function Changed(const Sender: IUIAutomationElement; Id: Integer;
      NewValue: TVariantArg): HResult; stdcall;
  end;
  IUIAutomationEventHandler = interface(IUnknown)
    ['{146c3c17-f12e-4e22-8c27-f894b9b79c69}']
    function Raised(const Sender: IUIAutomationElement; Id: Integer): HResult; stdcall;
  end;
  IUIAutomation = interface(IUnknown)
    ['{30CBE57D-D9D0-452A-AB13-7AC5AC4825EE}']
    procedure Reserved0; safecall;
    procedure Reserved1; safecall;
    procedure Reserved2; safecall;
    function FromHandle(W: HWND): IUIAutomationElement; safecall;
    function FromPoint(P: TPoint): IUIAutomationElement; safecall;
    function Focused: IUIAutomationElement; safecall;
    procedure Reserved6; safecall;
    procedure Reserved7; safecall;
    procedure Reserved8; safecall;
    procedure Reserved9; safecall;
    procedure Reserved10; safecall;
    function Controls: IUIAutomationTreeWalker; safecall;
    function Content: IUIAutomationTreeWalker; safecall;
    function Raw: IUIAutomationTreeWalker; safecall;
    procedure Reserved14; safecall;
    procedure Reserved15; safecall;
    procedure Reserved16; safecall;
    procedure Reserved17; safecall;
    procedure Reserved18; safecall;
    procedure Reserved19; safecall;
    procedure Reserved20; safecall;
    procedure Reserved21; safecall;
    procedure Reserved22; safecall;
    procedure Reserved23; safecall;
    procedure Reserved24; safecall;
    procedure Reserved25; safecall;
    procedure Reserved26; safecall;
    procedure Reserved27; safecall;
    procedure Reserved28; safecall;
    procedure Listen(Id: Integer; const E: IUIAutomationElement;
      Scope: Integer; const Cache: IUnknown; const Handler: IUIAutomationEventHandler); safecall;
    procedure Unlisten(Id: Integer; const E: IUIAutomationElement; const Handler: IUIAutomationEventHandler); safecall;
    procedure ListenProperties(const E: IUIAutomationElement; Scope: Integer;
      const Cache: IUnknown; const Handler: IUIAutomationPropertyChangedEventHandler;
      Properties: PInteger; Count: Integer); safecall;
    procedure Reserved32; safecall;
    procedure UnlistenProperties(const E: IUIAutomationElement; const Handler: IUIAutomationPropertyChangedEventHandler); safecall;
  end;

  IUIAutomationInvokePattern = interface(IUnknown)
    ['{FB377FBE-8EA6-46D5-9C73-6499642D3059}']
    procedure Invoke; safecall;
  end;

  IUIAutomationTogglePattern = interface(IUnknown)
    ['{94CF8058-9B8D-4AB9-8BFD-4CD0A33C8C70}']
    procedure Toggle; safecall;
    function State: Integer; safecall;
  end;

  IUIAutomationSelectionItemPattern = interface(IUnknown)
    ['{A8EFA66A-0FDA-421A-9194-38021F3578EA}']
    procedure Select; safecall;
    procedure Reserved1; safecall;
    procedure Reserved2; safecall;
    function Selected: LongBool; safecall;
  end;

  IUIAutomationRangeValuePattern = interface(IUnknown)
    ['{59213F4F-7346-49E5-B120-80555987A148}']
    procedure SetValue(V: Double); safecall;
    function Value: Double; safecall;
    function ReadOnly: LongBool; safecall;
  end;

  IUIAutomationExpandCollapsePattern = interface(IUnknown)
    ['{619BE086-1F4E-4EE4-BAFA-210128738730}']
    procedure Expand; safecall;
    procedure Collapse; safecall;
    function State: Integer; safecall;
  end;

  IUIAutomationElementArray = interface(IUnknown)
    ['{14314595-B4BC-4055-95F2-58F2E42C9855}']
    function Count: Integer; safecall;
    function Element(Index: Integer): IUIAutomationElement; safecall;
  end;

  IUIAutomationSelectionPattern = interface(IUnknown)
    ['{5ED5202E-B2AC-47A6-B638-4B0BF140D78E}']
    function Selection: IUIAutomationElementArray; safecall;
  end;

  IUIAutomationTablePattern = interface(IUnknown)
    ['{620E691C-EA96-4710-A850-754B24CE2417}']
    function RowHeaders: IUIAutomationElementArray; safecall;
    function ColHeaders: IUIAutomationElementArray; safecall;
  end;

  IUIAutomationValuePattern = interface(IUnknown)
    ['{A94CD8B1-0844-4CD6-9D2D-640537AB39E9}']
    procedure SetValue(Value: PWideChar); safecall;
    function Value: WideString; safecall;
    function ReadOnly: LongBool; safecall;
  end;

  IUIAutomationScrollItemPattern = interface(IUnknown)
    ['{B488300F-D015-4F19-9C29-BB595E3645EF}']
    procedure ScrollIntoView; safecall;
  end;

  IUIAutomationGridPattern = interface(IUnknown)
    ['{414C3CDC-856B-4F5B-8538-3131C6302550}']
    function Cell(Row, Col: Integer): IUIAutomationElement; safecall;
    function Rows: Integer; safecall;
    function Cols: Integer; safecall;
  end;

implementation

end.
