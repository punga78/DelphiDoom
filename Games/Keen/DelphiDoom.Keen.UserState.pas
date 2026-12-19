{******************************************************************************}
{                                                                              }
{  DelphiDoom: keen library - what the game and the control panel tell each     }
{  other                                                                        }
{  Port of Commander Keen in Keen Dreams (id Software), GPL v2 or later:        }
{  ingame, abortgame, loadedgame and restartgame of id_us.c                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Keen.UserState;

{$I DelphiDoom.Keen.inc}

interface

uses
  DelphiDoom.Keen.UserTypes, DelphiDoom.Keen.UserIntf, DelphiDoom.Keen.UserState.Intf;

type
  /// <summary>The four globals of the user manager that the game code reads and writes, as one object</summary>
  TKeenUserState = class(TInterfacedObject, IKeenUserState)
  strict private
    FInGame: Boolean;
    FAbortGame: Boolean;
    FLoadedGame: Boolean;
    FRestartGame: TKeenGameDiff;
  public
    /// <summary>Tells whether a game is in progress.</summary>
    function GetInGame: Boolean;
    /// <summary>Sets whether a game is in progress.</summary>
    procedure SetInGame(AValue: Boolean);
    /// <summary>Tells whether the game was aborted.</summary>
    function GetAbortGame: Boolean;
    /// <summary>Sets whether the game was aborted.</summary>
    procedure SetAbortGame(AValue: Boolean);
    /// <summary>Tells whether a saved game was loaded.</summary>
    function GetLoadedGame: Boolean;
    /// <summary>Sets whether a saved game was loaded.</summary>
    procedure SetLoadedGame(AValue: Boolean);
    /// <summary>Returns the difficulty requested to restart the game.</summary>
    function GetRestartGame: TKeenGameDiff;
    /// <summary>Sets the difficulty requested to restart the game.</summary>
    procedure SetRestartGame(AValue: TKeenGameDiff);
  end;

implementation

{ TKeenUserState }

function TKeenUserState.GetInGame: Boolean;
begin
  Result := FInGame;
end;

procedure TKeenUserState.SetInGame(AValue: Boolean);
begin
  FInGame := AValue;
end;

function TKeenUserState.GetAbortGame: Boolean;
begin
  Result := FAbortGame;
end;

procedure TKeenUserState.SetAbortGame(AValue: Boolean);
begin
  FAbortGame := AValue;
end;

function TKeenUserState.GetLoadedGame: Boolean;
begin
  Result := FLoadedGame;
end;

procedure TKeenUserState.SetLoadedGame(AValue: Boolean);
begin
  FLoadedGame := AValue;
end;

function TKeenUserState.GetRestartGame: TKeenGameDiff;
begin
  Result := FRestartGame;
end;

procedure TKeenUserState.SetRestartGame(AValue: TKeenGameDiff);
begin
  FRestartGame := AValue;
end;

end.
