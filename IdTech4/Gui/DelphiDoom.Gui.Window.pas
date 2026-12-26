{******************************************************************************}
{                                                                              }
{  DelphiDoom: gui library - TGuiWindow, a window of a .gui of Doom 3          }
{                                                                              }
{  Port of the GUI of Doom 3 (id Software, GPL v3): ui\Window.h, Window.cpp    }
{  (idWindow) and the data of ui\SimpleWindow.h (a window without scripts,     }
{  children or operations is "simple": see IsSimple). Copyright (C)            }
{  1999-2011 id Software LLC, a ZeniMax Media company.                         }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Gui.Window;

{$I DelphiDoom.Gui.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.IdLib.Math.Vec2, DelphiDoom.IdLib.Math.Vec4, DelphiDoom.Scanner.IdParser,
  DelphiDoom.Gui.UncountedObject, DelphiDoom.Gui.Rectangle, DelphiDoom.Gui.Context, DelphiDoom.Gui.Window.Types,
  DelphiDoom.Gui.Window.Intf, DelphiDoom.Gui.WinVar.Base, DelphiDoom.Gui.WinVar.Bool, DelphiDoom.Gui.WinVar.Float,
  DelphiDoom.Gui.WinVar.Str, DelphiDoom.Gui.WinVar.Background, DelphiDoom.Gui.WinVar.Vec4,
  DelphiDoom.Gui.WinVar.Rectangle, DelphiDoom.Gui.Regs.Types, DelphiDoom.Gui.Regs.Intf,
  DelphiDoom.Gui.Regs.Store, DelphiDoom.Gui.Regs.RegisterList, DelphiDoom.Gui.Regs.Evaluator,
  DelphiDoom.Gui.Regs.Parser, DelphiDoom.Gui.Script, DelphiDoom.Gui.Script.Parser,
  DelphiDoom.Gui.Window.TimeLineEvent, DelphiDoom.Gui.Window.NamedEvent, DelphiDoom.Gui.Window.Transition,
  DelphiDoom.Gui.Material.Intf, DelphiDoom.Gui.Window.Keys, DelphiDoom.Gui.SaveStream, DelphiDoom.Gui.Interpolator;

type
  TGuiWindow = class;

  /// <summary>
  ///   Makes the window of a keyword (<c>editDef</c>, <c>choiceDef</c>...) or nil if there is none. The
  ///   <c>windowDef</c> is always a <c>TGuiWindow</c>; the composition root gives the creator that knows the rest.
  /// </summary>
  TGuiWindowCreator = reference to function(const AKeyword: AnsiString): TGuiWindow;

  /// <summary>A transition read from a save game: the variable (kind and window name) is found by FixupTransitions</summary>
  TGuiPendingTransition = record
    Kind: Integer;
    WindowName: AnsiString;
    Interpolator: TGuiInterpolator;
  end;

  /// <summary>drawWin_t: a window that is drawn, and whether it is a "simple" one (not a child that gets events)</summary>
  // stile-ok: S05 i due record sono i dati di idWindow (drawWin_t punta alla finestra: non puo' stare in un'altra unit)
  TGuiDrawWindow = record
    Window: TGuiWindow;
    IsSimple: Boolean;
  end;

  /// <summary>
  ///   idWindow: the state of a window (rectangle, colors, text, flags), its variables and registers, its
  ///   scripts, time line and transitions, and its child windows. It reads the window from the text of a
  ///   .gui (<c>Parse</c>), resolves the names after the parse (<c>FixupParms</c>) and runs the time of the
  ///   window (<c>RunTimeEvents</c>) without drawing. Not ported: drawing, mouse and keyboard
  ///   (<c>HandleEvent</c>, <c>Redraw</c>, focus and capture routing), the save game and demo files,
  ///   the gui editor, materials and cinematics (the background is its name), cvars.
  ///   A window that is "simple" in the original (a copy kept as <c>idSimpleWindow</c>) is kept as a window
  ///   in <c>DrawWindows</c> with <c>IsSimple</c> set; it is not a child. The window owns its children.
  /// </summary>
  TGuiWindow = class(TGuiUncountedObject, IGuiWindowNode, IGuiRegisterOwner, IGuiExpressionHost)
  strict private
    FContext: TGuiContext;
    FCreator: TGuiWindowCreator;
    FParent: TGuiWindow;
    FChildren: TList<TGuiWindow>;
    FOwned: TObjectList<TGuiWindow>;
    FDrawWindows: TList<TGuiDrawWindow>;
    FFocusedChild: TGuiWindow;
    FCaptureChild: TGuiWindow;
    FFlags: Cardinal;
    FChildId: Integer;
    FLastTimeRun: Integer;
    FTimeLine: Integer;
    FName: AnsiString;
    FComment: AnsiString;
    FCommand: AnsiString;
    FDrawRect: TGuiRectangle;
    FClientRect: TGuiRectangle;
    FTextRect: TGuiRectangle;
    FOrigin: TIdVec2;
    FShear: TIdVec2;
    FXOffset: Single;
    FYOffset: Single;
    FActualX: Single;
    FActualY: Single;
    FOverChild: TGuiWindow;
    FHover: Boolean;
    FBackground: IGuiMaterial;
    FBackgroundFor: AnsiString;
    FDirectBackground: IGuiMaterial;
    FPendingTransitions: TList<TGuiPendingTransition>;
    FForceAspectWidth: Single;
    FForceAspectHeight: Single;
    FMatScaleX: Single;
    FMatScaleY: Single;
    FBorderSize: Single;
    FTextAlignX: Single;
    FTextAlignY: Single;
    FTextShadow: Integer;
    FFontNum: Integer;
    FCursor: Integer;
    FTextAlign: Integer;
    FNoTime: TGuiWinBool;
    FVisible: TGuiWinBool;
    FNoEvents: TGuiWinBool;
    FHideCursor: TGuiWinBool;
    FRect: TGuiWinRectangle;
    FBackColor: TGuiWinVec4;
    FMatColor: TGuiWinVec4;
    FForeColor: TGuiWinVec4;
    FHoverColor: TGuiWinVec4;
    FBorderColor: TGuiWinVec4;
    FTextScale: TGuiWinFloat;
    FRotate: TGuiWinFloat;
    FText: TGuiWinStr;
    FBackgroundName: TGuiWinBackground;
    FDefinedVars: TObjectList<TGuiWinVar>;
    FUpdateVars: TList<TGuiWinVar>;
    FScripts: array[TGuiScriptEvent] of TGuiScriptList;
    FTimeLineEvents: TObjectList<TGuiTimeLineEvent>;
    FNamedEvents: TObjectList<TGuiNamedEvent>;
    FTransitions: TObjectList<TGuiTransition>;
    FStore: TGuiExpressionStore;
    FRegList: TGuiRegisterList;
    FEvaluator: TGuiExpressionEvaluator;
    FExpressionParser: TGuiExpressionParser;
    FScriptParser: TGuiScriptParser;
    procedure CommonInit;
    procedure ParseWindowDef(const ASource: TIdParser; const ARebuild: Boolean; const AIsAnimation: Boolean);
    procedure AdoptSimple(const AWindow: TGuiWindow);
    procedure ParseKeywordWindow(const ASource: TIdParser; const ARebuild: Boolean; const AWindow: TGuiWindow);
    function ParseScriptEntry(const AName: AnsiString; const ASource: TIdParser): Boolean;
    function ParseRegEntry(const AName: AnsiString; const ASource: TIdParser): Boolean;
    procedure ParseDefineFloat(const ASource: TIdParser);
    procedure ParseDefineVec4(const ASource: TIdParser);
    procedure ParseOnTime(const ASource: TIdParser; var AOk: Boolean);
    procedure ParseOnNamedEvent(const ASource: TIdParser; var AOk: Boolean);
    procedure DisableRegister(const AName: AnsiString);
    procedure UpdateWinVars;
    procedure Transition;
    procedure Time;
    function GetSimpleWinVarByName(const AName: AnsiString): TGuiWinVar;
    function HostGetWinVarByName(const AName: AnsiString; const AFixup: Boolean): TGuiWinVar;
    function NodeFindChildByName(const AName: AnsiString; out AIsSimple: Boolean): IGuiWindowNode;
    procedure NodeSetFocus(const AWindow: IGuiWindowNode);
    function GetChildCount: Integer;
    function GetChildren(const AIndex: Integer): TGuiWindow;
    function GetDrawWindowCount: Integer;
    function GetDrawWindows(const AIndex: Integer): TGuiDrawWindow;
    function GetScripts(const AEvent: TGuiScriptEvent): TGuiScriptList;
    function GetTimeLineEventCount: Integer;
    function GetTimeLineEvents(const AIndex: Integer): TGuiTimeLineEvent;
    function GetNamedEventCount: Integer;
    function GetTransitionCount: Integer;
    function GetUpdateVarCount: Integer;
    function GetDefinedVarCount: Integer;
    function GetDefinedVars(const AIndex: Integer): TGuiWinVar;
    function GetDesktopWindow: TGuiWindow;
    function GetSourceFile: AnsiString;
    function GetGameHost: IGuiGameHost;
    function GetParentNode: IGuiWindowNode;
    function GetName: AnsiString;
    function GetCommand: AnsiString;
    procedure SetCommand(const AValue: AnsiString);
    function GetRectVar: TGuiWinVar;
    function GetDesktop: IGuiWindowNode;
    function GetStore: TGuiExpressionStore;
    procedure WriteTransition(const AWriter: TGuiSaveWriter; const ATransition: TGuiTransition);
    function FindVariableOwner(const AVariable: TGuiWinVar; out AKind: Integer): TGuiWindow;
    function VariableOfKind(const AKind: Integer): TGuiWinVar;
    function ChildIdOf(const AWindow: TGuiWindow): Integer;
    function ChildById(const AId: Integer): TGuiWindow;
    class procedure WriteVar(const AWriter: TGuiSaveWriter; const AVariable: TGuiWinVar); static;
    class procedure ReadVar(const AReader: TGuiSaveReader; const AVariable: TGuiWinVar); static;
    class procedure ReadVarData(const AReader: TGuiSaveReader; const AVariable: TGuiWinVar); static;
    class procedure WriteRect(const AWriter: TGuiSaveWriter; const ARect: TGuiRectangle); static;
    class function ReadRect(const AReader: TGuiSaveReader): TGuiRectangle; static;
  protected
    /// <summary>idWindow::ParseInternalVar: the keys that are not registers; the subclasses add their own</summary>
    function ParseInternalVar(const AName: AnsiString; const ASource: TIdParser): Boolean; virtual;
    /// <summary>idWindow::PostParse: the subclasses finish their state here</summary>
    procedure PostParse; virtual;
    procedure ParseString(const ASource: TIdParser; var AOutput: AnsiString);
    procedure ParseVec4(const ASource: TIdParser; var AOutput: TIdVec4);
    procedure AddDefinedVarOwned(const AVariable: TGuiWinVar);
  public
    /// <summary>
    ///   Makes an empty window: the built-in variables (<c>notime</c>, <c>visible</c>, <c>rect</c>, the colors,
    ///   <c>text</c>...), the register store, the expression and script parsers and the lists of children, events
    ///   and transitions
    /// </summary>
    /// <param name="AContext">The state shared by every window of the gui (time, log, tables, draw context)</param>
    /// <param name="ACreator">Makes the window of a keyword found while parsing (<c>editDef</c>, <c>listDef</c>...)</param>
    constructor Create(const AContext: TGuiContext; const ACreator: TGuiWindowCreator); virtual;
    destructor Destroy; override;
    /// <summary>
    ///   idWindow::Parse: the window from the name after the keyword to the closing brace. False if the
    ///   text is wrong (the parser has reported it). <c>ARebuild</c> clears the window first.
    /// </summary>
    function Parse(const ASource: TIdParser; const ARebuild: Boolean = True): Boolean;
    /// <summary>CleanUp: frees what the parse made and starts again</summary>
    procedure CleanUp;
    /// <summary>
    ///   FixupParms: resolves the names the parse could not (scripts, operations), children first; the
    ///   desktop then calculates the rectangles
    /// </summary>
    procedure FixupParms;
    /// <summary>
    ///   Names the window and gives the defaults of idWindow::SetInitialState: visible, time running, a 640x480
    ///   virtual screen and no flags
    /// </summary>
    procedure SetInitialState(const AName: AnsiString);
    /// <summary>
    ///   After the parse: a border size turns on WIN_BORDER, a <c>rotate</c> or <c>shear</c> register turns on
    ///   WIN_TRANSFORM, the rectangles are calculated, and an <c>onAction</c> script makes the window focusable with
    ///   the hand cursor
    /// </summary>
    procedure SetupFromState;
    /// <summary>
    ///   idWindow::CalcClientRect: from the <c>rect</c> variable computes the draw rectangle (moved to the parent
    ///   center with WIN_HCENTER or WIN_VCENTER, back by its size with WIN_INVERTRECT), the client rectangle (inside
    ///   the border), the text rectangle (2 pixels in, plus the text alignment) and the origin used for rotation
    /// </summary>
    procedure CalcClientRect(const AXOffset, AYOffset: Single);
    /// <summary>
    ///   idWindow::CalcRects: calculates the rectangles of this window and, recursively, of the draw windows that
    ///   are not simple, in screen coordinates (the offset of the parent plus the scroll offset); the rectangles are
    ///   stored relative again afterwards, only the actual position stays absolute
    /// </summary>
    procedure CalcRects(const AX, AY: Single);
    /// <summary>Turns on bits of the window flags (WIN_*)</summary>
    procedure SetFlag(const AFlag: Cardinal);
    /// <summary>Turns off bits of the window flags (WIN_*)</summary>
    procedure ClearFlag(const AFlag: Cardinal);
    /// <summary>Sets the parent window; the parent does not own it (see <c>AddChild</c>)</summary>
    procedure SetParent(const AWindow: TGuiWindow);
    /// <summary>
    ///   Appends a child, remembers its index as its child id (used by the save game) and takes ownership of it
    /// </summary>
    procedure AddChild(const AWindow: TGuiWindow);
    /// <summary>
    ///   Registers a variable that is bound to the gui state dictionary so <c>UpdateWinVars</c> refreshes it; adding
    ///   it twice has no effect
    /// </summary>
    procedure AddUpdateVar(const AVariable: TGuiWinVar);
    /// <summary>
    ///   Adds a variable made by <c>definefloat</c>, <c>definevec4</c> or a <c>gui::</c> name, found later by
    ///   <c>GetWinVarByName</c>; adding it twice has no effect
    /// </summary>
    procedure AddDefinedVar(const AVariable: TGuiWinVar);
    /// <summary>
    ///   idWindow::IsSimple: true for a window that has nothing but its look (no operations, no centering flags, no
    ///   children or draw windows, no scripts, no time line or named events); such a window is only drawn and gets
    ///   no events
    /// </summary>
    function IsSimple: Boolean;
    /// <summary>True if this window or a child has an <c>onAction</c> script</summary>
    function Interactive: Boolean;
    /// <summary>True if this window or a child has variables bound to the gui state</summary>
    function ContainsStateVars: Boolean;
    /// <summary>The transitions running in this window and in its children</summary>
    function NumTransitions: Integer;
    /// <summary>idWindow::FindChildByName: this window, a window of <c>DrawWindows</c> or one under them, case-insensitive</summary>
    function FindDrawWindow(const AName: AnsiString; out AIsSimple: Boolean): TGuiWindow;
    /// <summary>
    ///   idWindow::GetWinVarByName: the variable with this name: a built-in one, one defined in the window, a new
    ///   string variable for a name that starts with the gui prefix, or with <c>AFixup</c> a variable of another
    ///   window written <c>window::variable</c>; nil if there is none. <c>AOwner</c> receives the window that owns
    ///   it. With <c>AFixup</c> the register of that name is turned off, since the script now drives it
    /// </summary>
    function GetWinVarByName(const AName: AnsiString; const AFixup: Boolean;
      out AOwner: IGuiWindowNode): TGuiWinVar; virtual;
    /// <summary>
    ///   idWindow::SetFocus: the window gets the focus if it has WIN_CANFOCUS; the desktop remembers it and the
    ///   window that had it is told it lost it. Returns the window that lost the focus, nil if none
    /// </summary>
    function SetFocus(const AWindow: TGuiWindow; const AScripts: Boolean = True): TGuiWindow;
    /// <summary>
    ///   Names a variable and binds it to the state dictionary; if the name asks for it the variable is refreshed by
    ///   <c>UpdateWinVars</c>
    /// </summary>
    procedure InitVar(const AVar: TGuiWinVar; const AName: AnsiString);
    /// <summary>Reads an expression from the source and returns the register that holds its result</summary>
    function ParseExpression(const ASource: TIdParser): Integer;
    /// <summary>The register that holds a constant, shared with an equal constant already in the store</summary>
    function ExpressionConstant(const AValue: Single): Integer;
    /// <summary>
    ///   The text in the language of the context (the string table entry), or the text itself when there is no
    ///   language
    /// </summary>
    function TranslateString(const AText: AnsiString): AnsiString;
    /// <summary>True if the window has register operations (expressions) to evaluate</summary>
    function HasOps: Boolean;
    /// <summary>
    ///   idWindow::EvalRegs: evaluates the register operations at the current time and returns the register
    ///   <c>ATest</c> (0 if out of range). The result is reused if the same window was the last evaluated, unless
    ///   <c>AForce</c>
    /// </summary>
    function EvalRegs(const ATest: Integer = -1; const AForce: Boolean = False): Single;
    /// <summary>Appends a command for the game to the pending ones, separated by ' ; '</summary>
    procedure AddCommand(const ACommand: AnsiString);
    /// <summary>
    ///   Starts a transition of a variable from one value to another over <c>ATime</c> ms; the acceleration and
    ///   deceleration times are fractions of it
    /// </summary>
    /// <param name="AAccelTime">The fraction of <c>ATime</c> spent accelerating</param>
    /// <param name="ADecelTime">The fraction of <c>ATime</c> spent decelerating</param>
    procedure AddTransition(const AVariable: TGuiWinVar; const AFrom, ATo: TIdVec4; const ATime: Integer;
      const AAccelTime, ADecelTime: Single);
    /// <summary>Marks the window as running a transition (WIN_INTRANSITION)</summary>
    procedure StartTransition;
    /// <summary>
    ///   idWindow::ResetTime: restarts the time line of the window at <c>ATime</c> ms, makes the time events at or
    ///   after it pending again, turns notime off and drops the finished transitions
    /// </summary>
    procedure ResetTime(const ATime: Integer);
    /// <summary>Restarts the cinematic of the background material at the current time</summary>
    procedure ResetCinematics;
    /// <summary>Runs the script of an event; false if the window has none</summary>
    function RunScript(const AEvent: TGuiScriptEvent): Boolean;
    /// <summary>Runs a script list on this window; false if the list is nil</summary>
    function RunScriptList(const AList: TGuiScriptList): Boolean;
    /// <summary>
    ///   RunTimeEvents: at most once per USERCMD_MSEC; updates the gui variables, evaluates the registers,
    ///   moves the transitions, runs the time line and the onEvent script, then the children
    /// </summary>
    function RunTimeEvents(const ATime: Integer): Boolean;
    /// <summary>
    ///   idWindow::RunNamedEvent: runs the script of every named event with this name (ignoring case) in this
    ///   window, after refreshing its variables and registers, then does the same in the children
    /// </summary>
    procedure RunNamedEvent(const AEventName: AnsiString); virtual;
    /// <summary>
    ///   Runs the <c>onActivate</c> or <c>onDeactivate</c> script of the window and of its children; <c>AAct</c>
    ///   collects the commands separated by ' ; '
    /// </summary>
    procedure Activate(const AActivate: Boolean; var AAct: AnsiString); virtual;
    /// <summary>idWindow::SetBuddy: a slider tells its buddy window (a list or an edit window) who it is</summary>
    procedure SetBuddy(const ABuddy: TGuiWindow); virtual;
    /// <summary>idWindow::HandleBuddyUpdate: the buddy slider changed its value</summary>
    procedure HandleBuddyUpdate(const ABuddy: TGuiWindow); virtual;
    /// <summary>
    ///   Runs the <c>onTrigger</c> script of the window and of its children, then redraws state
    ///   (<c>StateChanged</c>)
    /// </summary>
    procedure Trigger;
    /// <summary>
    ///   idWindow::StateChanged: refreshes the variables, evaluates the registers and does the same in the draw
    ///   windows; with <c>ARedraw</c> the desktop is drawn and the background cinematics are advanced
    /// </summary>
    procedure StateChanged(const ARedraw: Boolean); virtual;
    /// <summary>idWindow::Redraw: the window and its children, with time events (the desktop), clipping and the transform</summary>
    procedure Redraw(const AX, AY: Single); virtual;
    /// <summary>idWindow::Draw: the text of the window (the subclasses draw their own content)</summary>
    procedure Draw(const ATime: Integer; const AX, AY: Single); virtual;
    /// <summary>idWindow::DrawBackground: the back color and the material</summary>
    procedure DrawBackground(const ARect: TGuiRectangle); virtual;
    /// <summary>The rectangles move by an offset (drawRect, clientRect and textRect of Redraw)</summary>
    procedure OffsetRects(const AX, AY: Single);
    /// <summary>Advances the cinematic of the background material to the current time, if it has one</summary>
    procedure UpdateBackgroundCinematic;
    /// <summary>
    ///   idWindow::HandleEvent: a key, a character or a movement of the mouse; the keys go to the child under the
    ///   cursor or with the focus. The result is the command for the game (and what the windows asked in
    ///   <c>Command</c> and the context in <c>PendingCommand</c>)
    /// </summary>
    function HandleEvent(const AEvent: TGuiSysEvent; var AUpdateVisuals: Boolean): AnsiString; virtual;
    /// <summary>idWindow::RouteMouseCoords: the window under the cursor gets MouseEnter and the one it left MouseExit</summary>
    function RouteMouseCoords(const AX, AY: Single): AnsiString; virtual;
    /// <summary>Runs the <c>onMouseEnter</c> script, unless the window takes no events</summary>
    procedure MouseEnter; virtual;
    /// <summary>Runs the <c>onMouseExit</c> script, unless the window takes no events</summary>
    procedure MouseExit; virtual;
    /// <summary>
    ///   The window got the focus; nothing to do in the base window (types such as edit and list override it)
    /// </summary>
    procedure GainFocus; virtual;
    /// <summary>The window lost the focus; nothing to do in the base window</summary>
    procedure LoseFocus; virtual;
    /// <summary>The window captured the mouse; nothing to do in the base window</summary>
    procedure GainCapture; virtual;
    /// <summary>The window lost the mouse capture: WIN_CAPTURE is cleared</summary>
    procedure LoseCapture; virtual;
    /// <summary>idWindow::SetCapture: the window takes the mouse; the desktop remembers it</summary>
    function SetCapture(const AWindow: TGuiWindow): TGuiWindow;
    /// <summary>idWindow::BringToTop: a modal child goes last, to be drawn and hit first</summary>
    procedure BringToTop(const AWindow: TGuiWindow);
    /// <summary>idWindow::GetCaptureChild: only the desktop knows it</summary>
    function GetCaptureChild: TGuiWindow;
    /// <summary>idWindow::GetFocusedChild: only the desktop knows it</summary>
    function GetFocusedChild: TGuiWindow;
    /// <summary>idWindow::Contains(rect, x, y): the rectangle moved to where the window is on the screen</summary>
    function ContainsRect(const ARect: TGuiRectangle; const AX, AY: Single): Boolean;
    /// <summary>
    ///   True if the point is inside the draw rectangle placed at the actual (screen) position of the window
    /// </summary>
    function ContainsPoint(const AX, AY: Single): Boolean;
    /// <summary>The index of a child in the list of children, -1 if it is not one</summary>
    function GetChildIndex(const AWindow: TGuiWindow): Integer;
    /// <summary>idWindow::SetChildWinVarVal: sets a variable of a window by names and stops the registers from driving it</summary>
    procedure SetChildWinVarVal(const AName, AVariable, AValue: AnsiString);
    /// <summary>idWindow::InsertChild: a child that is not read from the text (the scroll bar of a list); it is drawn before ABefore, or last</summary>
    function InsertChild(const AWindow: TGuiWindow; const ABefore: TGuiWindow = nil): Boolean;
    /// <summary>idWindow::SetFont, GetMaxCharHeight and GetMaxCharWidth: sizes of the font of the window at its text scale</summary>
    procedure SetFont;
    /// <summary>The tallest character of the window font at its text scale</summary>
    function GetMaxCharHeight: Single;
    /// <summary>The widest character of the window font at its text scale</summary>
    function GetMaxCharWidth: Single;
    /// <summary>idWindow::WriteToSaveGame: the state that changes at run time (the text of the .gui is read again first)</summary>
    procedure WriteToSaveGame(const AWriter: TGuiSaveWriter);
    /// <summary>
    ///   Reads what <c>WriteToSaveGame</c> wrote, in the same order, for this window and its draw windows; an
    ///   impossible count of transitions or registers is an <c>EGuiSaveException</c>. Transitions find their
    ///   variables later in <c>FixupTransitions</c> (run by the desktop)
    /// </summary>
    procedure ReadFromSaveGame(const AReader: TGuiSaveReader);
    /// <summary>idWindow::FixupTransitions: the transitions read from a save game find their variables by window name</summary>
    procedure FixupTransitions;
    /// <summary>The child under the mouse</summary>
    property OverChild: TGuiWindow read FOverChild write FOverChild;
    /// <summary>True while the mouse is over the window</summary>
    property Hover: Boolean read FHover write FHover;
    /// <summary>The child that captured the mouse, set without any notification (for the desktop)</summary>
    property CaptureChildRaw: TGuiWindow read FCaptureChild write FCaptureChild;
    /// <summary>The material of the background: found by name when the name changed, nil for an empty name</summary>
    function GetBackground: IGuiMaterial;
    /// <summary>The background material set directly, not by name (idWindow::background of a scroll bar made by its owner)</summary>
    procedure SetBackgroundMaterial(const AMaterial: IGuiMaterial);
    /// <summary>The state shared by every window of the gui</summary>
    property Context: TGuiContext read FContext;
    /// <summary>The x of the window on the screen, set by <c>CalcRects</c></summary>
    property ActualX: Single read FActualX write FActualX;
    /// <summary>The y of the window on the screen, set by <c>CalcRects</c></summary>
    property ActualY: Single read FActualY write FActualY;
    /// <summary>The scroll offset of the children, x</summary>
    property XOffset: Single read FXOffset;
    /// <summary>The scroll offset of the children, y</summary>
    property YOffset: Single read FYOffset;
    /// <summary>
    ///   idWindow::ClientToScreen: adds the position of the window and of its parents to the rectangle (the sums are
    ///   whole numbers, as in the original)
    /// </summary>
    procedure ClientToScreen(var ARect: TGuiRectangle);
    /// <summary>idWindow::ScreenToClient: the reverse of <c>ClientToScreen</c></summary>
    procedure ScreenToClient(var ARect: TGuiRectangle);
    /// <summary>Writes a warning to the log of the context, if there is one</summary>
    procedure Warning(const AText: string);
    /// <summary>The name after the keyword (<c>windowDef Name</c>)</summary>
    property Name: AnsiString read FName;
    /// <summary>The text of the <c>comment</c> key</summary>
    property Comment: AnsiString read FComment;
    /// <summary>The window flags (WIN_*)</summary>
    property Flags: Cardinal read FFlags;
    /// <summary>The parent window, nil for the desktop</summary>
    property Parent: TGuiWindow read FParent;
    /// <summary>How many children (windows that get events)</summary>
    property ChildCount: Integer read GetChildCount;
    /// <summary>The child at an index</summary>
    property Children[const AIndex: Integer]: TGuiWindow read GetChildren;
    /// <summary>How many windows are drawn: the children and the simple windows</summary>
    property DrawWindowCount: Integer read GetDrawWindowCount;
    /// <summary>The window drawn at an index and whether it is a simple one</summary>
    property DrawWindows[const AIndex: Integer]: TGuiDrawWindow read GetDrawWindows;
    /// <summary>The script list of an event, nil if none</summary>
    property Scripts[const AEvent: TGuiScriptEvent]: TGuiScriptList read GetScripts;
    /// <summary>How many <c>onTime</c> events</summary>
    property TimeLineEventCount: Integer read GetTimeLineEventCount;
    /// <summary>The <c>onTime</c> event at an index</summary>
    property TimeLineEvents[const AIndex: Integer]: TGuiTimeLineEvent read GetTimeLineEvents;
    /// <summary>How many <c>onNamedEvent</c> events</summary>
    property NamedEventCount: Integer read GetNamedEventCount;
    /// <summary>How many transitions run in this window (not its children)</summary>
    property TransitionCount: Integer read GetTransitionCount;
    /// <summary>How many variables are refreshed from the state dictionary</summary>
    property UpdateVarCount: Integer read GetUpdateVarCount;
    /// <summary>How many variables were defined in the window</summary>
    property DefinedVarCount: Integer read GetDefinedVarCount;
    /// <summary>The defined variable at an index</summary>
    property DefinedVars[const AIndex: Integer]: TGuiWinVar read GetDefinedVars;
    /// <summary>The expression store: operations and registers of the window</summary>
    property Store: TGuiExpressionStore read FStore;
    /// <summary>The named registers of the window (the ones <c>rotate</c>, <c>shear</c>, the colors... use)</summary>
    property RegList: TGuiRegisterList read FRegList;
    /// <summary>The commands for the game that the window collected and the desktop has not taken yet</summary>
    property Command: AnsiString read FCommand write FCommand;
    /// <summary>The child that has the focus (only meaningful on the desktop)</summary>
    property FocusedChild: TGuiWindow read FFocusedChild;
    /// <summary>The time at which the time line of the window started</summary>
    property TimeLine: Integer read FTimeLine;
    /// <summary>The rectangle the window is drawn in, relative to its parent</summary>
    property DrawRect: TGuiRectangle read FDrawRect;
    /// <summary>The draw rectangle without the border</summary>
    property ClientRect: TGuiRectangle read FClientRect;
    /// <summary>The client rectangle moved 2 pixels in and by the text alignment</summary>
    property TextRect: TGuiRectangle read FTextRect;
    /// <summary>The center of the rectangle, the point rotation turns around</summary>
    property Origin: TIdVec2 read FOrigin;
    /// <summary>The <c>shear</c> factors</summary>
    property Shear: TIdVec2 read FShear;
    /// <summary>The font number</summary>
    property FontNum: Integer read FFontNum;
    /// <summary>The cursor shown over the window (GUI_CURSOR_*)</summary>
    property Cursor: Integer read FCursor;
    /// <summary>The text alignment (left, center, right)</summary>
    property TextAlign: Integer read FTextAlign write FTextAlign;
    /// <summary>The x offset added to the text rectangle</summary>
    property TextAlignX: Single read FTextAlignX;
    /// <summary>The y offset added to the text rectangle</summary>
    property TextAlignY: Single read FTextAlignY;
    /// <summary>The text shadow setting</summary>
    property TextShadow: Integer read FTextShadow;
    /// <summary>The width of the border, 0 for none</summary>
    property BorderSize: Single read FBorderSize;
    /// <summary>The horizontal scale of the background material</summary>
    property MatScaleX: Single read FMatScaleX;
    /// <summary>The vertical scale of the background material</summary>
    property MatScaleY: Single read FMatScaleY;
    /// <summary>The width of the virtual screen used to keep the aspect (default 640)</summary>
    property ForceAspectWidth: Single read FForceAspectWidth;
    /// <summary>The height of the virtual screen used to keep the aspect (default 480)</summary>
    property ForceAspectHeight: Single read FForceAspectHeight;
    /// <summary>The <c>notime</c> variable: while true the time line does not run</summary>
    property NoTime: TGuiWinBool read FNoTime;
    /// <summary>The <c>visible</c> variable: an invisible window is not drawn</summary>
    property Visible: TGuiWinBool read FVisible;
    /// <summary>The <c>noevents</c> variable: while true the window gets no mouse events</summary>
    property NoEvents: TGuiWinBool read FNoEvents;
    /// <summary>The <c>hidecursor</c> variable</summary>
    property HideCursor: TGuiWinBool read FHideCursor;
    /// <summary>The <c>rect</c> variable: x, y, width and height</summary>
    property Rect: TGuiWinRectangle read FRect;
    /// <summary>The <c>backcolor</c> variable</summary>
    property BackColor: TGuiWinVec4 read FBackColor;
    /// <summary>The <c>matcolor</c> variable: the color the background material is drawn with</summary>
    property MatColor: TGuiWinVec4 read FMatColor;
    /// <summary>The <c>forecolor</c> variable: the text color</summary>
    property ForeColor: TGuiWinVec4 read FForeColor;
    /// <summary>The <c>hovercolor</c> variable: the text color under the mouse</summary>
    property HoverColor: TGuiWinVec4 read FHoverColor;
    /// <summary>The <c>bordercolor</c> variable</summary>
    property BorderColor: TGuiWinVec4 read FBorderColor;
    /// <summary>The <c>textscale</c> variable</summary>
    property TextScale: TGuiWinFloat read FTextScale;
    /// <summary>The <c>rotate</c> variable, in degrees</summary>
    property Rotate: TGuiWinFloat read FRotate;
    /// <summary>The <c>text</c> variable</summary>
    property Text: TGuiWinStr read FText;
    /// <summary>The <c>background</c> variable: the name of the material</summary>
    property BackgroundName: TGuiWinBackground read FBackgroundName;
  private
    // the interfaces; the methods that have another name in the class than in the interface
    function IGuiExpressionHost.GetWinVarByName = HostGetWinVarByName;
    function IGuiWindowNode.FindChildByName = NodeFindChildByName;
    procedure IGuiWindowNode.SetFocus = NodeSetFocus;
    function IGuiWindowNode.GetParent = GetParentNode;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Text.Token, DelphiDoom.IdLib.Text.Types, DelphiDoom.IdLib.Text.Strings,
  DelphiDoom.Scanner.IdCNumbers, DelphiDoom.Gui.WinVar.Int, DelphiDoom.Gui.Regs.Register,
  DelphiDoom.Gui.Window.Painter, DelphiDoom.Gui.Window.Events, DelphiDoom.Gui.WinVar.Vec2, DelphiDoom.Gui.WinVar.Vec3,
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Scanner.IdDict;

resourcestring
  SSaveTransitions = 'the save game has %d transitions in a window';
  SSaveTransitionKind = 'the save game has a transition of kind %d';
  SSaveRegisters = 'the save game has %d registers in a window of %d';

type
  TGuiRegisterEntry = record
    Name: AnsiString;
    RegisterType: TGuiRegisterType;
  end;

const
  // idWindow::RegisterVars
  REGISTER_VARS: array[0..25] of TGuiRegisterEntry = (
    (Name: 'forecolor'; RegisterType: rtVec4), (Name: 'hovercolor'; RegisterType: rtVec4),
    (Name: 'backcolor'; RegisterType: rtVec4), (Name: 'bordercolor'; RegisterType: rtVec4),
    (Name: 'rect'; RegisterType: rtRectangle), (Name: 'matcolor'; RegisterType: rtVec4),
    (Name: 'scale'; RegisterType: rtVec2), (Name: 'translate'; RegisterType: rtVec2),
    (Name: 'rotate'; RegisterType: rtFloat), (Name: 'textscale'; RegisterType: rtFloat),
    (Name: 'visible'; RegisterType: rtBool), (Name: 'noevents'; RegisterType: rtBool),
    (Name: 'text'; RegisterType: rtString), (Name: 'background'; RegisterType: rtString),
    (Name: 'runscript'; RegisterType: rtString), (Name: 'varbackground'; RegisterType: rtString),
    (Name: 'cvar'; RegisterType: rtString), (Name: 'choices'; RegisterType: rtString),
    (Name: 'choiceVar'; RegisterType: rtString), (Name: 'bind'; RegisterType: rtString),
    (Name: 'modelRotate'; RegisterType: rtVec4), (Name: 'modelOrigin'; RegisterType: rtVec4),
    (Name: 'lightOrigin'; RegisterType: rtVec4), (Name: 'lightColor'; RegisterType: rtVec4),
    (Name: 'viewOffset'; RegisterType: rtVec4), (Name: 'hideCursor'; RegisterType: rtBool));

{ TGuiWindow }

constructor TGuiWindow.Create(const AContext: TGuiContext; const ACreator: TGuiWindowCreator);
var
  LEvent: TGuiScriptEvent;
begin
  inherited Create;
  FContext := AContext;
  FCreator := ACreator;
  FChildren := TList<TGuiWindow>.Create;
  FOwned := TObjectList<TGuiWindow>.Create(True);
  FDrawWindows := TList<TGuiDrawWindow>.Create;
  FPendingTransitions := TList<TGuiPendingTransition>.Create;
  FDefinedVars := TObjectList<TGuiWinVar>.Create(True);
  FUpdateVars := TList<TGuiWinVar>.Create;
  FTimeLineEvents := TObjectList<TGuiTimeLineEvent>.Create(True);
  FNamedEvents := TObjectList<TGuiNamedEvent>.Create(True);
  FTransitions := TObjectList<TGuiTransition>.Create(True);
  FNoTime := TGuiWinBool.Create;
  FVisible := TGuiWinBool.Create;
  FNoEvents := TGuiWinBool.Create;
  FHideCursor := TGuiWinBool.Create;
  FRect := TGuiWinRectangle.Create;
  FBackColor := TGuiWinVec4.Create;
  FMatColor := TGuiWinVec4.Create;
  FForeColor := TGuiWinVec4.Create;
  FHoverColor := TGuiWinVec4.Create;
  FBorderColor := TGuiWinVec4.Create;
  FTextScale := TGuiWinFloat.Create;
  FRotate := TGuiWinFloat.Create;
  FText := TGuiWinStr.Create;
  FBackgroundName := TGuiWinBackground.Create;
  FStore := TGuiExpressionStore.Create(AContext.SourceFile, AContext.Log);
  FRegList := TGuiRegisterList.Create;
  FEvaluator := TGuiExpressionEvaluator.Create(AContext.Tables, AContext.Log);
  FExpressionParser := TGuiExpressionParser.Create(FStore, Self, AContext.Tables);
  FScriptParser := TGuiScriptParser.Create(Self);
  for LEvent := Low(TGuiScriptEvent) to High(TGuiScriptEvent) do
    FScripts[LEvent] := nil;
  CommonInit;
end;

destructor TGuiWindow.Destroy;
begin
  CleanUp;
  FScriptParser.Free;
  FExpressionParser.Free;
  FEvaluator.Free;
  FRegList.Free;
  FStore.Free;
  FBackgroundName.Free;
  FText.Free;
  FRotate.Free;
  FTextScale.Free;
  FBorderColor.Free;
  FHoverColor.Free;
  FForeColor.Free;
  FMatColor.Free;
  FBackColor.Free;
  FRect.Free;
  FHideCursor.Free;
  FNoEvents.Free;
  FVisible.Free;
  FNoTime.Free;
  FTransitions.Free;
  FNamedEvents.Free;
  FTimeLineEvents.Free;
  FUpdateVars.Free;
  FDefinedVars.Free;
  FDrawWindows.Free;
  FOwned.Free;
  FChildren.Free;
  inherited Destroy;
end;

procedure TGuiWindow.CommonInit;
var
  LEvent: TGuiScriptEvent;
  LOne: TIdVec4;
begin
  FChildId := 0;
  FFlags := 0;
  FLastTimeRun := 0;
  FOrigin.Zero;
  FFontNum := 0;
  FTimeLine := -1;
  FXOffset := 0.0;
  FYOffset := 0.0;
  FCursor := 0;
  FForceAspectWidth := 640;
  FForceAspectHeight := 480;
  FMatScaleX := 1;
  FMatScaleY := 1;
  FBorderSize := 0;
  FNoTime.Value := False;
  FVisible.Value := True;
  FTextAlign := 0;
  FTextAlignX := 0;
  FTextAlignY := 0;
  FNoEvents.Value := False;
  FRotate.Value := 0;
  FShear.Zero;
  FTextScale.Value := 0.35;
  FBackColor.Zero;
  LOne := TIdVec4.Create(1, 1, 1, 1);
  FForeColor.Value := LOne;
  FHoverColor.Value := LOne;
  FMatColor.Value := LOne;
  FBorderColor.Zero;
  FBackgroundName.Value := '';
  FFocusedChild := nil;
  FCaptureChild := nil;
  FParent := nil;
  FTextShadow := 0;
  for LEvent := Low(TGuiScriptEvent) to High(TGuiScriptEvent) do
    FScripts[LEvent] := nil;
  FHideCursor.Value := False;
end;

procedure TGuiWindow.CleanUp;
var
  LEvent: TGuiScriptEvent;
begin
  // the register list and the operations refer to the variables that are about to be freed
  FRegList.Reset;
  FStore.Clear;
  FNamedEvents.Clear;
  FDrawWindows.Clear;
  FChildren.Clear;
  FOwned.Clear;
  FUpdateVars.Clear;
  FTransitions.Clear;
  FDefinedVars.Clear;
  FTimeLineEvents.Clear;
  for LEvent := Low(TGuiScriptEvent) to High(TGuiScriptEvent) do
    FreeAndNil(FScripts[LEvent]);
  CommonInit;
end;

procedure TGuiWindow.Warning(const AText: string);
begin
  if Assigned(FContext.Log) then
    FContext.Log.Warning(AText);
end;

function TGuiWindow.GetSourceFile: AnsiString;
begin
  Result := FContext.SourceFile;
end;

function TGuiWindow.GetGameHost: IGuiGameHost;
begin
  Result := FContext.GameHost;
end;

function TGuiWindow.GetParentNode: IGuiWindowNode;
begin
  if Assigned(FParent) then
    Result := FParent
  else
    Result := nil;
end;

function TGuiWindow.GetName: AnsiString;
begin
  Result := FName;
end;

function TGuiWindow.GetCommand: AnsiString;
begin
  Result := FCommand;
end;

procedure TGuiWindow.SetCommand(const AValue: AnsiString);
begin
  FCommand := AValue;
end;

function TGuiWindow.GetRectVar: TGuiWinVar;
begin
  Result := FRect;
end;

function TGuiWindow.GetDesktop: IGuiWindowNode;
begin
  Result := FContext.Desktop;
end;

function TGuiWindow.GetStore: TGuiExpressionStore;
begin
  Result := FStore;
end;

function TGuiWindow.GetDesktopWindow: TGuiWindow;
begin
  Result := nil;
  if Assigned(FContext.Desktop) then
    Result := FContext.Desktop as TGuiWindow;
end;

function TGuiWindow.GetChildCount: Integer;
begin
  Result := FChildren.Count;
end;

function TGuiWindow.GetChildren(const AIndex: Integer): TGuiWindow;
begin
  Result := FChildren[AIndex];
end;

function TGuiWindow.GetDrawWindowCount: Integer;
begin
  Result := FDrawWindows.Count;
end;

function TGuiWindow.GetDrawWindows(const AIndex: Integer): TGuiDrawWindow;
begin
  Result := FDrawWindows[AIndex];
end;

function TGuiWindow.GetScripts(const AEvent: TGuiScriptEvent): TGuiScriptList;
begin
  Result := FScripts[AEvent];
end;

function TGuiWindow.GetTimeLineEventCount: Integer;
begin
  Result := FTimeLineEvents.Count;
end;

function TGuiWindow.GetTimeLineEvents(const AIndex: Integer): TGuiTimeLineEvent;
begin
  Result := FTimeLineEvents[AIndex];
end;

function TGuiWindow.GetNamedEventCount: Integer;
begin
  Result := FNamedEvents.Count;
end;

function TGuiWindow.GetTransitionCount: Integer;
begin
  Result := FTransitions.Count;
end;

function TGuiWindow.GetUpdateVarCount: Integer;
begin
  Result := FUpdateVars.Count;
end;

function TGuiWindow.GetDefinedVarCount: Integer;
begin
  Result := FDefinedVars.Count;
end;

function TGuiWindow.GetDefinedVars(const AIndex: Integer): TGuiWinVar;
begin
  Result := FDefinedVars[AIndex];
end;

procedure TGuiWindow.SetFlag(const AFlag: Cardinal);
begin
  FFlags := FFlags or AFlag;
end;

procedure TGuiWindow.ClearFlag(const AFlag: Cardinal);
begin
  FFlags := FFlags and (not AFlag);
end;

procedure TGuiWindow.SetParent(const AWindow: TGuiWindow);
begin
  FParent := AWindow;
end;

procedure TGuiWindow.AddChild(const AWindow: TGuiWindow);
begin
  AWindow.FChildId := FChildren.Add(AWindow);
  FOwned.Add(AWindow);
end;

procedure TGuiWindow.AddUpdateVar(const AVariable: TGuiWinVar);
begin
  if FUpdateVars.IndexOf(AVariable) < 0 then
    FUpdateVars.Add(AVariable);
end;

procedure TGuiWindow.AddDefinedVar(const AVariable: TGuiWinVar);
begin
  if FDefinedVars.IndexOf(AVariable) < 0 then
    FDefinedVars.Add(AVariable);
end;

procedure TGuiWindow.AddDefinedVarOwned(const AVariable: TGuiWinVar);
begin
  FDefinedVars.Add(AVariable);
end;

procedure TGuiWindow.InitVar(const AVar: TGuiWinVar; const AName: AnsiString);
begin
  if AVar.Init(AName, FContext.StateDict) then
    AddUpdateVar(AVar);
end;

function TGuiWindow.ParseExpression(const ASource: TIdParser): Integer;
begin
  Result := FExpressionParser.ParseExpression(ASource);
end;

function TGuiWindow.ExpressionConstant(const AValue: Single): Integer;
begin
  Result := FStore.ExpressionConstant(AValue);
end;

function TGuiWindow.TranslateString(const AText: AnsiString): AnsiString;
begin
  if Assigned(FContext.Language) then
    Result := FContext.Language.GetString(AText)
  else
    Result := AText;
end;

function TGuiWindow.HasOps: Boolean;
begin
  Result := FStore.OpCount > 0;
end;

procedure TGuiWindow.SetInitialState(const AName: AnsiString);
begin
  FName := AName;
  FMatScaleX := 1.0;
  FMatScaleY := 1.0;
  FForceAspectWidth := 640.0;
  FForceAspectHeight := 480.0;
  FNoTime.Value := False;
  FVisible.Value := True;
  FFlags := 0;
end;

procedure TGuiWindow.ParseString(const ASource: TIdParser; var AOutput: AnsiString);
var
  LToken: TIdToken;
begin
  LToken := TIdToken.Create;
  if ASource.ReadToken(LToken) then
    AOutput := LToken.Text;
end;

procedure TGuiWindow.ParseVec4(const ASource: TIdParser; var AOutput: TIdVec4);
var
  LToken: TIdToken;
  LIndex: Integer;
begin
  LToken := TIdToken.Create;
  for LIndex := 0 to 3 do
  begin
    ASource.ReadToken(LToken);
    AOutput[LIndex] := TIdCNumbers.Atof(LToken.Text);
    if LIndex < 3 then
      ASource.ExpectTokenString(',');
  end;
end;

function TGuiWindow.ParseInternalVar(const AName: AnsiString; const ASource: TIdParser): Boolean;
var
  LToken: TIdToken;
  LFont: AnsiString;
  LText: AnsiString;

  function Is_(const AKey: AnsiString): Boolean;
  begin
    Result := TIdStrings.Icmp(AName, AKey) = 0;
  end;

  procedure FlagIfTrue(const AFlag: Cardinal);
  begin
    if ASource.ParseBool then
      FFlags := FFlags or AFlag;
  end;

begin
  Result := True;
  if Is_('showtime') then
    FlagIfTrue(WIN_SHOWTIME)
  else if Is_('showcoords') then
    FlagIfTrue(WIN_SHOWCOORDS)
  else if Is_('forceaspectwidth') then
    FForceAspectWidth := ASource.ParseFloat
  else if Is_('forceaspectheight') then
    FForceAspectHeight := ASource.ParseFloat
  else if Is_('matscalex') then
    FMatScaleX := ASource.ParseFloat
  else if Is_('matscaley') then
    FMatScaleY := ASource.ParseFloat
  else if Is_('bordersize') then
    FBorderSize := ASource.ParseFloat
  else if Is_('nowrap') then
    FlagIfTrue(WIN_NOWRAP)
  else if Is_('shadow') then
    FTextShadow := ASource.ParseInt
  else if Is_('textalign') then
    FTextAlign := ASource.ParseInt
  else if Is_('textalignx') then
    FTextAlignX := ASource.ParseFloat
  else if Is_('textaligny') then
    FTextAlignY := ASource.ParseFloat
  else if Is_('shear') then
  begin
    FShear.X := ASource.ParseFloat;
    LToken := TIdToken.Create;
    ASource.ReadToken(LToken);
    if TIdStrings.Icmp(LToken.Text, ',') <> 0 then
    begin
      ASource.Error('Expected comma in shear definiation');
      Exit(False);
    end;
    FShear.Y := ASource.ParseFloat;
  end
  else if Is_('wantenter') then
    FlagIfTrue(WIN_WANTENTER)
  else if Is_('naturalmatscale') then
    FlagIfTrue(WIN_NATURALMAT)
  else if Is_('noclip') then
    FlagIfTrue(WIN_NOCLIP)
  else if Is_('nocursor') then
    FlagIfTrue(WIN_NOCURSOR)
  else if Is_('menugui') then
    FlagIfTrue(WIN_MENUGUI)
  else if Is_('modal') then
    FlagIfTrue(WIN_MODAL)
  else if Is_('invertrect') then
    FlagIfTrue(WIN_INVERTRECT)
  else if Is_('name') then
    ParseString(ASource, FName)
  else if Is_('play') then
  begin
    Warning('play encountered during gui parse.. see Robert');
    LText := '';
    ParseString(ASource, LText);
  end
  else if Is_('comment') then
    ParseString(ASource, FComment)
  else if Is_('font') then
  begin
    LFont := '';
    ParseString(ASource, LFont);
    if Assigned(FContext.Fonts) then
      FFontNum := FContext.Fonts.FindFont(LFont)
    else
      FFontNum := 0;
  end
  else
    Result := False;
end;

procedure TGuiWindow.PostParse;
begin
end;

procedure TGuiWindow.DisableRegister(const AName: AnsiString);
var
  LRegister: TGuiRegister;
begin
  LRegister := FRegList.FindReg(AName);
  if Assigned(LRegister) then
    LRegister.Enabled := False;
end;

function TGuiWindow.GetSimpleWinVarByName(const AName: AnsiString): TGuiWinVar;
begin
  // idSimpleWindow::GetWinVarByName: fewer names than a window (no hovercolor, noevents, notime)
  Result := nil;
  if TIdStrings.Icmp(AName, 'background') = 0 then
    Result := FBackgroundName;
  if TIdStrings.Icmp(AName, 'visible') = 0 then
    Result := FVisible;
  if TIdStrings.Icmp(AName, 'rect') = 0 then
    Result := FRect;
  if TIdStrings.Icmp(AName, 'backColor') = 0 then
    Result := FBackColor;
  if TIdStrings.Icmp(AName, 'matColor') = 0 then
    Result := FMatColor;
  if TIdStrings.Icmp(AName, 'foreColor') = 0 then
    Result := FForeColor;
  if TIdStrings.Icmp(AName, 'borderColor') = 0 then
    Result := FBorderColor;
  if TIdStrings.Icmp(AName, 'textScale') = 0 then
    Result := FTextScale;
  if TIdStrings.Icmp(AName, 'rotate') = 0 then
    Result := FRotate;
  if TIdStrings.Icmp(AName, 'text') = 0 then
    Result := FText;
end;

function TGuiWindow.GetWinVarByName(const AName: AnsiString; const AFixup: Boolean;
  out AOwner: IGuiWindowNode): TGuiWinVar;
var
  LResult: TGuiWinVar;
  LGuiVar: Boolean;
  LIndex: Integer;
  LLength: Integer;
  LPosition: Integer;
  LWindowName: AnsiString;
  LVarName: AnsiString;
  LDesktop: TGuiWindow;
  LFound: TGuiWindow;
  LSimple: Boolean;
  LOwnerWindow: TGuiWindow;
  LNew: TGuiWinStr;
begin
  AOwner := nil;
  LResult := nil;
  if TIdStrings.Icmp(AName, 'notime') = 0 then
    LResult := FNoTime;
  if TIdStrings.Icmp(AName, 'background') = 0 then
    LResult := FBackgroundName;
  if TIdStrings.Icmp(AName, 'visible') = 0 then
    LResult := FVisible;
  if TIdStrings.Icmp(AName, 'rect') = 0 then
    LResult := FRect;
  if TIdStrings.Icmp(AName, 'backColor') = 0 then
    LResult := FBackColor;
  if TIdStrings.Icmp(AName, 'matColor') = 0 then
    LResult := FMatColor;
  if TIdStrings.Icmp(AName, 'foreColor') = 0 then
    LResult := FForeColor;
  if TIdStrings.Icmp(AName, 'hoverColor') = 0 then
    LResult := FHoverColor;
  if TIdStrings.Icmp(AName, 'borderColor') = 0 then
    LResult := FBorderColor;
  if TIdStrings.Icmp(AName, 'textScale') = 0 then
    LResult := FTextScale;
  if TIdStrings.Icmp(AName, 'rotate') = 0 then
    LResult := FRotate;
  if TIdStrings.Icmp(AName, 'noEvents') = 0 then
    LResult := FNoEvents;
  if TIdStrings.Icmp(AName, 'text') = 0 then
    LResult := FText;
  if TIdStrings.Icmp(AName, 'backGroundName') = 0 then
    LResult := FBackgroundName;
  if TIdStrings.Icmp(AName, 'hidecursor') = 0 then
    LResult := FHideCursor;

  LGuiVar := TIdStrings.FindText(AName, GUI_VAR_PREFIX) >= 0;
  for LIndex := 0 to FDefinedVars.Count - 1 do
    if TIdStrings.Icmp(AName, FDefinedVars[LIndex].GetName) = 0 then
    begin
      LResult := FDefinedVars[LIndex];
      Break;
    end;

  if Assigned(LResult) then
  begin
    if AFixup and ((AName = '') or (AName[1] <> '$')) then
      DisableRegister(AName);
    if Assigned(FParent) then
    begin
      LOwnerWindow := FParent.FindDrawWindow(FName, LSimple);
      if Assigned(LOwnerWindow) then
        AOwner := LOwnerWindow;
    end;
    Exit(LResult);
  end;

  LLength := Length(AName);
  if (LLength > 5) and LGuiVar then
  begin
    LNew := TGuiWinStr.Create;
    InitVar(LNew, AName);
    FDefinedVars.Add(LNew);
    Exit(LNew);
  end
  else if AFixup then
  begin
    LPosition := Pos('::', string(AName)) - 1;
    if LPosition > 0 then
    begin
      LWindowName := Copy(AName, 1, LPosition);
      LVarName := Copy(AName, LPosition + 3, MaxInt);
      LDesktop := GetDesktopWindow;
      if Assigned(LDesktop) then
      begin
        LFound := LDesktop.FindDrawWindow(LWindowName, LSimple);
        if Assigned(LFound) then
        begin
          if not LSimple then
            Exit(LFound.GetWinVarByName(LVarName, False, AOwner));
          AOwner := LFound;
          Exit(LFound.GetSimpleWinVarByName(LVarName));
        end;
      end;
    end;
  end;
  Result := nil;
end;

function TGuiWindow.HostGetWinVarByName(const AName: AnsiString; const AFixup: Boolean): TGuiWinVar;
var
  LOwner: IGuiWindowNode;
begin
  Result := GetWinVarByName(AName, AFixup, LOwner);
end;

function TGuiWindow.FindDrawWindow(const AName: AnsiString; out AIsSimple: Boolean): TGuiWindow;
var
  LIndex: Integer;
  LDraw: TGuiDrawWindow;
  LFound: TGuiWindow;
  LNestedSimple: Boolean;
begin
  AIsSimple := False;
  if TIdStrings.Icmp(FName, AName) = 0 then
    Exit(Self);
  for LIndex := 0 to FDrawWindows.Count - 1 do
  begin
    LDraw := FDrawWindows[LIndex];
    if TIdStrings.Icmp(LDraw.Window.FName, AName) = 0 then
    begin
      AIsSimple := LDraw.IsSimple;
      Exit(LDraw.Window);
    end;
    if not LDraw.IsSimple then
    begin
      LFound := LDraw.Window.FindDrawWindow(AName, LNestedSimple);
      if Assigned(LFound) then
      begin
        AIsSimple := LNestedSimple;
        Exit(LFound);
      end;
    end;
  end;
  Result := nil;
end;

function TGuiWindow.NodeFindChildByName(const AName: AnsiString; out AIsSimple: Boolean): IGuiWindowNode;
var
  LWindow: TGuiWindow;
begin
  LWindow := FindDrawWindow(AName, AIsSimple);
  if Assigned(LWindow) then
    Result := LWindow
  else
    Result := nil;
end;

function TGuiWindow.SetFocus(const AWindow: TGuiWindow; const AScripts: Boolean): TGuiWindow;
var
  LDesktop: TGuiWindow;
begin
  // only one child can have the focus; it is remembered by the desktop
  Result := nil;
  LDesktop := GetDesktopWindow;
  if (not Assigned(LDesktop)) or ((AWindow.FFlags and WIN_CANFOCUS) = 0) then
    Exit;
  Result := LDesktop.FFocusedChild;
  if Assigned(Result) then
  begin
    Result.ClearFlag(WIN_FOCUS);
    Result.LoseFocus;
  end;
  AWindow.SetFlag(WIN_FOCUS);
  AWindow.GainFocus;
  LDesktop.FFocusedChild := AWindow;
end;

procedure TGuiWindow.MouseEnter;
begin
  if FNoEvents.Value then
    Exit;
  RunScript(seMouseEnter);
end;

procedure TGuiWindow.MouseExit;
begin
  if FNoEvents.Value then
    Exit;
  RunScript(seMouseExit);
end;

procedure TGuiWindow.SetBuddy(const ABuddy: TGuiWindow);
begin
end;

procedure TGuiWindow.HandleBuddyUpdate(const ABuddy: TGuiWindow);
begin
end;

procedure TGuiWindow.GainFocus;
begin
end;

procedure TGuiWindow.LoseFocus;
begin
end;

procedure TGuiWindow.GainCapture;
begin
end;

procedure TGuiWindow.LoseCapture;
begin
  FFlags := FFlags and (not WIN_CAPTURE);
end;

function TGuiWindow.SetCapture(const AWindow: TGuiWindow): TGuiWindow;
var
  LIndex: Integer;
begin
  // only one child can have the capture
  Result := nil;
  for LIndex := 0 to FChildren.Count - 1 do
    if (FChildren[LIndex].FFlags and WIN_CAPTURE) <> 0 then
    begin
      Result := FChildren[LIndex];
      Result.LoseCapture;
      Break;
    end;
  AWindow.FFlags := AWindow.FFlags or WIN_CAPTURE;
  AWindow.GainCapture;
  GetDesktopWindow.FCaptureChild := AWindow;
end;

procedure TGuiWindow.BringToTop(const AWindow: TGuiWindow);
var
  LIndex: Integer;
begin
  if Assigned(AWindow) and ((AWindow.FFlags and WIN_MODAL) = 0) then
    Exit;
  for LIndex := 0 to FChildren.Count - 1 do
    if FChildren[LIndex] = AWindow then
    begin
      FChildren.Delete(LIndex);
      FChildren.Add(AWindow);
      Break;
    end;
end;

function TGuiWindow.GetCaptureChild: TGuiWindow;
begin
  Result := nil;
  if (FFlags and WIN_DESKTOP) <> 0 then
    Result := GetDesktopWindow.FCaptureChild;
end;

function TGuiWindow.GetFocusedChild: TGuiWindow;
begin
  Result := nil;
  if (FFlags and WIN_DESKTOP) <> 0 then
    Result := GetDesktopWindow.FFocusedChild;
end;

function TGuiWindow.ContainsRect(const ARect: TGuiRectangle; const AX, AY: Single): Boolean;
var
  LRect: TGuiRectangle;
  LDelta: Single;
begin
  LRect := ARect;
  LDelta := FActualX - FDrawRect.X;
  LRect.X := LRect.X + LDelta;
  LDelta := FActualY - FDrawRect.Y;
  LRect.Y := LRect.Y + LDelta;
  Result := LRect.Contains(AX, AY);
end;

function TGuiWindow.ContainsPoint(const AX, AY: Single): Boolean;
var
  LRect: TGuiRectangle;
begin
  LRect := FDrawRect;
  LRect.X := FActualX;
  LRect.Y := FActualY;
  Result := LRect.Contains(AX, AY);
end;

procedure TGuiWindow.SetChildWinVarVal(const AName, AVariable, AValue: AnsiString);
var
  LWindow: TGuiWindow;
  LSimple: Boolean;
  LVariable: TGuiWinVar;
  LOwner: IGuiWindowNode;
begin
  LWindow := FindDrawWindow(AName, LSimple);
  if not Assigned(LWindow) then
    Exit;
  if LSimple then
    LVariable := LWindow.GetSimpleWinVarByName(AVariable)
  else
    LVariable := LWindow.GetWinVarByName(AVariable, False, LOwner);
  if Assigned(LVariable) then
  begin
    LVariable.SetFromText(AValue);
    LVariable.Eval := False;
  end;
end;

function TGuiWindow.GetChildIndex(const AWindow: TGuiWindow): Integer;
begin
  Result := FChildren.IndexOf(AWindow);
end;

function TGuiWindow.InsertChild(const AWindow: TGuiWindow; const ABefore: TGuiWindow): Boolean;
var
  LDraw: TGuiDrawWindow;
  LIndex: Integer;
begin
  AddChild(AWindow);
  AWindow.FParent := Self;
  LDraw.Window := AWindow;
  LDraw.IsSimple := False;
  if Assigned(ABefore) then
  begin
    LIndex := GetChildIndex(ABefore);
    if LIndex <> -1 then
    begin
      FDrawWindows.Insert(LIndex, LDraw);
      Exit(True);
    end;
  end;
  FDrawWindows.Add(LDraw);
  Result := True;
end;

procedure TGuiWindow.SetFont;
begin
  if Assigned(FContext.DrawContext) then
    FContext.DrawContext.SetFont(FFontNum);
end;

function TGuiWindow.GetMaxCharHeight: Single;
begin
  SetFont;
  Result := FContext.DrawContext.MaxCharHeight(FTextScale.Value);
end;

function TGuiWindow.GetMaxCharWidth: Single;
begin
  SetFont;
  Result := FContext.DrawContext.MaxCharWidth(FTextScale.Value);
end;

function TGuiWindow.HandleEvent(const AEvent: TGuiSysEvent; var AUpdateVisuals: Boolean): AnsiString;
begin
  Result := TGuiWindowEvents.HandleEvent(Self, AEvent, AUpdateVisuals);
end;

function TGuiWindow.RouteMouseCoords(const AX, AY: Single): AnsiString;
begin
  Result := TGuiWindowEvents.RouteMouseCoords(Self, AX, AY);
end;

procedure TGuiWindow.NodeSetFocus(const AWindow: IGuiWindowNode);
begin
  if Assigned(AWindow) then
    SetFocus(AWindow as TGuiWindow);
end;

procedure TGuiWindow.ParseDefineFloat(const ASource: TIdParser);
var
  LToken: TIdToken;
  LWork: AnsiString;
  LVariable: TGuiWinFloat;
begin
  LToken := TIdToken.Create;
  ASource.ReadToken(LToken);
  LWork := TIdStrings.ToLower(LToken.Text);
  LVariable := TGuiWinFloat.Create;
  LVariable.SetName(LWork);
  FDefinedVars.Add(LVariable);
  FRegList.AddReg(LWork, rtFloat, ASource, Self, LVariable);
end;

procedure TGuiWindow.ParseDefineVec4(const ASource: TIdParser);
var
  LToken: TIdToken;
  LWork: AnsiString;
  LVariable: TGuiWinVec4;
  LDesktop: TGuiWindow;
begin
  LToken := TIdToken.Create;
  ASource.ReadToken(LToken);
  LWork := TIdStrings.ToLower(LToken.Text);
  LVariable := TGuiWinVec4.Create;
  LVariable.SetName(LWork);
  // the desktop keeps it, so that it outlives the window that defines it
  LDesktop := GetDesktopWindow;
  if not Assigned(LDesktop) then
    LDesktop := Self;
  LDesktop.FDefinedVars.Add(LVariable);
  LDesktop.FRegList.AddReg(LWork, rtVec4, ASource, LDesktop, LVariable);
end;

function TGuiWindow.ParseScriptEntry(const AName: AnsiString; const ASource: TIdParser): Boolean;
var
  LEvent: TGuiScriptEvent;
begin
  for LEvent := Low(TGuiScriptEvent) to High(TGuiScriptEvent) do
    if TIdStrings.Icmp(AName, GUI_SCRIPT_NAMES[LEvent]) = 0 then
    begin
      FScripts[LEvent].Free;
      FScripts[LEvent] := TGuiScriptList.Create;
      Exit(FScriptParser.ParseScript(ASource, FScripts[LEvent]));
    end;
  Result := False;
end;

function TGuiWindow.ParseRegEntry(const AName: AnsiString; const ASource: TIdParser): Boolean;
var
  LWork: AnsiString;
  LVariable: TGuiWinVar;
  LIndex: Integer;
  LOwner: IGuiWindowNode;
  LToken: TIdToken;
  LInt: TGuiWinInt;
  LFloat: TGuiWinFloat;
  LString: TGuiWinStr;
begin
  LWork := TIdStrings.ToLower(AName);
  LVariable := GetWinVarByName(LWork, False, LOwner);
  if Assigned(LVariable) then
    for LIndex := Low(REGISTER_VARS) to High(REGISTER_VARS) do
      if TIdStrings.Icmp(LWork, REGISTER_VARS[LIndex].Name) = 0 then
      begin
        FRegList.AddReg(LWork, REGISTER_VARS[LIndex].RegisterType, ASource, Self, LVariable);
        Exit(True);
      end;
  // not predefined: the next token is a value that is added to the state
  LToken := TIdToken.Create;
  if ASource.ReadToken(LToken) then
  begin
    if Assigned(LVariable) then
    begin
      LVariable.SetFromText(LToken.Text);
      Exit(True);
    end;
    if (LToken.TokenType = TT_NUMBER) and ((LToken.SubType and TT_INTEGER) <> 0) then
    begin
      LInt := TGuiWinInt.Create;
      LInt.Value := TIdCNumbers.Atoi(LToken.Text);
      LInt.SetName(LWork);
      FDefinedVars.Add(LInt);
    end
    else if (LToken.TokenType = TT_NUMBER) and ((LToken.SubType and TT_FLOAT) <> 0) then
    begin
      LFloat := TGuiWinFloat.Create;
      LFloat.Value := TIdCNumbers.Atof(LToken.Text);
      LFloat.SetName(LWork);
      FDefinedVars.Add(LFloat);
    end
    else
    begin
      LString := TGuiWinStr.Create;
      LString.Value := LToken.Text;
      LString.SetName(LWork);
      FDefinedVars.Add(LString);
    end;
  end;
  Result := True;
end;

procedure TGuiWindow.ParseOnTime(const ASource: TIdParser; var AOk: Boolean);
var
  LToken: TIdToken;
  LEvent: TGuiTimeLineEvent;
begin
  LToken := TIdToken.Create;
  if not ASource.ReadToken(LToken) then
  begin
    ASource.Error('Unexpected end of file');
    AOk := False;
    Exit;
  end;
  LEvent := TGuiTimeLineEvent.Create;
  LEvent.Time := TIdCNumbers.Atoi(LToken.Text);
  if not FScriptParser.ParseScript(ASource, LEvent.Script) then
  begin
    LEvent.Free;
    AOk := False;
    Exit;
  end;
  LEvent.Pending := True;
  FTimeLineEvents.Add(LEvent);
end;

procedure TGuiWindow.ParseOnNamedEvent(const ASource: TIdParser; var AOk: Boolean);
var
  LToken: TIdToken;
  LEvent: TGuiNamedEvent;
begin
  LToken := TIdToken.Create;
  if not ASource.ReadToken(LToken) then
  begin
    ASource.Error('Expected event name');
    AOk := False;
    Exit;
  end;
  LEvent := TGuiNamedEvent.Create(LToken.Text);
  if not FScriptParser.ParseScript(ASource, LEvent.Script) then
  begin
    LEvent.Free;
    AOk := False;
    Exit;
  end;
  FNamedEvents.Add(LEvent);
end;

function TGuiWindow.IsSimple: Boolean;
var
  LEvent: TGuiScriptEvent;
begin
  if HasOps then
    Exit(False);
  if (FFlags and (WIN_HCENTER or WIN_VCENTER)) <> 0 then
    Exit(False);
  if (FChildren.Count > 0) or (FDrawWindows.Count > 0) then
    Exit(False);
  for LEvent := Low(TGuiScriptEvent) to High(TGuiScriptEvent) do
    if Assigned(FScripts[LEvent]) then
      Exit(False);
  if FTimeLineEvents.Count > 0 then
    Exit(False);
  Result := FNamedEvents.Count = 0;
end;

procedure TGuiWindow.AdoptSimple(const AWindow: TGuiWindow);
var
  LDraw: TGuiDrawWindow;

  procedure Track(const AVariable: TGuiWinVar);
  begin
    if AVariable.NeedsUpdate then
      AddUpdateVar(AVariable);
  end;

begin
  FOwned.Add(AWindow);
  LDraw.Window := AWindow;
  LDraw.IsSimple := True;
  FDrawWindows.Add(LDraw);
  // idSimpleWindow::idSimpleWindow: the parent updates the variables bound to the state
  Track(AWindow.FText);
  Track(AWindow.FVisible);
  Track(AWindow.FRect);
  Track(AWindow.FBackColor);
  Track(AWindow.FMatColor);
  Track(AWindow.FForeColor);
  Track(AWindow.FBorderColor);
  Track(AWindow.FTextScale);
  Track(AWindow.FRotate);
  Track(AWindow.FBackgroundName);
end;

procedure TGuiWindow.ParseWindowDef(const ASource: TIdParser; const ARebuild: Boolean; const AIsAnimation: Boolean);
var
  LToken: TIdToken;
  LName: AnsiString;
  LExisting: TGuiWindow;
  LWindow: TGuiWindow;
  LSimple: Boolean;
  LDraw: TGuiDrawWindow;
begin
  // as in the original, an animationDef hides and empties this window, not the new one
  if AIsAnimation then
  begin
    FVisible.Value := False;
    FRect.Value := TGuiRectangle.Create(0, 0, 0, 0);
  end;
  LToken := TIdToken.Create;
  ASource.ExpectTokenType(TT_NAME, 0, LToken);
  LName := LToken.Text;
  ASource.UnreadToken(LToken);
  LExisting := FindDrawWindow(LName, LSimple);
  if Assigned(LExisting) and (not LSimple) then
    LExisting.Parse(ASource, ARebuild)
  else
  begin
    LWindow := TGuiWindow.Create(FContext, FCreator);
    LWindow.Parse(ASource, ARebuild);
    LWindow.SetParent(Self);
    if LWindow.IsSimple then
      AdoptSimple(LWindow)
    else
    begin
      AddChild(LWindow);
      SetFocus(LWindow, False);
      LDraw.Window := LWindow;
      LDraw.IsSimple := False;
      FDrawWindows.Add(LDraw);
    end;
  end;
end;

procedure TGuiWindow.ParseKeywordWindow(const ASource: TIdParser; const ARebuild: Boolean; const AWindow: TGuiWindow);
var
  LDraw: TGuiDrawWindow;
begin
  AWindow.Parse(ASource, ARebuild);
  AddChild(AWindow);
  AWindow.SetParent(Self);
  LDraw.Window := AWindow;
  LDraw.IsSimple := False;
  FDrawWindows.Add(LDraw);
end;

function TGuiWindow.Parse(const ASource: TIdParser; const ARebuild: Boolean): Boolean;
var
  LToken: TIdToken;
  LWindow: TGuiWindow;
begin
  if ARebuild then
    CleanUp;
  FTimeLineEvents.Clear;
  FTransitions.Clear;
  FNamedEvents.Clear;
  LToken := TIdToken.Create;
  ASource.ExpectTokenType(TT_NAME, 0, LToken);
  SetInitialState(LToken.Text);
  ASource.ExpectTokenString('{');
  ASource.ExpectAnyToken(LToken);
  Result := True;
  while not LToken.IsText('}') do
  begin
    if LToken.IsText('windowDef') then
      ParseWindowDef(ASource, ARebuild, False)
    else if LToken.IsText('animationDef') then
      ParseWindowDef(ASource, ARebuild, True)
    else if LToken.IsText('onNamedEvent') then
    begin
      ParseOnNamedEvent(ASource, Result);
      if not Result then
        Break;
    end
    else if LToken.IsText('onTime') then
    begin
      ParseOnTime(ASource, Result);
      if not Result then
        Break;
    end
    else if LToken.IsText('definefloat') or LToken.IsText('float') then
      ParseDefineFloat(ASource)
    else if LToken.IsText('definevec4') then
      ParseDefineVec4(ASource)
    else
    begin
      LWindow := nil;
      if Assigned(FCreator) then
        LWindow := FCreator(LToken.Text);
      if Assigned(LWindow) then
        ParseKeywordWindow(ASource, ARebuild, LWindow)
      else if ParseScriptEntry(LToken.Text, ASource) then
      begin
        // a script
      end
      else if ParseInternalVar(LToken.Text, ASource) then
      begin
        // a key that is not a register
      end
      else
        ParseRegEntry(LToken.Text, ASource);
    end;
    if not ASource.ReadToken(LToken) then
    begin
      ASource.Error('Unexpected end of file');
      Result := False;
      Break;
    end;
  end;
  if Result then
    EvalRegs(-1, True);
  SetupFromState;
  PostParse;
end;

procedure TGuiWindow.SetupFromState;
begin
  if FBorderSize <> 0 then
    FFlags := FFlags or WIN_BORDER;
  if Assigned(FRegList.FindReg('rotate')) or Assigned(FRegList.FindReg('shear')) then
    FFlags := FFlags or WIN_TRANSFORM;
  CalcClientRect(0, 0);
  if Assigned(FScripts[seAction]) then
  begin
    FCursor := GUI_CURSOR_HAND;
    FFlags := FFlags or WIN_CANFOCUS;
  end;
end;

procedure TGuiWindow.CalcClientRect(const AXOffset, AYOffset: Single);
var
  LRect: TGuiRectangle;
begin
  LRect := FRect.Value;
  FDrawRect := LRect;
  if (FFlags and WIN_INVERTRECT) <> 0 then
  begin
    FDrawRect.X := LRect.X - LRect.W;
    FDrawRect.Y := LRect.Y - LRect.H;
  end;
  if ((FFlags and (WIN_HCENTER or WIN_VCENTER)) <> 0) and Assigned(FParent) then
  begin
    // the offsets are absolute top left coordinates: the original position is ignored
    if (FFlags and WIN_HCENTER) <> 0 then
      FDrawRect.X := (FParent.FRect.Value.W - LRect.W) / 2
    else
      FDrawRect.Y := (FParent.FRect.Value.H - LRect.H) / 2;
  end;
  FDrawRect.X := FDrawRect.X + AXOffset;
  FDrawRect.Y := FDrawRect.Y + AYOffset;
  FClientRect := FDrawRect;
  if (LRect.H > 0.0) and (LRect.W > 0.0) then
  begin
    if ((FFlags and WIN_BORDER) <> 0) and (FBorderSize <> 0.0) then
    begin
      FClientRect.X := FClientRect.X + FBorderSize;
      FClientRect.Y := FClientRect.Y + FBorderSize;
      FClientRect.W := FClientRect.W - FBorderSize;
      FClientRect.H := FClientRect.H - FBorderSize;
    end;
    FTextRect := FClientRect;
    FTextRect.X := FTextRect.X + 2.0;
    FTextRect.W := FTextRect.W - 2.0;
    FTextRect.Y := FTextRect.Y + 2.0;
    FTextRect.H := FTextRect.H - 2.0;
    FTextRect.X := FTextRect.X + FTextAlignX;
    FTextRect.Y := FTextRect.Y + FTextAlignY;
  end;
  FOrigin.X := LRect.X + (LRect.W / 2);
  FOrigin.Y := LRect.Y + (LRect.H / 2);
end;

procedure TGuiWindow.CalcRects(const AX, AY: Single);
var
  LIndex: Integer;
begin
  CalcClientRect(0, 0);
  FDrawRect.Offset(AX, AY);
  FClientRect.Offset(AX, AY);
  FActualX := FDrawRect.X;
  FActualY := FDrawRect.Y;
  for LIndex := 0 to FDrawWindows.Count - 1 do
    if not FDrawWindows[LIndex].IsSimple then
      FDrawWindows[LIndex].Window.CalcRects(FClientRect.X + FXOffset, FClientRect.Y + FYOffset);
  FDrawRect.Offset(-AX, -AY);
  FClientRect.Offset(-AX, -AY);
end;

procedure TGuiWindow.FixupParms;
var
  LIndex: Integer;
  LEvent: TGuiScriptEvent;
  LOp: TGuiOp;
  LVariable: TGuiWinVar;
  LOwner: IGuiWindowNode;
  LNode: IGuiWindowNode;
begin
  for LIndex := 0 to FChildren.Count - 1 do
    FChildren[LIndex].FixupParms;
  LNode := Self;
  for LEvent := Low(TGuiScriptEvent) to High(TGuiScriptEvent) do
    if Assigned(FScripts[LEvent]) then
      FScripts[LEvent].FixupParms(LNode);
  for LIndex := 0 to FTimeLineEvents.Count - 1 do
    FTimeLineEvents[LIndex].Script.FixupParms(LNode);
  for LIndex := 0 to FNamedEvents.Count - 1 do
    FNamedEvents[LIndex].Script.FixupParms(LNode);
  for LIndex := 0 to FStore.OpCount - 1 do
  begin
    LOp := FStore.Ops[LIndex];
    if LOp.B = -2 then
    begin
      // a name the parse could not resolve
      LVariable := GetWinVarByName(LOp.PendingName, True, LOwner);
      LOp.PendingName := '';
      LOp.Variable := LVariable;
      LOp.B := -1;
      FStore.Ops[LIndex] := LOp;
    end;
  end;
  if (FFlags and WIN_DESKTOP) <> 0 then
    CalcRects(0, 0);
end;

function TGuiWindow.EvalRegs(const ATest: Integer; const AForce: Boolean): Single;
begin
  if (not AForce) and (ATest >= 0) and (ATest < GUI_MAX_EXPRESSION_REGISTERS) and
    (FContext.LastEvalWindow = Self) then
    Exit(FContext.EvalRegisters[ATest]);
  FContext.LastEvalWindow := Self;
  if FStore.RegisterCount > 0 then
  begin
    FRegList.SetToRegs(FContext.EvalRegisters);
    FEvaluator.Evaluate(FStore, FContext.Time, FContext.EvalRegisters, FName, FContext.SourceFile);
    FRegList.GetFromRegs(FContext.EvalRegisters);
  end;
  if (ATest >= 0) and (ATest < GUI_MAX_EXPRESSION_REGISTERS) then
    Result := FContext.EvalRegisters[ATest]
  else
    Result := 0.0;
end;

procedure TGuiWindow.AddCommand(const ACommand: AnsiString);
begin
  if FCommand <> '' then
    FCommand := FCommand + ' ; ' + ACommand
  else
    FCommand := ACommand;
end;

procedure TGuiWindow.AddTransition(const AVariable: TGuiWinVar; const AFrom, ATo: TIdVec4; const ATime: Integer;
  const AAccelTime, ADecelTime: Single);
var
  LTransition: TGuiTransition;
begin
  LTransition := TGuiTransition.Create(AVariable);
  LTransition.Interpolator.Init(FContext.Time, AAccelTime * ATime, ADecelTime * ATime, ATime, AFrom, ATo);
  FTransitions.Add(LTransition);
end;

procedure TGuiWindow.StartTransition;
begin
  FFlags := FFlags or WIN_INTRANSITION;
end;

procedure TGuiWindow.ResetCinematics;
var
  LMaterial: IGuiMaterial;
begin
  LMaterial := GetBackground;
  if Assigned(LMaterial) then
    LMaterial.ResetCinematicTime(FContext.Time);
end;

procedure TGuiWindow.ResetTime(const ATime: Integer);
var
  LIndex: Integer;
begin
  FTimeLine := FContext.Time - ATime;
  for LIndex := 0 to FTimeLineEvents.Count - 1 do
    if FTimeLineEvents[LIndex].Time >= ATime then
      FTimeLineEvents[LIndex].Pending := True;
  FNoTime.Value := False;
  LIndex := 0;
  while LIndex < FTransitions.Count do
  begin
    if FTransitions[LIndex].Interpolator.IsDone(FContext.Time) and Assigned(FTransitions[LIndex].Variable) then
      FTransitions.Delete(LIndex)
    else
      Inc(LIndex);
  end;
end;

function TGuiWindow.RunScriptList(const AList: TGuiScriptList): Boolean;
begin
  if not Assigned(AList) then
    Exit(False);
  AList.Execute(Self);
  Result := True;
end;

function TGuiWindow.RunScript(const AEvent: TGuiScriptEvent): Boolean;
begin
  Result := RunScriptList(FScripts[AEvent]);
end;

procedure TGuiWindow.UpdateWinVars;
var
  LIndex: Integer;
begin
  for LIndex := 0 to FUpdateVars.Count - 1 do
    FUpdateVars[LIndex].Update;
end;

procedure TGuiWindow.Transition;
var
  LIndex: Integer;
  LClear: Boolean;
  LTransition: TGuiTransition;
  LValue: TIdVec4;
begin
  LClear := True;
  for LIndex := 0 to FTransitions.Count - 1 do
  begin
    LTransition := FTransitions[LIndex];
    if LTransition.Interpolator.IsDone(FContext.Time) and Assigned(LTransition.Variable) then
      LValue := LTransition.Interpolator.EndValue
    else
    begin
      LClear := False;
      if not Assigned(LTransition.Variable) then
      begin
        Warning(Format('Invalid transitional data for window %s in gui %s', [string(FName),
          string(FContext.SourceFile)]));
        Continue;
      end;
      LValue := LTransition.Interpolator.GetCurrentValue(FContext.Time);
    end;
    if LTransition.Variable is TGuiWinVec4 then
      TGuiWinVec4(LTransition.Variable).Value := LValue
    else if LTransition.Variable is TGuiWinFloat then
      TGuiWinFloat(LTransition.Variable).Value := LValue.X
    else if LTransition.Variable is TGuiWinRectangle then
      TGuiWinRectangle(LTransition.Variable).Value := TGuiRectangle.FromVec4(LValue);
  end;
  if LClear then
  begin
    FTransitions.Clear;
    FFlags := FFlags and (not WIN_INTRANSITION);
  end;
end;

procedure TGuiWindow.Time;
var
  LIndex: Integer;
  LEvent: TGuiTimeLineEvent;
begin
  if FNoTime.Value then
    Exit;
  if FTimeLine = -1 then
    FTimeLine := FContext.Time;
  FCommand := '';
  for LIndex := 0 to FTimeLineEvents.Count - 1 do
  begin
    LEvent := FTimeLineEvents[LIndex];
    if LEvent.Pending and (FContext.Time - FTimeLine >= LEvent.Time) then
    begin
      LEvent.Pending := False;
      RunScriptList(LEvent.Script);
    end;
  end;
  if FContext.Active then
    FContext.PendingCommand := FContext.PendingCommand + FCommand;
end;

function TGuiWindow.RunTimeEvents(const ATime: Integer): Boolean;
var
  LIndex: Integer;
begin
  if ATime - FLastTimeRun < GUI_USERCMD_MSEC then
    Exit(False);
  FLastTimeRun := ATime;
  UpdateWinVars;
  if (FStore.RegisterCount > 0) and (FStore.OpCount > 0) then
    EvalRegs;
  if (FFlags and WIN_INTRANSITION) <> 0 then
    Transition;
  Time;
  RunScript(seFrame);
  for LIndex := 0 to FChildren.Count - 1 do
    FChildren[LIndex].RunTimeEvents(ATime);
  Result := True;
end;

procedure TGuiWindow.RunNamedEvent(const AEventName: AnsiString);
var
  LIndex: Integer;
begin
  for LIndex := 0 to FNamedEvents.Count - 1 do
    if TIdStrings.Icmp(FNamedEvents[LIndex].Name, AEventName) = 0 then
    begin
      UpdateWinVars;
      if (FStore.RegisterCount > 0) and (FStore.OpCount > 0) then
        EvalRegs(-1, True);
      RunScriptList(FNamedEvents[LIndex].Script);
      Break;
    end;
  for LIndex := 0 to FChildren.Count - 1 do
    FChildren[LIndex].RunNamedEvent(AEventName);
end;

procedure TGuiWindow.Activate(const AActivate: Boolean; var AAct: AnsiString);
var
  LIndex: Integer;
begin
  UpdateWinVars;
  if AActivate then
    RunScript(seActivate)
  else
    RunScript(seDeactivate);
  for LIndex := 0 to FChildren.Count - 1 do
    FChildren[LIndex].Activate(AActivate, AAct);
  if AAct <> '' then
    AAct := AAct + ' ; ';
end;

procedure TGuiWindow.Trigger;
var
  LIndex: Integer;
begin
  RunScript(seTrigger);
  for LIndex := 0 to FChildren.Count - 1 do
    FChildren[LIndex].Trigger;
  StateChanged(True);
end;

procedure TGuiWindow.StateChanged(const ARedraw: Boolean);
var
  LIndex: Integer;
begin
  UpdateWinVars;
  if (FStore.RegisterCount > 0) and (FStore.OpCount > 0) then
    EvalRegs;
  for LIndex := 0 to FDrawWindows.Count - 1 do
    if not FDrawWindows[LIndex].IsSimple then
      FDrawWindows[LIndex].Window.StateChanged(ARedraw)
    else if ARedraw then
      FDrawWindows[LIndex].Window.UpdateBackgroundCinematic;
  if ARedraw then
  begin
    if (FFlags and WIN_DESKTOP) <> 0 then
      Redraw(0.0, 0.0);
    UpdateBackgroundCinematic;
  end;
end;

procedure TGuiWindow.UpdateBackgroundCinematic;
var
  LMaterial: IGuiMaterial;
begin
  LMaterial := GetBackground;
  if Assigned(LMaterial) and (LMaterial.GetCinematicLength <> 0) then
    LMaterial.UpdateCinematic(FContext.Time);
end;

procedure TGuiWindow.SetBackgroundMaterial(const AMaterial: IGuiMaterial);
begin
  FDirectBackground := AMaterial;
end;

function TGuiWindow.GetBackground: IGuiMaterial;
begin
  if (FBackgroundName.AsText = '') and Assigned(FDirectBackground) then
    Exit(FDirectBackground);
  if (not Assigned(FContext.Materials)) or (FBackgroundName.AsText = '') then
    Exit(nil);
  if (not Assigned(FBackground)) or (FBackgroundFor <> FBackgroundName.AsText) then
  begin
    FBackgroundFor := FBackgroundName.AsText;
    FBackground := FContext.Materials.FindMaterial(FBackgroundFor);
    if not FBackground.IsDefaulted then
      FBackground.SetGuiSort;
  end;
  Result := FBackground;
end;

procedure TGuiWindow.OffsetRects(const AX, AY: Single);
begin
  FDrawRect.Offset(AX, AY);
  FClientRect.Offset(AX, AY);
  FTextRect.Offset(AX, AY);
end;

procedure TGuiWindow.Redraw(const AX, AY: Single);
begin
  TGuiWindowPainter.Redraw(Self, AX, AY);
end;

procedure TGuiWindow.Draw(const ATime: Integer; const AX, AY: Single);
begin
  TGuiWindowPainter.DrawText(Self);
end;

procedure TGuiWindow.DrawBackground(const ARect: TGuiRectangle);
begin
  TGuiWindowPainter.DrawBackground(Self, ARect);
end;

function TGuiWindow.Interactive: Boolean;
var
  LIndex: Integer;
begin
  if Assigned(FScripts[seAction]) then
    Exit(True);
  for LIndex := 0 to FChildren.Count - 1 do
    if FChildren[LIndex].Interactive then
      Exit(True);
  Result := False;
end;

function TGuiWindow.ContainsStateVars: Boolean;
var
  LIndex: Integer;
begin
  if FUpdateVars.Count > 0 then
    Exit(True);
  for LIndex := 0 to FChildren.Count - 1 do
    if FChildren[LIndex].ContainsStateVars then
      Exit(True);
  Result := False;
end;

function TGuiWindow.NumTransitions: Integer;
var
  LIndex: Integer;
begin
  Result := FTransitions.Count;
  for LIndex := 0 to FChildren.Count - 1 do
    Inc(Result, FChildren[LIndex].NumTransitions);
end;

procedure TGuiWindow.ClientToScreen(var ARect: TGuiRectangle);
var
  LWindow: TGuiWindow;
  LX: Integer;
  LY: Integer;
begin
  LX := 0;
  LY := 0;
  LWindow := Self;
  while Assigned(LWindow) do
  begin
    // the sums are integers in the original
    LX := Trunc(LX + LWindow.FRect.Value.X);
    LY := Trunc(LY + LWindow.FRect.Value.Y);
    LWindow := LWindow.FParent;
  end;
  ARect.X := ARect.X + LX;
  ARect.Y := ARect.Y + LY;
end;

procedure TGuiWindow.ScreenToClient(var ARect: TGuiRectangle);
var
  LWindow: TGuiWindow;
  LX: Integer;
  LY: Integer;
begin
  LX := 0;
  LY := 0;
  LWindow := Self;
  while Assigned(LWindow) do
  begin
    LX := Trunc(LX + LWindow.FRect.Value.X);
    LY := Trunc(LY + LWindow.FRect.Value.Y);
    LWindow := LWindow.FParent;
  end;
  ARect.X := ARect.X - LX;
  ARect.Y := ARect.Y - LY;
end;

const
  // the variables a transition can move, in the order of GetWinVarOffset
  TRANSITION_KINDS = 7;

class procedure TGuiWindow.WriteVar(const AWriter: TGuiSaveWriter; const AVariable: TGuiWinVar);
begin
  AWriter.WriteBool(AVariable.Eval);
  if AVariable is TGuiWinStr then
    AWriter.WriteString(TGuiWinStr(AVariable).Value)
  else if AVariable is TGuiWinBool then
    AWriter.WriteBool(TGuiWinBool(AVariable).Value)
  else if AVariable is TGuiWinInt then
    AWriter.WriteInt(TGuiWinInt(AVariable).Value)
  else if AVariable is TGuiWinFloat then
    AWriter.WriteFloat(TGuiWinFloat(AVariable).Value)
  else if AVariable is TGuiWinVec2 then
  begin
    AWriter.WriteFloat(TGuiWinVec2(AVariable).Value.X);
    AWriter.WriteFloat(TGuiWinVec2(AVariable).Value.Y);
  end
  else if AVariable is TGuiWinVec3 then
  begin
    AWriter.WriteFloat(TGuiWinVec3(AVariable).Value.X);
    AWriter.WriteFloat(TGuiWinVec3(AVariable).Value.Y);
    AWriter.WriteFloat(TGuiWinVec3(AVariable).Value.Z);
  end
  else if AVariable is TGuiWinVec4 then
  begin
    AWriter.WriteFloat(TGuiWinVec4(AVariable).Value.X);
    AWriter.WriteFloat(TGuiWinVec4(AVariable).Value.Y);
    AWriter.WriteFloat(TGuiWinVec4(AVariable).Value.Z);
    AWriter.WriteFloat(TGuiWinVec4(AVariable).Value.W);
  end
  else if AVariable is TGuiWinRectangle then
  begin
    AWriter.WriteFloat(TGuiWinRectangle(AVariable).Value.X);
    AWriter.WriteFloat(TGuiWinRectangle(AVariable).Value.Y);
    AWriter.WriteFloat(TGuiWinRectangle(AVariable).Value.W);
    AWriter.WriteFloat(TGuiWinRectangle(AVariable).Value.H);
  end;
end;

class procedure TGuiWindow.ReadVar(const AReader: TGuiSaveReader; const AVariable: TGuiWinVar);
var
  LVec4: TIdVec4;
  LVec3: TIdVec3;
  LVec2: TIdVec2;
  LRect: TGuiRectangle;
  LDict: TIdDict;
  LName: AnsiString;
  LHadKey: Boolean;
  LOldValue: AnsiString;
begin
  // idWinVar::ReadFromSaveGame reads the data of the variable only: a variable bound to the state (gui::name) must
  // not write the dictionary, which the gui read before its windows (the value of the window may be older)
  LDict := AVariable.BoundDict;
  LName := AVariable.GetName;
  LHadKey := False;
  if Assigned(LDict) and (LName <> '') then
    LHadKey := LDict.GetString(LName, '', LOldValue);
  try
    ReadVarData(AReader, AVariable);
  finally
    if Assigned(LDict) and (LName <> '') then
      if LHadKey then
        LDict.SetValue(LName, LOldValue)
      else
        LDict.Delete(LName);
  end;
end;

class procedure TGuiWindow.ReadVarData(const AReader: TGuiSaveReader; const AVariable: TGuiWinVar);
var
  LVec4: TIdVec4;
  LVec3: TIdVec3;
  LVec2: TIdVec2;
  LRect: TGuiRectangle;
begin
  AVariable.Eval := AReader.ReadBool;
  if AVariable is TGuiWinStr then
    TGuiWinStr(AVariable).Value := AReader.ReadString
  else if AVariable is TGuiWinBool then
    TGuiWinBool(AVariable).Value := AReader.ReadBool
  else if AVariable is TGuiWinInt then
    TGuiWinInt(AVariable).Value := AReader.ReadInt
  else if AVariable is TGuiWinFloat then
    TGuiWinFloat(AVariable).Value := AReader.ReadFloat
  else if AVariable is TGuiWinVec2 then
  begin
    LVec2.X := AReader.ReadFloat;
    LVec2.Y := AReader.ReadFloat;
    TGuiWinVec2(AVariable).Value := LVec2;
  end
  else if AVariable is TGuiWinVec3 then
  begin
    LVec3.X := AReader.ReadFloat;
    LVec3.Y := AReader.ReadFloat;
    LVec3.Z := AReader.ReadFloat;
    TGuiWinVec3(AVariable).Value := LVec3;
  end
  else if AVariable is TGuiWinVec4 then
  begin
    LVec4.X := AReader.ReadFloat;
    LVec4.Y := AReader.ReadFloat;
    LVec4.Z := AReader.ReadFloat;
    LVec4.W := AReader.ReadFloat;
    TGuiWinVec4(AVariable).Value := LVec4;
  end
  else if AVariable is TGuiWinRectangle then
  begin
    LRect.X := AReader.ReadFloat;
    LRect.Y := AReader.ReadFloat;
    LRect.W := AReader.ReadFloat;
    LRect.H := AReader.ReadFloat;
    TGuiWinRectangle(AVariable).Value := LRect;
  end;
end;

class procedure TGuiWindow.WriteRect(const AWriter: TGuiSaveWriter; const ARect: TGuiRectangle);
begin
  AWriter.WriteFloat(ARect.X);
  AWriter.WriteFloat(ARect.Y);
  AWriter.WriteFloat(ARect.W);
  AWriter.WriteFloat(ARect.H);
end;

class function TGuiWindow.ReadRect(const AReader: TGuiSaveReader): TGuiRectangle;
begin
  Result.X := AReader.ReadFloat;
  Result.Y := AReader.ReadFloat;
  Result.W := AReader.ReadFloat;
  Result.H := AReader.ReadFloat;
end;

function TGuiWindow.ChildIdOf(const AWindow: TGuiWindow): Integer;
begin
  if Assigned(AWindow) then
    Result := AWindow.FChildId
  else
    Result := -1;
end;

function TGuiWindow.ChildById(const AId: Integer): TGuiWindow;
var
  LIndex: Integer;
begin
  Result := nil;
  for LIndex := 0 to FChildren.Count - 1 do
    if FChildren[LIndex].FChildId = AId then
      Result := FChildren[LIndex];
end;

function TGuiWindow.VariableOfKind(const AKind: Integer): TGuiWinVar;
begin
  case AKind of
    0: Result := FRect;
    1: Result := FBackColor;
    2: Result := FMatColor;
    3: Result := FForeColor;
    4: Result := FBorderColor;
    5: Result := FTextScale;
    6: Result := FRotate;
  else
    Result := nil;
  end;
end;

// GetWinVarOffset: the window of the tree that has the variable of a transition and which one it is
function TGuiWindow.FindVariableOwner(const AVariable: TGuiWinVar; out AKind: Integer): TGuiWindow;
var
  LIndex, LKind: Integer;
begin
  for LKind := 0 to TRANSITION_KINDS - 1 do
    if VariableOfKind(LKind) = AVariable then
    begin
      AKind := LKind;
      Exit(Self);
    end;
  for LIndex := 0 to FDrawWindows.Count - 1 do
  begin
    Result := FDrawWindows[LIndex].Window.FindVariableOwner(AVariable, AKind);
    if Assigned(Result) then
      Exit;
  end;
  Result := nil;
  AKind := -1;
end;

procedure TGuiWindow.WriteTransition(const AWriter: TGuiSaveWriter; const ATransition: TGuiTransition);
var
  LOwner: TGuiWindow;
  LKind: Integer;
  LDesktop: TGuiWindow;
  LIsSimple: Boolean;
begin
  LDesktop := GetDesktopWindow;
  LOwner := LDesktop.FindVariableOwner(ATransition.Variable, LKind);
  if Assigned(LOwner) and (LKind >= 0) and Assigned(LDesktop.FindDrawWindow(LOwner.FName, LIsSimple)) then
  begin
    AWriter.WriteInt(LKind);
    AWriter.WriteString(LOwner.FName);
    ATransition.Interpolator.WriteToSaveGame(AWriter);
  end
  else
    AWriter.WriteInt(-1);
end;

procedure TGuiWindow.WriteToSaveGame(const AWriter: TGuiSaveWriter);
var
  LIndex: Integer;
begin
  AWriter.WriteString(FCommand);
  AWriter.WriteFloat(FActualX);
  AWriter.WriteFloat(FActualY);
  AWriter.WriteInt(FChildId);
  AWriter.WriteInt(Integer(FFlags));
  AWriter.WriteInt(FLastTimeRun);
  WriteRect(AWriter, FDrawRect);
  WriteRect(AWriter, FClientRect);
  AWriter.WriteFloat(FOrigin.X);
  AWriter.WriteFloat(FOrigin.Y);
  AWriter.WriteInt(FFontNum);
  AWriter.WriteInt(FTimeLine);
  AWriter.WriteFloat(FXOffset);
  AWriter.WriteFloat(FYOffset);
  AWriter.WriteInt(FCursor);
  AWriter.WriteFloat(FForceAspectWidth);
  AWriter.WriteFloat(FForceAspectHeight);
  AWriter.WriteFloat(FMatScaleX);
  AWriter.WriteFloat(FMatScaleY);
  AWriter.WriteFloat(FBorderSize);
  AWriter.WriteInt(FTextAlign);
  AWriter.WriteFloat(FTextAlignX);
  AWriter.WriteFloat(FTextAlignY);
  AWriter.WriteInt(FTextShadow);
  AWriter.WriteFloat(FShear.X);
  AWriter.WriteFloat(FShear.Y);
  AWriter.WriteString(FName);
  AWriter.WriteString(FComment);
  WriteVar(AWriter, FNoTime);
  WriteVar(AWriter, FVisible);
  WriteVar(AWriter, FRect);
  WriteVar(AWriter, FBackColor);
  WriteVar(AWriter, FMatColor);
  WriteVar(AWriter, FForeColor);
  WriteVar(AWriter, FHoverColor);
  WriteVar(AWriter, FBorderColor);
  WriteVar(AWriter, FTextScale);
  WriteVar(AWriter, FNoEvents);
  WriteVar(AWriter, FRotate);
  WriteVar(AWriter, FText);
  WriteVar(AWriter, FBackgroundName);
  WriteVar(AWriter, FHideCursor);
  for LIndex := 0 to FDefinedVars.Count - 1 do
    WriteVar(AWriter, FDefinedVars[LIndex]);
  WriteRect(AWriter, FTextRect);
  AWriter.WriteInt(ChildIdOf(FFocusedChild));
  AWriter.WriteInt(ChildIdOf(FCaptureChild));
  AWriter.WriteInt(ChildIdOf(FOverChild));
  for LIndex := 0 to FTimeLineEvents.Count - 1 do
  begin
    AWriter.WriteBool(FTimeLineEvents[LIndex].Pending);
    AWriter.WriteInt(FTimeLineEvents[LIndex].Time);
  end;
  AWriter.WriteInt(FTransitions.Count);
  for LIndex := 0 to FTransitions.Count - 1 do
    WriteTransition(AWriter, FTransitions[LIndex]);
  AWriter.WriteInt(FRegList.Count);
  for LIndex := 0 to FRegList.Count - 1 do
    AWriter.WriteBool(FRegList[LIndex].Enabled);
  for LIndex := 0 to FDrawWindows.Count - 1 do
    FDrawWindows[LIndex].Window.WriteToSaveGame(AWriter);
end;

procedure TGuiWindow.ReadFromSaveGame(const AReader: TGuiSaveReader);
var
  LIndex, LCount, LKind: Integer;
  LPending: TGuiPendingTransition;
  LRegCount: Integer;
begin
  FTransitions.Clear;
  for LIndex := 0 to FPendingTransitions.Count - 1 do
    FPendingTransitions[LIndex].Interpolator.Free;
  FPendingTransitions.Clear;
  FCommand := AReader.ReadString;
  FActualX := AReader.ReadFloat;
  FActualY := AReader.ReadFloat;
  FChildId := AReader.ReadInt;
  FFlags := Cardinal(AReader.ReadInt);
  FLastTimeRun := AReader.ReadInt;
  FDrawRect := ReadRect(AReader);
  FClientRect := ReadRect(AReader);
  FOrigin.X := AReader.ReadFloat;
  FOrigin.Y := AReader.ReadFloat;
  FFontNum := AReader.ReadInt;
  FTimeLine := AReader.ReadInt;
  FXOffset := AReader.ReadFloat;
  FYOffset := AReader.ReadFloat;
  FCursor := AReader.ReadInt;
  FForceAspectWidth := AReader.ReadFloat;
  FForceAspectHeight := AReader.ReadFloat;
  FMatScaleX := AReader.ReadFloat;
  FMatScaleY := AReader.ReadFloat;
  FBorderSize := AReader.ReadFloat;
  FTextAlign := AReader.ReadInt;
  FTextAlignX := AReader.ReadFloat;
  FTextAlignY := AReader.ReadFloat;
  FTextShadow := AReader.ReadInt;
  FShear.X := AReader.ReadFloat;
  FShear.Y := AReader.ReadFloat;
  FName := AReader.ReadString;
  FComment := AReader.ReadString;
  ReadVar(AReader, FNoTime);
  ReadVar(AReader, FVisible);
  ReadVar(AReader, FRect);
  ReadVar(AReader, FBackColor);
  ReadVar(AReader, FMatColor);
  ReadVar(AReader, FForeColor);
  ReadVar(AReader, FHoverColor);
  ReadVar(AReader, FBorderColor);
  ReadVar(AReader, FTextScale);
  ReadVar(AReader, FNoEvents);
  ReadVar(AReader, FRotate);
  ReadVar(AReader, FText);
  ReadVar(AReader, FBackgroundName);
  ReadVar(AReader, FHideCursor);
  for LIndex := 0 to FDefinedVars.Count - 1 do
    ReadVar(AReader, FDefinedVars[LIndex]);
  FTextRect := ReadRect(AReader);
  FFocusedChild := ChildById(AReader.ReadInt);
  FCaptureChild := ChildById(AReader.ReadInt);
  FOverChild := ChildById(AReader.ReadInt);
  for LIndex := 0 to FTimeLineEvents.Count - 1 do
  begin
    FTimeLineEvents[LIndex].Pending := AReader.ReadBool;
    FTimeLineEvents[LIndex].Time := AReader.ReadInt;
  end;
  LCount := AReader.ReadInt;
  if (LCount < 0) or (LCount > 100000) then
    raise EGuiSaveException.CreateFmt(SSaveTransitions, [LCount]);
  for LIndex := 0 to LCount - 1 do
  begin
    LKind := AReader.ReadInt;
    if LKind <> -1 then
    begin
      if (LKind < 0) or (LKind >= TRANSITION_KINDS) then
        raise EGuiSaveException.CreateFmt(SSaveTransitionKind, [LKind]);
      LPending.Kind := LKind;
      LPending.WindowName := AReader.ReadString;
      LPending.Interpolator := TGuiInterpolator.Create;
      LPending.Interpolator.ReadFromSaveGame(AReader);
      if LPending.WindowName <> '' then
        FPendingTransitions.Add(LPending)
      else
        LPending.Interpolator.Free;
    end;
  end;
  LRegCount := AReader.ReadInt;
  if LRegCount <> FRegList.Count then
    raise EGuiSaveException.CreateFmt(SSaveRegisters, [LRegCount, FRegList.Count]);
  for LIndex := 0 to LRegCount - 1 do
    FRegList[LIndex].Enabled := AReader.ReadBool;
  for LIndex := 0 to FDrawWindows.Count - 1 do
    FDrawWindows[LIndex].Window.ReadFromSaveGame(AReader);
  if (FFlags and WIN_DESKTOP) <> 0 then
    FixupTransitions;
end;

procedure TGuiWindow.FixupTransitions;
var
  LIndex: Integer;
  LOwner: TGuiWindow;
  LIsSimple: Boolean;
  LVariable: TGuiWinVar;
  LTransition: TGuiTransition;
begin
  for LIndex := 0 to FPendingTransitions.Count - 1 do
  begin
    LOwner := GetDesktopWindow.FindDrawWindow(FPendingTransitions[LIndex].WindowName, LIsSimple);
    LVariable := nil;
    if Assigned(LOwner) then
      LVariable := LOwner.VariableOfKind(FPendingTransitions[LIndex].Kind);
    if Assigned(LVariable) then
    begin
      LTransition := TGuiTransition.Create(LVariable);
      LTransition.Interpolator.Assign(FPendingTransitions[LIndex].Interpolator);
      FTransitions.Add(LTransition);
    end;
    FPendingTransitions[LIndex].Interpolator.Free;
  end;
  FPendingTransitions.Clear;
  for LIndex := 0 to FChildren.Count - 1 do
    FChildren[LIndex].FixupTransitions;
end;

end.