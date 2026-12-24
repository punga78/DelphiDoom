{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idMover_Periodic                          }
{                                                                              }
{  Port of Doom 3 (id Software): game\Mover.h, Mover.cpp (idMover_Periodic).   }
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
unit DelphiDoom.D3Game.Mover.Periodic;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.PhysicsParametric, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idMover_Periodic: the base of the movers that repeat a motion (rotaters, bobbers, pendulums, risers). It is
  ///   not solid with <c>solid 0</c> and damages what blocks it. It does not think while it is dormant (the game has
  ///   <c>g_dormancy</c> on and it is cut off from the player).
  /// </summary>
  TD3MoverPeriodic = class(TD3Entity)
  strict private
    FCrushDamage: Single;
    FPhysicsObj: TD3PhysicsParametric;
    procedure SpawnPeriodic;
    procedure EventPartBlocked(const ABlockingEntity: TD3Entity);
  protected
    /// <summary>
    ///   The physics object of the subclasses, with a copy of the current clip model at the current position, a pusher
    ///   without <c>nopush</c>. The subclass sets its curves and then calls <c>SetPhysics( PhysicsObj )</c>.
    /// </summary>
    procedure CreatePeriodicPhysics;
    property PhysicsObj: TD3PhysicsParametric read FPhysicsObj;
  public
    /// <summary>idMover_Periodic::Spawn</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>idMover_Periodic::Think: nothing while dormant, then the physics</summary>
    procedure Think; override;
    /// <summary>The <c>EVENT</c> lines: the two blocked events (nothing posts them, idPush is not ported)</summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry); static;
    /// <summary>idMover_Periodic::Save: the crush damage and the physics object</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idMover_Periodic::Restore into the physics the spawn function made</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
  end;

implementation

uses
  DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Types;

const
  D3_CRUSH_DAMAGE_DEF: AnsiString = 'damage_moverCrush';
  SPhysicsDiffer = 'idMover_Periodic::Restore: the physics object differs from the save';

class procedure TD3MoverPeriodic.SpawnClass(const AInstance: TD3Class);
begin
  TD3MoverPeriodic(AInstance).SpawnPeriodic;
end;

procedure TD3MoverPeriodic.Think;
begin
  // if we are completely closed off from the player, don't do anything at all
  if CheckDormant then
    Exit;
  inherited Think;
end;

class procedure TD3MoverPeriodic.DeclareEvents(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry);
begin
  AType.AddEvent(ARegistry.Define('<teamblocked>', 'ee'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      // empty in the original
    end);
  AType.AddEvent(ARegistry.Define('<partblocked>', 'e'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3MoverPeriodic(ATarget).EventPartBlocked(TD3MoverPeriodic(ATarget).EntityFromArg(AArgs[0]));
    end);
end;

procedure TD3MoverPeriodic.SpawnPeriodic;
begin
  SpawnArgs.GetFloat('damage', '0', FCrushDamage);
  if not SpawnArgs.GetBool('solid', '1') then
    GetPhysics.SetContents(0);
end;

procedure TD3MoverPeriodic.CreatePeriodicPhysics;
begin
  FPhysicsObj := TD3PhysicsParametric.CreateMoverPhysics(CreatePhysicsHost, GetPhysics,
    GetPhysics.GetAbsBoundsMin - GetPhysics.GetOrigin, GetPhysics.GetAbsBoundsMax - GetPhysics.GetOrigin,
    Game.GetClip, Self);
  FPhysicsObj.SetOrigin(GetPhysics.GetOrigin);
  FPhysicsObj.SetAxis(GetPhysics.GetAxis);
  if not SpawnArgs.GetBool('nopush') then
    FPhysicsObj.SetPusher;
end;

class procedure TD3MoverPeriodic.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LMover: TD3MoverPeriodic;
begin
  LMover := TD3MoverPeriodic(AInstance);
  ASave.WriteFloat(LMover.FCrushDamage);
  ASave.WriteBool(Assigned(LMover.FPhysicsObj));
  if Assigned(LMover.FPhysicsObj) then
    LMover.FPhysicsObj.SaveTo(ASave);
end;

class procedure TD3MoverPeriodic.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LMover: TD3MoverPeriodic;
begin
  LMover := TD3MoverPeriodic(AInstance);
  LMover.FCrushDamage := ARestore.ReadFloat;
  if ARestore.ReadBool <> Assigned(LMover.FPhysicsObj) then
    ARestore.Error(SPhysicsDiffer);
  if Assigned(LMover.FPhysicsObj) then
    LMover.FPhysicsObj.RestoreFrom(ARestore);
end;

procedure TD3MoverPeriodic.EventPartBlocked(const ABlockingEntity: TD3Entity);
begin
  if (FCrushDamage > 0) and Assigned(ABlockingEntity) then
    ABlockingEntity.Damage(Self, Self, TIdVec3.Create(0, 0, 0), D3_CRUSH_DAMAGE_DEF, FCrushDamage, D3_INVALID_JOINT);
end;

end.
