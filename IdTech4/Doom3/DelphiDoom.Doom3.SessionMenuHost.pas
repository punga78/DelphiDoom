{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - what the menus of the session ask of  }
{  the engine                                                                  }
{                                                                              }
{  Port of Doom 3 (id Software): the part of game\Game_local.cpp               }
{  (idGameLocal::HandleESC) and game\Player.cpp (idPlayer::HandleESC) that     }
{  the escape key of a single player game runs, and of framework\Session.cpp   }
{  StartNewGame of a single player game (the user info and the server info     }
{  are not ported); SaveGame and LoadGame go to the session.                   }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.SessionMenuHost;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.D3Host.Session, DelphiDoom.D3Host.Lifecycle, DelphiDoom.D3Host.SessionMenu.Intf,
  DelphiDoom.D3Game.Local, DelphiDoom.Doom3.SessionGuis;

type
  /// <summary>The game that is loaded, nil when there is none</summary>
  TD3LoadedGame = reference to function: TD3GameLocal;

  /// <summary>
  ///   <c>ID3SessionMenuHost</c> of the program: the session (map state and new game), the life cycle (quit), the game
  ///   (escape skips a cinematic) and the dictionary of the guis. Session, life cycle and guis are not owned
  /// </summary>
  TD3SessionMenuHost = class(TInterfacedObject, ID3SessionMenuHost)
  strict private
    FSession: TD3Session;
    FLifecycle: TD3Lifecycle;
    FGuis: TD3SessionGuis;
    FGame: TD3LoadedGame;
  public
    /// <summary>EArgumentNilException when the session, the life cycle, the guis or the game are nil</summary>
    constructor Create(const ASession: TD3Session; const ALifecycle: TD3Lifecycle; const AGuis: TD3SessionGuis;
      const AGame: TD3LoadedGame);
    /// <summary>The session is in game</summary>
    function IsMapSpawned: Boolean;
    /// <summary>The map command of the session on <c>maps/name</c> (the extension is stripped)</summary>
    procedure StartNewGame(const AMapName: AnsiString);
    /// <summary>The restart of the restart menu: <c>TD3Session.RestartMap</c></summary>
    procedure RestartMap;
    /// <summary>common->Quit: the life cycle shuts down and the program leaves (ED3ProgramExit)</summary>
    procedure Quit;
    /// <summary>idGameLocal::HandleESC: a cinematic of the local player is skipped (ESC_IGNORE), otherwise the menu</summary>
    function HandleEscape: TD3EscapeReply;
    /// <summary>The dictionary of the guis</summary>
    function LanguageString(const AId: AnsiString): AnsiString;
    /// <summary>The save of the menus: <c>TD3Session.SaveGame</c></summary>
    function SaveGame(const ASaveName: AnsiString): Boolean;
    /// <summary>The load of the menus: <c>TD3Session.LoadGame</c></summary>
    function LoadGame(const ASaveName: AnsiString): Boolean;
  end;

implementation

uses
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Player;

const
  SMapFolder = 'maps/';

constructor TD3SessionMenuHost.Create(const ASession: TD3Session; const ALifecycle: TD3Lifecycle;
  const AGuis: TD3SessionGuis; const AGame: TD3LoadedGame);
begin
  inherited Create;
  if not Assigned(ASession) then
    raise EArgumentNilException.Create('ASession');
  if not Assigned(ALifecycle) then
    raise EArgumentNilException.Create('ALifecycle');
  if not Assigned(AGuis) then
    raise EArgumentNilException.Create('AGuis');
  if not Assigned(AGame) then
    raise EArgumentNilException.Create('AGame');
  FSession := ASession;
  FLifecycle := ALifecycle;
  FGuis := AGuis;
  FGame := AGame;
end;

function TD3SessionMenuHost.IsMapSpawned: Boolean;
begin
  Result := FSession.Status = TD3SessionState.ssInGame;
end;

procedure TD3SessionMenuHost.StartNewGame(const AMapName: AnsiString);
begin
  // ExecuteMapChange: "maps/" + si_map, idStr::StripFileExtension
  FSession.Map(AnsiString(SMapFolder + ChangeFileExt(string(AMapName), '')));
end;

procedure TD3SessionMenuHost.RestartMap;
begin
  FSession.RestartMap;
end;

procedure TD3SessionMenuHost.Quit;
begin
  FLifecycle.Quit;
end;

function TD3SessionMenuHost.HandleEscape: TD3EscapeReply;
var
  LGame: TD3GameLocal;
  LPlayer: TD3Entity;
begin
  Result := erMain;
  LGame := FGame();
  if not Assigned(LGame) then
    Exit;
  LPlayer := LGame.GetLocalPlayer;
  if not Assigned(LPlayer) then
    Exit;
  // idPlayer::HandleESC: in a cinematic the escape skips it, else an open PDA closes
  if LGame.IsInCinematic then
  begin
    if LGame.SkipCinematic then
      Result := erIgnore;
  end
  else if (LPlayer is TD3Player) and TD3Player(LPlayer).HandlePdaEscape then
    Result := erIgnore;
end;

function TD3SessionMenuHost.LanguageString(const AId: AnsiString): AnsiString;
begin
  Result := FGuis.LanguageString(AId);
end;

function TD3SessionMenuHost.SaveGame(const ASaveName: AnsiString): Boolean;
begin
  Result := FSession.SaveGame(ASaveName);
end;

function TD3SessionMenuHost.LoadGame(const ASaveName: AnsiString): Boolean;
begin
  Result := FSession.LoadGame(ASaveName);
end;

end.
