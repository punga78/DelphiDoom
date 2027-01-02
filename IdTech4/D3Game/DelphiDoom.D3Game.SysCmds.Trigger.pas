{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the console command trigger               }
{                                                                              }
{  Port of Doom 3 (id Software): game\gamesys\SysCmds.cpp (Cmd_Trigger_f,      }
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
unit DelphiDoom.D3Game.SysCmds.Trigger;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Text.CmdArgs, DelphiDoom.D3Game.Entity;

type
  /// <summary>
  ///   Cmd_Trigger_f: <c>trigger &lt;name&gt;</c> activates an entity of the map as the local player would: its signal
  ///   of the trigger, its activation by the player, its guis
  /// </summary>
  TD3TriggerCommand = class sealed
  public
    /// <summary>The name of the command</summary>
    const CommandName = 'trigger';
    /// <summary>The text of the help of the command</summary>
    const CommandDescription = 'triggers an entity';
    /// <summary>
    ///   Runs the command on that game; nothing before the local player is spawned, nor in multiplayer, nor when the
    ///   player is dead (CheatsOk)
    /// </summary>
    class procedure Execute(const AGame: ID3EntityGame; const AArgs: TIdCmdArgs); static;
  end;

implementation

uses
  DelphiDoom.D3Game.Types;

const
  SUsage = 'usage: trigger <name of entity to trigger>' + #10;
  SNotFound = 'entity not found' + #10;
  SNotInMultiplayer = 'Not allowed in multiplayer.' + #10;
  SMustBeAlive = 'You must be alive to use this command.' + #10;

class procedure TD3TriggerCommand.Execute(const AGame: ID3EntityGame; const AArgs: TIdCmdArgs);
var
  LPlayer: TD3Entity;
  LEntity: TD3Entity;
  LName: AnsiString;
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
  if AArgs.Argc <> 2 then
  begin
    AGame.Printf(SUsage);
    Exit;
  end;
  LName := AArgs.Argv(1);
  LEntity := AGame.FindEntity(LName);
  if not Assigned(LEntity) then
  begin
    AGame.Printf(SNotFound);
    Exit;
  end;
  LEntity.Signal(D3_SIG_TRIGGER);
  LEntity.ProcessEntityEvent(AGame.GetEvents.Activate, LPlayer);
  // the original goes on with a pointer: here the activation may have removed the entity
  LEntity := AGame.FindEntity(LName);
  if Assigned(LEntity) then
    LEntity.TriggerGuis;
end;

end.
