{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idBeam (func_beam)                        }
{                                                                              }
{  Port of Doom 3 (id Software): game\Misc.h, Misc.cpp (idBeam: Spawn, Save,   }
{  Restore, Think, SetMaster, SetBeamTarget, Show, Event_MatchTarget,          }
{  Event_Activate). The snapshots of the network are not ported.               }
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
unit DelphiDoom.D3Game.Beam;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Local, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idBeam (<c>func_beam</c>): a beam on the model <c>_BEAM</c> from its origin to the origin of the beam it
  ///   targets (the shader parameters SHADERPARM_BEAM_END_X/Y/Z, <c>width</c> in SHADERPARM_BEAM_WIDTH, the skin and
  ///   <c>_color</c> of the entity); hidden at the spawn, it finds its target beam after the spawn (an error if it has
  ///   targets and none is a beam) and shows unless <c>start_off</c>; <c>activate</c> shows or hides it; it hides when
  ///   its target is removed. A beam that is the target of another moves the end of that one when it thinks.
  ///   <para>The beam thinks when its visuals change, as the TH_UPDATEVISUALS of the original (the spawn, Show, Hide,
  ///   a new end, a move of its physics), and the flag goes at the end of Think (idEntity::Present); the entity
  ///   definition is made by the presenter of the game.</para>
  /// </summary>
  TD3Beam = class(TD3Entity)
  strict private
    FTarget: TD3EntityPtr;
    FMaster: TD3EntityPtr;
    procedure UpdateVisuals;
    procedure EventMatchTarget;
    procedure EventActivate;
  public
    /// <summary>idBeam::Spawn: the width, the model, hidden, and the match of the target posted at 0 ms</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>idBeam::Save: the target and the master</summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>The restore of <c>SaveClass</c></summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
    /// <summary>
    ///   True: the spawn hides the beam and posts the match of its target, the hidden flag, the target and the events
    ///   are then those of the save
    /// </summary>
    function RespawnsForRestore: Boolean; override;
    /// <summary>
    ///   Declares <c>idBeam</c> (superclass <c>idEntity</c>) with its events <c>&lt;postspawn&gt;</c> and
    ///   <c>activate</c>; call it before <c>TD3ClassSystem.Init</c>
    /// </summary>
    class procedure Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
      const AGame: TD3GameLocal); static;
    /// <summary>
    ///   idBeam::Think: hides when the target is gone, runs the physics, moves the end of its master to its origin,
    ///   then the TH_UPDATEVISUALS of idEntity::Present goes
    /// </summary>
    procedure Think; override;
    /// <summary>idBeam::Show: shown, the end at the origin of the target</summary>
    procedure Show; override;
    /// <summary>idEntity::Hide with the UpdateVisuals of the original</summary>
    procedure Hide; override;
    /// <summary>
    ///   idEntity::UpdateFromPhysics with the UpdateVisuals of the original (a bound beam that moves thinks)
    /// </summary>
    procedure UpdateFromPhysics(const AMoveBack: Boolean); override;
    /// <summary>idBeam::SetMaster: the beam that targets this one</summary>
    procedure SetMaster(const AMaster: TD3Beam);
    /// <summary>idBeam::SetBeamTarget: the end of the beam (visuals updated only when it changes)</summary>
    procedure SetBeamTarget(const AOrigin: TIdVec3);
    /// <summary>The model of SetModel( "_BEAM" ), for the presenter (the spawn args have no model key)</summary>
    function ModelName: AnsiString;
    /// <summary>The target beam (nil if none, or gone)</summary>
    function TargetBeam: TD3Beam;
    /// <summary>The master beam (nil if none, or gone)</summary>
    function MasterBeam: TD3Beam;
    /// <summary>The end of the beam: SHADERPARM_BEAM_END_X, Y, Z</summary>
    function BeamEnd: TIdVec3;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.DoomScript.Types, DelphiDoom.DoomScript.EventDef, DelphiDoom.D3Game.Types;

const
  SBeamClass = 'idBeam';
  // renderModelManager->FindModel( "_BEAM" )
  SBeamModel: AnsiString = '_BEAM';
  SNoBeamTarget = 'Could not find valid beam target for ''%s''';
  SWidthKey = 'width';
  SStartOffKey = 'start_off';
  SHADERPARM_BEAM_END_X = 8;
  SHADERPARM_BEAM_END_Y = 9;
  SHADERPARM_BEAM_END_Z = 10;
  SHADERPARM_BEAM_WIDTH = 11;

class procedure TD3Beam.Declare(const AClasses: TD3ClassSystem; const AEvents: TD3EntityEvents;
  const AGame: TD3GameLocal);
var
  LGame: TD3GameLocal;
  LType: TD3TypeInfo;
begin
  LGame := AGame;
  LType := AClasses.Declare(SBeamClass, D3_ENTITY_CLASS_NAME,
    function: TD3Class
    begin
      Result := TD3Beam.Create(LGame, LGame);
    end, TD3Beam.SpawnClass);
  LType.AddEvent(AEvents.PostSpawn,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Beam(ATarget).EventMatchTarget;
    end);
  LType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3Beam(ATarget).EventActivate;
    end);
end;

class procedure TD3Beam.SpawnClass(const AInstance: TD3Class);
var
  LSelf: TD3Beam;
  LWidth: Single;
