{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the console command notarget              }
{                                                                              }
{  Port of Doom 3 (id Software): game\gamesys\SysCmds.cpp (Cmd_Notarget_f,     }
{  with the part of idGameLocal::CheatsOk() that it reaches).                  }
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
unit DelphiDoom.D3Game.SysCmds.Notarget;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Text.CmdArgs, DelphiDoom.D3Game.Entity;

type
  /// <summary>
  ///   Cmd_Notarget_f: <c>notarget</c> switches fl.notarget of the local player (the monsters do not attack it on
  ///   sight, the flashlight does not wake them) and prints <c>notarget ON</c> or <c>notarget OFF</c>
  /// </summary>
  TD3NotargetCommand = class sealed
  public
    /// <summary>The name of the command</summary>
    const CommandName = 'notarget';
    /// <summary>The text of the help of the command</summary>
    const CommandDescription = 'disables the player as a target';
    /// <summary>
    ///   Runs the command on that game; nothing before the local player is spawned, nor in multiplayer, nor when the
    ///   player is dead (CheatsOk)
    /// </summary>
    class procedure Execute(const AGame: ID3EntityGame; const AArgs: TIdCmdArgs); static;
  end;

implementation

const
  SNotargetOn = 'notarget ON' + #10;
  SNotargetOff = 'notarget OFF' + #10;
  SNotInMultiplayer = 'Not allowed in multiplayer.' + #10;
  SMustBeAlive = 'You must be alive to use this command.' + #10;

class procedure TD3NotargetCommand.Execute(const AGame: ID3EntityGame; const AArgs: TIdCmdArgs);
var
  LPlayer: TD3Entity;
begin
  if not Assigned(AGame) then
    Exit;
  LPlayer := AGame.GetLocalPlayer;
  if not Assigned(LPlayer) then
    Exit;
  // CheatsOk: net_allowCheats and developer are not ported
  if AGame.IsMultiplayer then
  begin
    AGame.Printf(SNotInMultiplayer);
    Exit;
  end;
  if LPlayer.Health <= 0 then
  begin
    AGame.Printf(SMustBeAlive);
    Exit;
  end;
  LPlayer.NoTarget := not LPlayer.NoTarget;
  if LPlayer.NoTarget then
    AGame.Printf(SNotargetOn)
  else
    AGame.Printf(SNotargetOff);
end;

end.
