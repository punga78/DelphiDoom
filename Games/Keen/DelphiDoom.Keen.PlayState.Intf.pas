{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - the contracts                                    }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.PlayState.Intf;

{$I DelphiDoom.Keen.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.Keen.Types, DelphiDoom.Keen.InputTypes,
  DelphiDoom.Keen.GameTypes, DelphiDoom.Keen.StateTypes;

type
  /// <summary>What the actors read and change of the play of the level (c, button0held, playstate, gamestate, GivePoints of kd_play.c)</summary>
  IKeenPlayState = interface
    /// <summary>Returns the current control state.</summary>
    ['{2B7D54E1-86A3-4C09-9E5F-D13A70C8B462}']
    function GetControl: TKeenControlInfo;
    /// <summary>Sets the current control state.</summary>
    procedure SetControl(const AValue: TKeenControlInfo);
    /// <summary>Tells whether button 0 is being held.</summary>
    function GetButton0Held: Boolean;
    /// <summary>Sets whether button 0 is being held.</summary>
    procedure SetButton0Held(AValue: Boolean);
    /// <summary>Tells whether button 1 is being held.</summary>
    function GetButton1Held: Boolean;
    /// <summary>Sets whether button 1 is being held.</summary>
    procedure SetButton1Held(AValue: Boolean);
    /// <summary>Returns the exit state of the play loop.</summary>
    function GetPlayState: TKeenExit;
    /// <summary>Sets the exit state of the play loop.</summary>
    procedure SetPlayState(AValue: TKeenExit);
    /// <summary>Returns the game state.</summary>
    function GetGameState: PKeenGameState;
    /// <summary>Returns the number of the current map.</summary>
    function GetMapOn: Integer;
    /// <summary>Sets the number of the current map.</summary>
    procedure SetMapOn(AValue: Integer);
    /// <summary>GivePoints: an extra life at 20000, 40000, 80000...</summary>
    procedure GivePoints(APoints: Integer);
    /// <summary>Current control state.</summary>
    property Control: TKeenControlInfo read GetControl write SetControl;
    /// <summary>Whether button 0 is being held.</summary>
    property Button0Held: Boolean read GetButton0Held write SetButton0Held;
    /// <summary>Whether button 1 is being held.</summary>
    property Button1Held: Boolean read GetButton1Held write SetButton1Held;
    /// <summary>Exit state of the play loop.</summary>
    property PlayState: TKeenExit read GetPlayState write SetPlayState;
    /// <summary>Game state.</summary>
    property GameState: PKeenGameState read GetGameState;
    /// <summary>mapon of id_ca.c: the map that is loaded (gamestate.mapon is the one to go to next)</summary>
    property MapOn: Integer read GetMapOn write SetMapOn;
  end;

implementation

end.