begin
  LSelf := TD3Beam(AInstance);
  if LSelf.SpawnArgs.GetFloat(SWidthKey, '0', LWidth) then
    LSelf.SetShaderParm(SHADERPARM_BEAM_WIDTH, LWidth);
  // SetModel( "_BEAM" ): the model is ModelName, its UpdateVisuals the first think
  LSelf.UpdateVisuals;
  LSelf.Hide;
  if Assigned(LSelf.Game) then
    LSelf.PostEventMS(LSelf.Game.GetEvents.PostSpawn, 0);
end;

class procedure TD3Beam.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
begin
  ASave.WriteInt(TD3Beam(AInstance).FTarget.Value);
  ASave.WriteInt(TD3Beam(AInstance).FMaster.Value);
end;

class procedure TD3Beam.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
begin
  TD3Beam(AInstance).FTarget := TD3EntityPtr.FromValue(ARestore.ReadInt);
  TD3Beam(AInstance).FMaster := TD3EntityPtr.FromValue(ARestore.ReadInt);
end;

function TD3Beam.RespawnsForRestore: Boolean;
begin
  Result := True;
end;

procedure TD3Beam.UpdateVisuals;
begin
  // idEntity::UpdateVisuals -> UpdateModel: the entity is presented at its next think
  BecomeActive(D3_TH_UPDATEVISUALS);
end;

function TD3Beam.ModelName: AnsiString;
begin
  Result := SBeamModel;
end;

function TD3Beam.TargetBeam: TD3Beam;
var
  LEntity: TD3Entity;
begin
  Result := nil;
  if not Assigned(Game) then
    Exit;
  LEntity := FTarget.GetEntity(Game);
  if LEntity is TD3Beam then
    Result := TD3Beam(LEntity);
end;

function TD3Beam.MasterBeam: TD3Beam;
var
  LEntity: TD3Entity;
begin
  Result := nil;
  if not Assigned(Game) then
    Exit;
  LEntity := FMaster.GetEntity(Game);
  if LEntity is TD3Beam then
    Result := TD3Beam(LEntity);
end;

function TD3Beam.BeamEnd: TIdVec3;
begin
  Result := TIdVec3.Create(GetShaderParm(SHADERPARM_BEAM_END_X), GetShaderParm(SHADERPARM_BEAM_END_Y),
    GetShaderParm(SHADERPARM_BEAM_END_Z));
end;

procedure TD3Beam.Think;
var
  LTarget, LMaster: TD3Beam;
begin
  // hide if our target is removed
  LTarget := TargetBeam;
  if not IsHidden and not Assigned(LTarget) then
    Hide;

  RunPhysics;

  LMaster := MasterBeam;
  if Assigned(LMaster) then
    LMaster.SetBeamTarget(GetPhysics.GetOrigin);
  // idEntity::Present: the presenter of the game draws it, the flag goes
  BecomeInactive(D3_TH_UPDATEVISUALS);
end;

procedure TD3Beam.SetMaster(const AMaster: TD3Beam);
begin
  if Assigned(Game) then
    FMaster := TD3EntityPtr.Make(Game, AMaster);
end;

procedure TD3Beam.SetBeamTarget(const AOrigin: TIdVec3);
begin
  if (GetShaderParm(SHADERPARM_BEAM_END_X) <> AOrigin.X) or (GetShaderParm(SHADERPARM_BEAM_END_Y) <> AOrigin.Y) or
    (GetShaderParm(SHADERPARM_BEAM_END_Z) <> AOrigin.Z) then
  begin
    SetShaderParm(SHADERPARM_BEAM_END_X, AOrigin.X);
    SetShaderParm(SHADERPARM_BEAM_END_Y, AOrigin.Y);
    SetShaderParm(SHADERPARM_BEAM_END_Z, AOrigin.Z);
    UpdateVisuals;
  end;
end;

procedure TD3Beam.Show;
var
  LTarget: TD3Beam;
begin
  // idEntity::Show
  if IsHidden then
  begin
    inherited Show;
    UpdateVisuals;
  end;

  LTarget := TargetBeam;
  if Assigned(LTarget) then
    SetBeamTarget(LTarget.GetPhysics.GetOrigin);
end;

procedure TD3Beam.Hide;
begin
  // idEntity::Hide: FreeModelDef is the presenter's, at the next frame
  if not IsHidden then
  begin
    inherited Hide;
    UpdateVisuals;
  end;
end;

procedure TD3Beam.UpdateFromPhysics(const AMoveBack: Boolean);
begin
  inherited UpdateFromPhysics(AMoveBack);
  UpdateVisuals;
end;

procedure TD3Beam.EventMatchTarget;
var
  LIndex: Integer;
  LEntity: TD3Entity;
  LTargetBeam: TD3Beam;
begin
  if NumTargets = 0 then
    Exit;

  LTargetBeam := nil;
  for LIndex := 0 to NumTargets - 1 do
  begin
    LEntity := GetTarget(LIndex);
    if LEntity is TD3Beam then
    begin
      LTargetBeam := TD3Beam(LEntity);
      Break;
    end;
  end;

  if not Assigned(LTargetBeam) then
    World.Error(AnsiString(Format(SNoBeamTarget, [string(GetName)])));

  FTarget := TD3EntityPtr.Make(Game, LTargetBeam);
  LTargetBeam.SetMaster(Self);
  if not SpawnArgs.GetBool(SStartOffKey) then
    Show;
end;

procedure TD3Beam.EventActivate;
begin
  if IsHidden then
    Show
  else
    Hide;
end;

end.
