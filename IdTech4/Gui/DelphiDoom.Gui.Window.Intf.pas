{******************************************************************************}
{                                                                              }
{  DelphiDoom: gui library - the interfaces of the windows of Doom 3           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Gui.Window.Intf;

interface

uses
  DelphiDoom.IdLib.Math.Vec4, DelphiDoom.Gui.Rectangle, DelphiDoom.Gui.WinVar.Base;

type
  IGuiGameHost = interface;

  /// <summary>
  ///   A window as the scripts, the expressions and the other windows see it. The implementations are not
  ///   reference counted: the parent window (or the user interface, for the desktop) owns and frees them.
  /// </summary>
  IGuiWindowNode = interface
    ['{7A2E91C4-35D8-4B6F-A0E1-2C9D4F8B6E11}']
    /// <summary>The name given in <c>windowDef name</c>; empty for a window that has none.</summary>
    function GetName: AnsiString;
    /// <summary>
    ///   The name of the .gui file the window was read from (the one of the whole gui), used in warnings.
    /// </summary>
    function GetSourceFile: AnsiString;
    /// <summary>The window that contains this one; nil for the desktop.</summary>
    function GetParent: IGuiWindowNode;
    /// <summary>Turns on the bits of <c>AFlag</c> (<c>WIN_*</c> constants) in the flags of the window.</summary>
    procedure SetFlag(const AFlag: Cardinal);
    /// <summary>Turns off the bits of <c>AFlag</c> (<c>WIN_*</c> constants) in the flags of the window.</summary>
    procedure ClearFlag(const AFlag: Cardinal);
    /// <summary>
    ///   The console commands that the window has collected and not yet handed to the game, separated by " ;
    ///   "; empty if none.
    /// </summary>
    function GetCommand: AnsiString;
    /// <summary>Replaces the collected console commands of the window (an empty string clears them).</summary>
    procedure SetCommand(const AValue: AnsiString);
    /// <summary>AddCommand: appends to the command text, separated by " ; "</summary>
    procedure AddCommand(const ACommand: AnsiString);
    /// <summary>
    ///   True if the window has at least one operation in its expression store, so its registers can change
    ///   over time.
    /// </summary>
    function HasOps: Boolean;
    /// <summary>
    ///   Evaluates the registers of the window at the time of the gui and gives one of them. A repeated call
    ///   for the same window returns the cached registers unless forced.
    /// </summary>
    /// <param name="ATest">The register to return; -1 (or out of range) evaluates only and returns 0.</param>
    /// <param name="AForce">True to evaluate even if this window was the last one evaluated.</param>
    function EvalRegs(const ATest: Integer = -1; const AForce: Boolean = False): Single;
    /// <summary>
    ///   GetWinVarByName; <c>AOwner</c> is the window that holds the variable (nil if it has no parent, or the
    ///   variable was not found)
    /// </summary>
    function GetWinVarByName(const AName: AnsiString; const AFixup: Boolean; out AOwner: IGuiWindowNode): TGuiWinVar;
    /// <summary>The "rect" variable of the window (a simple window answers to the same names as a window)</summary>
    function GetRectVar: TGuiWinVar;
    /// <summary>
    ///   Initialises a variable from a text: a name that starts with <c>gui::</c> binds it to the state
    ///   dictionary of the gui (and the window will update it), any other text is its value.
    /// </summary>
    procedure InitVar(const AVar: TGuiWinVar; const AName: AnsiString);
    /// <summary>
    ///   Gives the window ownership of a variable made by a script, so that it is freed with the window;
    ///   adding the same variable twice is ignored.
    /// </summary>
    procedure AddDefinedVar(const AVar: TGuiWinVar);
    /// <summary>The root window of the gui that this window belongs to (the window itself for the desktop).</summary>
    function GetDesktop: IGuiWindowNode;
    /// <summary>FindChildByName on this window; <c>AIsSimple</c> if it is a simple window (no scripts, no children)</summary>
    function FindChildByName(const AName: AnsiString; out AIsSimple: Boolean): IGuiWindowNode;
    /// <summary>
    ///   Gives the keyboard focus to a window, taking it from the window that had it; does nothing for nil or
    ///   for a window that cannot take the focus.
    /// </summary>
    procedure SetFocus(const AWindow: IGuiWindowNode);
    /// <summary>
    ///   Restarts the clock of the window so that its time reads <c>ATime</c> now: the timeline events from
    ///   <c>ATime</c> on become pending again, <c>notime</c> is cleared and the transitions that are done are
    ///   dropped.
    /// </summary>
    /// <param name="ATime">New time in milliseconds.</param>
    procedure ResetTime(const ATime: Integer);
    /// <summary>
    ///   Starts the video of the background material again from the current time of the gui; does nothing if
    ///   the window has no background.
    /// </summary>
    procedure ResetCinematics;
    /// <summary>
    ///   Starts an interpolation of a variable between two vec4 values.
    /// </summary>
    /// <param name="AVariable">A float, vec4 or rectangle variable that receives the values.</param>
    /// <param name="AFrom">Start value.</param>
    /// <param name="ATo">End value.</param>
    /// <param name="ATime">Duration in milliseconds.</param>
    /// <param name="AAccelTime">Fraction of the duration spent accelerating (0 to 1).</param>
    /// <param name="ADecelTime">Fraction of the duration spent decelerating (0 to 1).</param>
    procedure AddTransition(const AVariable: TGuiWinVar; const AFrom, ATo: TIdVec4; const ATime: Integer;
      const AAccelTime, ADecelTime: Single);
    /// <summary>
    ///   Marks the window as in transition (<c>WIN_INTRANSITION</c>) so that its transitions are advanced on
    ///   the next frames.
    /// </summary>
    procedure StartTransition;
    /// <summary>
    ///   Moves a rectangle from the coordinates of this window to those of the screen, adding the (truncated)
    ///   positions of this window and of all its parents.
    /// </summary>
    procedure ClientToScreen(var ARect: TGuiRectangle);
    /// <summary>
    ///   Moves a rectangle from screen coordinates to those of this window, the inverse of
    ///   <c>ClientToScreen</c>.
    /// </summary>
    procedure ScreenToClient(var ARect: TGuiRectangle);
    /// <summary>
    ///   Reports a problem of the gui file to the log of the context; ignored if the context has no log.
    /// </summary>
    procedure Warning(const AText: string);
    /// <summary>The game side of the scripts (nil if the gui has none)</summary>
    function GetGameHost: IGuiGameHost;
    /// <summary>
    ///   Looks a text up in the language table of the gui (the <c>#str_</c> ids); gives the text unchanged if
    ///   the gui has no language.
    /// </summary>
    function TranslateString(const AText: AnsiString): AnsiString;
  end;

  /// <summary>What the scripts ask of the game (<c>session->sw->PlayShaderDirectly</c>, <c>endGame</c>)</summary>
  IGuiGameHost = interface
    ['{7A2E91C4-35D8-4B6F-A0E1-2C9D4F8B6E12}']
    /// <summary>
    ///   Plays a sound shader on the local player, for the <c>localSound</c> script command.
    /// </summary>
    /// <param name="AName">The name of the sound shader.</param>
    procedure LocalSound(const AName: AnsiString);
    /// <summary>Script_EndGame: set g_nightmare and disconnect</summary>
    procedure EndGame;
    /// <summary>The background of a window starts its cinematic again at the time</summary>
    procedure ResetCinematic(const ABackground: AnsiString; const ATime: Integer);
  end;

  /// <summary><c>dc->FindFont</c>: the number of a font by name</summary>
  IGuiFontLookup = interface
    ['{7A2E91C4-35D8-4B6F-A0E1-2C9D4F8B6E13}']
    /// <summary>
    ///   Gives the number of a font by name, without distinction of case; the font is registered the first
    ///   time it is asked for.
    /// </summary>
    /// <returns>The number of the font, -1 if it cannot be loaded.</returns>
    function FindFont(const AName: AnsiString): Integer;
  end;

implementation

end.
