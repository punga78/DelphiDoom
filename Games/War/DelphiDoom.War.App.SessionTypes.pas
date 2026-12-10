{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - what a session of the program is made of          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.App.SessionTypes;

{$I DelphiDoom.War.inc}

interface

uses
  System.SysUtils, DelphiDoom.GameHost.Types, DelphiDoom.War.Ui.Intf;

type
  /// <summary>How a game starts: it decides everything that the frames that follow do</summary>
  TWarSessionStart = record
    /// <summary>Where the generator of random numbers of the game starts</summary>
    Seed: Cardinal;
    /// <summary>1 humans, 2 orcs: the mission of the campaign that the game goes to at once; 0 = from the title</summary>
    Race: Byte;
    Mission: Byte;
    /// <summary>The logo goes on to the introduction and not to the menu (the animations are the port's own)</summary>
    Introduction: Boolean;
  end;

  /// <summary>
  ///   The game as a session sees it: events in, frames out. The game of the scenes (TWarUiGame) is one; a fake is
  ///   another, in the tests
  /// </summary>
  // stile-ok: S05 unit di soli tipi condivisi della sessione
  IWarSessionGame = interface
    ['{5C7A2E90-D381-4B64-9F05-86A1E3B0C7D2}']
    /// <summary>An event of the window reaches the game as the adapter of the events makes it</summary>
    procedure Post(const AEvent: TGameHostEvent);
    /// <summary>One frame of the game and then the end of its input frame</summary>
    procedure RunFrame(ADelta: Single);
    /// <summary>
    ///   False makes the frames that follow go on without painting the picture (everything else happens, the buttons of
    ///   the interface too); True, the way a game starts, paints it again from the next frame
    /// </summary>
    procedure SetDrawing(AEnabled: Boolean);
    /// <summary>The game asked to end (the menu of the map, the window)</summary>
    function QuitRequested: Boolean;
    /// <summary>The settings of the game: the volumes and the switches the sound follows</summary>
    function Settings: IWarGameSettings;
    /// <summary>The picture of the last frame: RGBA, Width x Height</summary>
    function Pixels: TArray<Byte>;
    /// <summary>The width of the picture, in pixels</summary>
    function Width: Integer;
    /// <summary>The height of the picture, in pixels</summary>
    function Height: Integer;
  end;

  /// <summary>
  ///   Makes a game at its start. It is called when the session begins and every time a saved game is loaded, so it
  ///   makes a new generator of random numbers and new everything. The requests are the program's: they go to the
  ///   services of the game, which hands them to the Save and Load buttons of the menus
  /// </summary>
  TWarGameBuilder = reference to function(const AStart: TWarSessionStart;
    const ARequests: IWarSessionRequests): IWarSessionGame;

implementation

end.
