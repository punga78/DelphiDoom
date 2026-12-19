{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the console command damage                }
{                                                                              }
{  Port of Doom 3 (id Software): game\gamesys\SysCmds.cpp (Cmd_Damage_f, with  }
{  the part of idGameLocal::CheatsOk( false ) that it reaches).                }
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
unit DelphiDoom.D3Game.SysCmds.Damage;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Text.CmdArgs, DelphiDoom.D3Game.Entity;

type
  /// <summary>
  ///   Cmd_Damage_f: <c>damage &lt;name of entity to damage&gt; &lt;damage&gt;</c> damages that entity with
  ///   <c>damage_moverCrush</c> scaled by the number, coming from the world (straight up, no joint)
  /// </summary>
  TD3DamageCommand = class sealed
  strict private
    class function AsciiToInt(const AText: AnsiString): Integer; static;
  public
    /// <summary>The name of the command</summary>
    const CommandName = 'damage';
    /// <summary>The text of the help of the command</summary>
    const CommandDescription = 'apply damage to an entity';
    /// <summary>Runs the command on that game; nothing before the local player is spawned</summary>
    class procedure Execute(const AGame: ID3EntityGame; const AArgs: TIdCmdArgs); static;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Types;

const
  SDamageDef = 'damage_moverCrush';
  SUsage = 'usage: damage <name of entity to damage> <damage>' + #10;
  SNotFound = 'entity not found' + #10;
  SNotInMultiplayer = 'Not allowed in multiplayer.' + #10;

class function TD3DamageCommand.AsciiToInt(const AText: AnsiString): Integer;
var
  LIndex: Integer;
  LNegative: Boolean;
begin
  // atoi: leading blanks, a sign, the digits up to the first other character
  Result := 0;
  LIndex := 1;
  while (LIndex <= Length(AText)) and (AText[LIndex] in [#9, #10, #11, #12, #13, ' ']) do
    Inc(LIndex);
  LNegative := False;
  if (LIndex <= Length(AText)) and (AText[LIndex] in ['+', '-']) then
  begin
    LNegative := AText[LIndex] = '-';
    Inc(LIndex);
  end;
  while (LIndex <= Length(AText)) and (AText[LIndex] in ['0'..'9']) do
  begin
    Result := Result * 10 + (Ord(AText[LIndex]) - Ord('0'));
    Inc(LIndex);
  end;
  if LNegative then
    Result := -Result;
end;

class procedure TD3DamageCommand.Execute(const AGame: ID3EntityGame; const AArgs: TIdCmdArgs);
var
  LEntity: TD3Entity;
begin
  if (not Assigned(AGame)) or (not Assigned(AGame.GetLocalPlayer)) then
    Exit;
  // CheatsOk( false ): net_allowCheats is not ported
  if AGame.IsMultiplayer then
  begin
    AGame.Printf(SNotInMultiplayer);
    Exit;
  end;
  if AArgs.Argc <> 3 then
  begin
    AGame.Printf(SUsage);
    Exit;
  end;
  LEntity := AGame.FindEntity(AArgs.Argv(1));
  if not Assigned(LEntity) then
  begin
    AGame.Printf(SNotFound);
    Exit;
  end;
  // gameLocal.world as inflictor and attacker (nil is the world), straight up
  LEntity.Damage(nil, nil, TIdVec3.Create(0, 0, 1), SDamageDef, AsciiToInt(AArgs.Argv(2)), D3_INVALID_JOINT);
end;

end.
