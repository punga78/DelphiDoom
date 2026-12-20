{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the console command spawn                 }
{                                                                              }
{  Port of Doom 3 (id Software): game\gamesys\SysCmds.cpp (Cmd_Spawn_f).       }
{  net_allowCheats is not ported (CheatsOk( false ) is the multiplayer test).  }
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
unit DelphiDoom.D3Game.SysCmds.Spawn;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Text.CmdArgs, DelphiDoom.D3Game.Entity;

type
  /// <summary>
  ///   Cmd_Spawn_f: <c>spawn classname [key/value pairs]</c> spawns that entityDef 80 units in front of the local
  ///   player, one unit up, facing him; the pairs are set after (they can move it)
  /// </summary>
  TD3SpawnCommand = class sealed
  public
    /// <summary>The name of the command</summary>
    const CommandName = 'spawn';
    /// <summary>The text of the help of the command</summary>
    const CommandDescription = 'spawns a game entity';
    /// <summary>Runs the command on that game; nothing before the local player is spawned</summary>
    class procedure Execute(const AGame: ID3EntityGame; const AArgs: TIdCmdArgs); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Angles, DelphiDoom.Scanner.IdDict,
  DelphiDoom.D3Game.Player;

const
  SUsage = 'usage: spawn classname [key/value pairs]' + #10;
  SNotInMultiplayer = 'Not allowed in multiplayer.' + #10;
  SClassNameKey = 'classname';
  SAngleKey = 'angle';
  SOriginKey = 'origin';
  // in front of the player, one unit up
  SPAWN_DISTANCE: Single = 80.0;
  SPAWN_HEIGHT: Single = 1.0;
  HALF_TURN: Single = 180.0;

class procedure TD3SpawnCommand.Execute(const AGame: ID3EntityGame; const AArgs: TIdCmdArgs);
var
  LPlayer: TD3Entity;
  LYaw: Single;
  LOrigin: TIdVec3;
  LArgs: TIdDict;
  LIndex: Integer;
  LEntity: TD3Entity;
begin
  if not Assigned(AGame) then
    Exit;
  LPlayer := AGame.GetLocalPlayer;
  if not (LPlayer is TD3Player) then
    Exit;
  if AGame.IsMultiplayer then
  begin
    AGame.Printf(SNotInMultiplayer);
    Exit;
  end;
  // must always have an even number of arguments
  if (AArgs.Argc and 1) <> 0 then
  begin
    AGame.Printf(SUsage);
    Exit;
  end;
  LYaw := TD3Player(LPlayer).ViewAngles.Yaw;
  LArgs := TIdDict.Create;
  try
    LArgs.SetValue(SClassNameKey, AArgs.Argv(1));
    // va( "%f" )
    LArgs.SetValue(SAngleKey, AnsiString(Format('%.6f', [LYaw + HALF_TURN], TFormatSettings.Invariant)));
    LOrigin := LPlayer.GetPhysics.GetOrigin + TIdAngles.Create(0, LYaw, 0).ToForward * SPAWN_DISTANCE +
      TIdVec3.Create(0, 0, SPAWN_HEIGHT);
    LArgs.SetValue(SOriginKey, LOrigin.ToString);
    LIndex := 2;
    while LIndex < AArgs.Argc - 1 do
    begin
      LArgs.SetValue(AArgs.Argv(LIndex), AArgs.Argv(LIndex + 1));
      Inc(LIndex, 2);
    end;
    AGame.SpawnEntityDef(LArgs, LEntity);
  finally
    LArgs.Free;
  end;
end;

end.
