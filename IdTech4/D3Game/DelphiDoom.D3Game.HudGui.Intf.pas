{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the gui of the hud of the player          }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.HudGui.Intf;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>
  ///   The part of idUserInterface that idPlayer uses on its hud, its cursor and the gui of an entity it looks at
  ///   (focusUI): the state dictionary, the named events, the activation, the events of the mouse and the drawing.
  ///   The game never sees the windows of the gui
  /// </summary>
  ID3HudGui = interface
    ['{B7C2E4A9-1F53-4D86-9E0B-6A2D8C31F475}']
    /// <summary>idUserInterface::SetStateString</summary>
    procedure SetStateString(const AName, AValue: AnsiString);
    /// <summary>idUserInterface::SetStateInt</summary>
    procedure SetStateInt(const AName: AnsiString; const AValue: Integer);
    /// <summary>idUserInterface::SetStateBool</summary>
    procedure SetStateBool(const AName: AnsiString; const AValue: Boolean);
    /// <summary>idUserInterface::SetStateFloat</summary>
    procedure SetStateFloat(const AName: AnsiString; const AValue: Single);
    /// <summary>idUserInterface::State().GetString: the value of a key of the state, empty without it</summary>
    function GetStateString(const AName: AnsiString): AnsiString;
    /// <summary>idUserInterface::HandleNamedEvent</summary>
    procedure HandleNamedEvent(const AEventName: AnsiString);
    /// <summary>idUserInterface::StateChanged( time ) (no redraw)</summary>
    procedure StateChanged(const ATime: Integer);
    /// <summary>idUserInterface::Activate: the commands the windows left for the game (empty for none)</summary>
    function Activate(const AActivate: Boolean; const ATime: Integer): AnsiString;
    /// <summary>idUserInterface::IsInteractive: the gui wants the mouse (the player can focus it)</summary>
    function IsInteractive: Boolean;
    /// <summary>
    ///   idUserInterface::HandleEvent of a sysEvent_t (<c>AEventType</c> SE_KEY 1 with a key and whether it went down,
    ///   SE_MOUSE 3 with the movement in x and y) at that time: the commands of the windows for the game (empty for
    ///   none); <c>AUpdateVisuals</c> tells that the windows changed what the entity shows
    /// </summary>
    function HandleEvent(const AEventType, AValue, AValue2, ATime: Integer; out AUpdateVisuals: Boolean): AnsiString;
    /// <summary>idUserInterface::Trigger: the onTrigger scripts of the windows at that time</summary>
    procedure Trigger(const ATime: Integer);
    /// <summary>idUserInterface::Redraw: the windows drawn at that time</summary>
    procedure Redraw(const ATime: Integer);
    /// <summary>
    ///   idUserInterface::WriteToSaveGame: the state dictionary, the flags, the time, the cursor and the windows of the
    ///   gui as a block of bytes that only <c>RestoreState</c> of a gui of the same file reads
    /// </summary>
    function SaveState: TBytes;
    /// <summary>
    ///   idUserInterface::ReadFromSaveGame of a block of <c>SaveState</c>: false when the block does not fit the gui
    ///   (it ends early, a count or a length is wrong), as the original answers when the ui failed to read
    /// </summary>
    function RestoreState(const AData: TBytes): Boolean;
  end;

implementation

end.
