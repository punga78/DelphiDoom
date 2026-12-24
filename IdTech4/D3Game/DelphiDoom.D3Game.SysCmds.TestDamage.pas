{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the test aid testDamage                   }
{                                                                              }
{  NOT a command of the original: Cmd_Damage_f (SysCmds.Damage) with the       }
{  joint that the damage hits, so that Doom3 -headless can hit a damage zone   }
{  of an actor (there are no devices to aim with). Written for the             }
{  repository.                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.SysCmds.TestDamage;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Text.CmdArgs, DelphiDoom.D3Game.Entity;

type
  /// <summary>
  ///   <c>testDamage &lt;entity&gt; &lt;damage&gt; &lt;joint&gt;</c>: as <c>damage</c> (damage_moverCrush scaled by the
  ///   number, from the world, straight up) at the joint of that name of the entity; a joint that the entity does not
  ///   have is a message and no damage. Not in the original.
  /// </summary>
  TD3TestDamageCommand = class sealed
  public
    /// <summary>The name of the command</summary>
    const CommandName = 'testDamage';
    /// <summary>The text of the help of the command</summary>
    const CommandDescription = 'test aid: testDamage <entity> <damage> <joint>, damage at a joint';
    /// <summary>Runs the command on that game; nothing before the local player is spawned</summary>
    class procedure Execute(const AGame: ID3EntityGame; const AArgs: TIdCmdArgs); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Scanner.IdCNumbers, DelphiDoom.D3Game.Types;

const
  SDamageDef = 'damage_moverCrush';
  SUsage = 'usage: testDamage <entity> <damage> <joint>' + #10;
  SNotFound = 'entity not found' + #10;
  SNoJoint = 'testDamage: no joint ''%s'' on ''%s''' + #10;

class procedure TD3TestDamageCommand.Execute(const AGame: ID3EntityGame; const AArgs: TIdCmdArgs);
var
  LEntity: TD3Entity;
  LJoint: Integer;
begin
  if (not Assigned(AGame)) or (not Assigned(AGame.GetLocalPlayer)) then
    Exit;
  if AArgs.Argc <> 4 then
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
  LJoint := LEntity.GetJointHandle(AArgs.Argv(3));
  if LJoint = D3_INVALID_JOINT then
  begin
    AGame.Printf(AnsiString(Format(SNoJoint, [string(AArgs.Argv(3)), string(LEntity.GetName)])));
    Exit;
  end;
  LEntity.Damage(nil, nil, TIdVec3.Create(0, 0, 1), SDamageDef, TIdCNumbers.Atoi(AArgs.Argv(2)), LJoint);
end;

end.
