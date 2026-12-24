{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idAFEntity_Gibbable                       }
{                                                                              }
{  Port of Doom 3 (id Software): game\AFEntity.h and AFEntity.cpp              }
{  (idAFEntity_Gibbable: Damage, SpawnGibs, Gib, Event_Gib, the events gib and }
{  <gibbed>). Not ported: the skeleton model (model_gib, InitSkeletonModel and }
{  the part of Present that draws it), noShadow of the render entity. Save and }
{  Restore keep gibbed.                                                        }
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
unit DelphiDoom.D3Game.AFEntity.Gibbable;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.DoomScript.EventRegistry, DelphiDoom.D3Game.ClassBase,
  DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.AFEntity.Base, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idAFEntity_Gibbable: a figure that is blown to pieces (the figures <c>def_dropgibAF...</c> and the items
  ///   <c>def_dropgibItem...</c>) by a damage that leaves it under -20 or by the event <c>gib</c>, and is removed 4 s
  ///   later.
  /// </summary>
  TD3AFEntityGibbable = class(TD3AFEntityBase)
  strict private
    FGibbed: Boolean;
  protected
    /// <summary>idAFEntity_Gibbable::SpawnGibs: the gib figures and items, blown away from the center</summary>
    procedure SpawnGibs(const ADir: TIdVec3; const ADamageDefName: AnsiString);
  public
    /// <summary>idAFEntity_Gibbable::Damage: idEntity::Damage, then the gib under -20 with the key <c>gib</c></summary>
    procedure Damage(const AInflictor, AAttacker: TD3Entity; const ADir: TIdVec3; const ADamageDefName: AnsiString;
      const AScale: Single; const ALocation: Integer); override;
    /// <summary>
    ///   idAFEntity_Gibbable::Gib: once; the figure becomes a corpse (or nothing with <c>gibNonSolid</c>), the gibs
    ///   spawn if the last gib of the game is far enough (GIB_DELAY), and the entity goes 4 s later
    /// </summary>
    procedure Gib(const ADir: TIdVec3; const ADamageDefName: AnsiString); virtual;
    /// <summary>Adds the <c>EVENT</c> line of <c>gib</c> (Event_Gib: Gib( 0 0 1, damageDefName ))</summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry); static;
    /// <summary>The entity was gibbed</summary>
    property Gibbed: Boolean read FGibbed;
    /// <summary>idAFEntity_Gibbable::Save: <c>gibbed</c> (the skeleton model and its handle are not ported)</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idAFEntity_Gibbable::Restore</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
  end;

implementation

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Collision.Types, DelphiDoom.DoomScript.Types,
  DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.Physics.Intf,
  DelphiDoom.D3Game.Physics.AF, DelphiDoom.D3Game.PhysicsRigidBody, DelphiDoom.D3Game.GibTime.Intf,
  DelphiDoom.D3Game.CombatModel, DelphiDoom.D3Game.DeathDrops;

const
  SGibEvent = 'gib';
  SGibType = 'gib';
  SUnknownDamageDef = 'Unknown damageDef ''%s''';
  SGibbedSound = 'snd_gibbed';
  // only gib this often to keep performace hits when blowing up several mobs
  GIB_DELAY = 200;
  // the gibs and the gibbed entity are removed after 4 s (EV_Remove, EV_Gibbed)
  GIB_REMOVE_DELAY = 4000;
  GIB_SPEED: Single = 75.0;
  SHADERPARM_TIME_OF_DEATH = 7;
  D3_MS2SEC: Single = 0.001;

procedure TD3AFEntityGibbable.Damage(const AInflictor, AAttacker: TD3Entity; const ADir: TIdVec3;
  const ADamageDefName: AnsiString; const AScale: Single; const ALocation: Integer);
begin
  if not TakeDamage then
    Exit;
  inherited Damage(AInflictor, AAttacker, ADir, ADamageDefName, AScale, ALocation);
  if (Health < -20) and SpawnArgs.GetBool('gib') then
    Gib(ADir, ADamageDefName);
end;

// the physics of a gib: a figure, a rigid body (moveable item) or another one (nothing but the contents)
procedure SetGibPhysics(const AEntity: TD3Entity; const ANonSolid: Boolean; const AVelocity: TIdVec3);
var
  LPhysics: ID3Physics;
  LObject: TObject;
begin
  LPhysics := AEntity.GetPhysics;
  LObject := LPhysics as TObject;
  if ANonSolid then
  begin
    LPhysics.SetContents(0);
    if LObject is TD3PhysicsAF then
      TD3PhysicsAF(LObject).SetClipMask(0)
    else if LObject is TD3PhysicsRigidBody then
      TD3PhysicsRigidBody(LObject).SetClipMask(0);
    LPhysics.UnlinkClip;
    if LObject is TD3PhysicsAF then
      TD3PhysicsAF(LObject).PutToRest
    else if LObject is TD3PhysicsRigidBody then
      TD3PhysicsRigidBody(LObject).PutToRest;
    Exit;
  end;
  LPhysics.SetContents(CONTENTS_CORPSE);
  if LObject is TD3PhysicsAF then
  begin
    TD3PhysicsAF(LObject).SetClipMask(CONTENTS_SOLID);
    TD3PhysicsAF(LObject).SetLinearVelocity(AVelocity);
  end
  else if LObject is TD3PhysicsRigidBody then
  begin
    TD3PhysicsRigidBody(LObject).SetClipMask(CONTENTS_SOLID);
    TD3PhysicsRigidBody(LObject).SetLinearVelocity(AVelocity);
  end;
end;

function BoundsCenter(const APhysics: ID3Physics): TIdVec3;
begin
  // idBounds::GetCenter
  Result := (APhysics.GetAbsBoundsMax + APhysics.GetAbsBoundsMin) * 0.5;
end;

procedure TD3AFEntityGibbable.SpawnGibs(const ADir: TIdVec3; const ADamageDefName: AnsiString);
var
  LDef: ID3EntityDef;
  LList: TList<TD3Entity>;
  LIndex: Integer;
  LNonSolid: Boolean;
  LCenter: TIdVec3;
  LVelocity: TIdVec3;
begin
  LDef := World.FindEntityDef(ADamageDefName);
  if not Assigned(LDef) then
    World.Error(AnsiString(Format(SUnknownDamageDef, [string(ADamageDefName)])));

  LList := TList<TD3Entity>.Create;
  try
    // spawn gib articulated figures
    DropAFs(Game, Self, SGibType, LList);
    // spawn gib items
    TD3DeathDrops.DropItems(Game, Self, SGibType, LList);

    // blow out the gibs in the given direction away from the center of the entity
    LCenter := BoundsCenter(GetPhysics);
    LNonSolid := LDef.GetDict.GetBool('gibNonSolid');
    for LIndex := 0 to LList.Count - 1 do
    begin
      LVelocity.Zero;
      if not LNonSolid then
      begin
        LVelocity := BoundsCenter(LList[LIndex].GetPhysics) - LCenter;
        LVelocity.NormalizeFast;
        if (LIndex and 1) <> 0 then
          LVelocity := LVelocity + ADir
        else
          LVelocity := LVelocity - ADir;
        LVelocity := LVelocity * GIB_SPEED;
      end;
      SetGibPhysics(LList[LIndex], LNonSolid, LVelocity);
      // noShadow of the render entity is not ported
      LList[LIndex].SetShaderParm(SHADERPARM_TIME_OF_DEATH, Game.GetTime * D3_MS2SEC);
      LList[LIndex].PostEventMS(Game.GetEvents.Remove, GIB_REMOVE_DELAY);
    end;
  finally
    LList.Free;
  end;
end;

procedure TD3AFEntityGibbable.Gib(const ADir: TIdVec3; const ADamageDefName: AnsiString);
var
  LDef: ID3EntityDef;
  LGibTime: ID3GibTime;
  LLength: Integer;
  LCombat: TD3CombatModel;
begin
  // only gib once
  if FGibbed then
    Exit;

  LDef := World.FindEntityDef(ADamageDefName);
  if not Assigned(LDef) then
    World.Error(AnsiString(Format(SUnknownDamageDef, [string(ADamageDefName)])));

  if Assigned(AF) then
  begin
    if LDef.GetDict.GetBool('gibNonSolid') then
    begin
      AF.Physics.SetContents(0);
      AF.Physics.SetClipMask(0);
      AF.Physics.UnlinkClip;
      AF.Physics.PutToRest;
    end
    else
    begin
      AF.Physics.SetContents(CONTENTS_CORPSE);
      AF.Physics.SetClipMask(CONTENTS_SOLID);
    end;
  end;

  // UnlinkCombat (nil without a clip)
  LCombat := CombatModel;
  if Assigned(LCombat) then
    LCombat.Unlink;

  // g_bloodEffects is on; a game without the time of the next gib gibs every time
  if not Supports(Game, ID3GibTime, LGibTime) or (Game.GetTime > LGibTime.GetGibTime) then
  begin
    if Assigned(LGibTime) then
      LGibTime.SetGibTime(Game.GetTime + GIB_DELAY);
    SpawnGibs(ADir, ADamageDefName);
    // noShadow of the render entity is not ported
    SetShaderParm(SHADERPARM_TIME_OF_DEATH, Game.GetTime * D3_MS2SEC);
    StartSound(SGibbedSound, D3_SND_CHANNEL_ANY, 0, LLength);
    FGibbed := True;
  end;

  // EV_Gibbed is handled by Event_Remove
  PostEventMS(Game.GetEvents.Remove, GIB_REMOVE_DELAY);
end;

class procedure TD3AFEntityGibbable.DeclareEvents(const AType: TD3TypeInfo; const ARegistry: TDoomScriptEventRegistry);
begin
  AType.AddEvent(ARegistry.Define(SGibEvent, 's'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3AFEntityGibbable(ATarget).Gib(TIdVec3.Create(0.0, 0.0, 1.0), AArgs[0].StringValue);
    end);
end;

class procedure TD3AFEntityGibbable.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
begin
  ASave.WriteBool(TD3AFEntityGibbable(AInstance).FGibbed);
end;

class procedure TD3AFEntityGibbable.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
begin
  TD3AFEntityGibbable(AInstance).FGibbed := ARestore.ReadBool;
end;

end.
