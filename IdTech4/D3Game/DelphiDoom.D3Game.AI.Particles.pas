{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the particle emitters of an AI            }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI.cpp, AI_events.cpp                 }
{  (particleEmitter_t, idAI::SpawnParticles, UpdateParticles,                  }
{  TriggerParticles).                                                          }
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
unit DelphiDoom.D3Game.AI.Particles;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Decl.Particle.Intf, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Actor,
  DelphiDoom.D3Game.SmokeEmitter.Intf, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>particleEmitter_t: a particle system on a joint of an AI</summary>
  TD3ParticleEmitter = record
    /// <summary>The name of the particle declaration, empty for none (a joint that is not there)</summary>
    Name: AnsiString;
    /// <summary>The declaration; nil also in a game without smoke</summary>
    Particle: IDeclParticle;
    /// <summary>The start of the system, 0 when it is off</summary>
    Time: Integer;
    /// <summary>The joint it follows</summary>
    Joint: Integer;
  end;

  /// <summary>
  ///   The particle systems of idAI (<c>smokeParticleSystem*</c> at the spawn, <c>smoke_burnParticleSystem*</c> of
  ///   <c>burn</c>), emitted into gameLocal.smokeParticles while the AI updates its particles. Each emission draws
  ///   one number of the game, also in a game without smoke (the number is part of the sequence), where a system never
  ///   ends by itself.
  /// </summary>
  TD3AIParticles = class // stile-ok: S05 record di supporto TD3ParticleEmitter della sola classe
  strict private
    // not owned: the AI that owns this object
    FActor: TD3Actor;
    FGame: ID3EntityGame;
    FSmokeEmitter: ID3SmokeEmitter;
    FEmitters: TArray<TD3ParticleEmitter>;
    FRestart: Boolean;
    function GetCount: Integer;
    function GetEmitter(const AIndex: Integer): TD3ParticleEmitter;
    function SpawnOnJoint(const AParticleName, AJointName: AnsiString): TD3ParticleEmitter;
    function Emit(const AEmitter: TD3ParticleEmitter): Boolean;
    procedure SetTimes(const ATime: Integer);
  public
    /// <summary>No emitters; <c>ASmokeEmitter</c> may be nil (a game without smoke)</summary>
    constructor Create(const AActor: TD3Actor; const AGame: ID3EntityGame; const ASmokeEmitter: ID3SmokeEmitter);
    /// <summary>
    ///   idAI::SpawnParticles: an emitter for every key with the prefix, <c>particle-joint</c> or one name for both; a
    ///   joint that the model does not have is a warning and an emitter that emits nothing
    /// </summary>
    procedure Spawn(const AKeyPrefix: AnsiString);
    /// <summary>
    ///   idAI::UpdateParticles: a system that ended starts again, or is turned off once the AI is dead; with none
    ///   left the AI does not update its particles any more
    /// </summary>
    procedure Update;
    /// <summary>idAI::TriggerParticles: the systems of the joint start now</summary>
    procedure Trigger(const AJointName: AnsiString);
    /// <summary>idAI::Event_SetSmokeVisibility: a negative number is every emitter; a large one is a warning</summary>
    procedure SetVisibility(const AIndex: Integer; const AVisible: Boolean);
    /// <summary>The particles of idAI::DormantBegin: all off</summary>
    procedure DormantBegin;
    /// <summary>The particles of idAI::DormantEnd: all start now</summary>
    procedure DormantEnd;
    /// <summary>restartParticles = false (idAI::Killed): the systems that end stay off</summary>
    procedure StopRestarting;
    /// <summary>The particles of idAI::Save: each declaration (by name), its time and joint, then the restart</summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The particles of idAI::Restore: the declarations are looked up again by their names</summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
    /// <summary>idAI::Event_NumSmokeEmitters</summary>
    property Count: Integer read GetCount;
    /// <summary>The emitters, in the order of the keys</summary>
    property Emitters[const AIndex: Integer]: TD3ParticleEmitter read GetEmitter; default;
    /// <summary>idAI::restartParticles</summary>
    property Restart: Boolean read FRestart;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Scanner.IdDict, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3,
  DelphiDoom.D3Game.AF, DelphiDoom.D3Game.Types;

const
  SUnknownJoint = 'Unknown particleJoint ''%s'' on ''%s''';
  SOutOfRange = 'Particle #%d out of range (%d particles) on entity ''%s''';
  SSaveCount = 'idAI::Restore: %d particle emitters on the AI ''%s''';
  JOINT_SEPARATOR = '-';
  // no entity of the data has more than a dozen
  MAX_SAVED_EMITTERS = 1024;

constructor TD3AIParticles.Create(const AActor: TD3Actor; const AGame: ID3EntityGame;
  const ASmokeEmitter: ID3SmokeEmitter);
begin
  inherited Create;
  FActor := AActor;
  FGame := AGame;
  FSmokeEmitter := ASmokeEmitter;
  FRestart := True;
end;

function TD3AIParticles.GetCount: Integer;
begin
  Result := Length(FEmitters);
end;

function TD3AIParticles.GetEmitter(const AIndex: Integer): TD3ParticleEmitter;
begin
  Result := FEmitters[AIndex];
end;

procedure TD3AIParticles.Spawn(const AKeyPrefix: AnsiString);
var
  LIndex: Integer;
  LDash: Integer;
  LPair: TIdKeyValue;
  LParticleName: AnsiString;
  LJointName: AnsiString;
begin
  LIndex := FActor.SpawnArgs.MatchPrefix(AKeyPrefix);
  while LIndex >= 0 do
  begin
    if FActor.SpawnArgs.TryGetKeyVal(LIndex, LPair) and (LPair.Value <> '') then
    begin
      LParticleName := LPair.Value;
      LJointName := LPair.Value;
      LDash := Pos(AnsiString(JOINT_SEPARATOR), LPair.Value);
      // a dash at the start is part of the name
      if LDash > 1 then
      begin
        LParticleName := Copy(LPair.Value, 1, LDash - 1);
        LJointName := Copy(LPair.Value, LDash + 1, MaxInt);
      end;
      FEmitters := FEmitters + [SpawnOnJoint(LParticleName, LJointName)];
    end;
    LIndex := FActor.SpawnArgs.MatchPrefix(AKeyPrefix, LIndex);
  end;
end;

// idAI::SpawnParticlesOnJoint
function TD3AIParticles.SpawnOnJoint(const AParticleName, AJointName: AnsiString): TD3ParticleEmitter;
var
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
  LDiversity: Single;
begin
  Result := Default(TD3ParticleEmitter);
  Result.Joint := FActor.GetJointHandle(AJointName);
  if Result.Joint = D3_INVALID_JOINT then
  begin
    FGame.Warning(AnsiString(Format(SUnknownJoint, [string(AJointName), string(FActor.GetName)])));
    Exit;
  end;
  LOrigin.Zero;
  LAxis := TIdMat3.Identity;
  FActor.GetJointTransform(Result.Joint, FGame.GetTime, LOrigin, LAxis);
  LOrigin := FActor.RenderOrigin + LOrigin * FActor.RenderAxis;
  FActor.BecomeActive(D3_TH_UPDATEPARTICLES);
  // particles with time of 0 don't show, so set the time differently on the first frame
  Result.Time := FGame.GetTime;
  if Result.Time = 0 then
    Result.Time := 1;
  Result.Name := AParticleName;
  LDiversity := FGame.CRandomFloat;
  if Assigned(FSmokeEmitter) then
  begin
    Result.Particle := FSmokeEmitter.FindSmoke(AParticleName);
    // the axis is that of the joint in the model, as in the original
    FSmokeEmitter.EmitSmoke(Result.Particle, Result.Time, LDiversity, LOrigin, LAxis);
  end;
end;

function TD3AIParticles.Emit(const AEmitter: TD3ParticleEmitter): Boolean;
var
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
  LFigure: TD3AF;
  LDiversity: Single;
begin
  LOrigin.Zero;
  LAxis := TIdMat3.Identity;
  LFigure := FActor.Ragdoll;
  if Assigned(LFigure) and LFigure.IsActive then
    LOrigin := FActor.GetPhysics.GetOrigin
  else
  begin
    FActor.GetJointTransform(AEmitter.Joint, FGame.GetTime, LOrigin, LAxis);
    LAxis := LAxis * FActor.RenderAxis;
    LOrigin := FActor.GetPhysics.GetOrigin + (LOrigin + FActor.ModelOffset) * FActor.ViewAxis;
  end;
  LDiversity := FGame.CRandomFloat;
  Result := True;
  if Assigned(FSmokeEmitter) then
    Result := FSmokeEmitter.EmitSmoke(AEmitter.Particle, AEmitter.Time, LDiversity, LOrigin, LAxis);
end;

procedure TD3AIParticles.Update;
var
  LIndex: Integer;
  LAlive: Integer;
begin
  if ((FActor.ThinkFlags and D3_TH_UPDATEPARTICLES) = 0) or FActor.IsHidden then
    Exit;
  LAlive := 0;
  for LIndex := 0 to High(FEmitters) do
  begin
    if (FEmitters[LIndex].Name = '') or (FEmitters[LIndex].Time = 0) then
      Continue;
    Inc(LAlive);
    if Emit(FEmitters[LIndex]) then
      Continue;
    if FRestart then
      FEmitters[LIndex].Time := FGame.GetTime
    else
    begin
      FEmitters[LIndex].Time := 0;
      Dec(LAlive);
    end;
  end;
  if LAlive = 0 then
    FActor.BecomeInactive(D3_TH_UPDATEPARTICLES);
end;

procedure TD3AIParticles.Trigger(const AJointName: AnsiString);
var
  LIndex: Integer;
  LJoint: Integer;
begin
  LJoint := FActor.GetJointHandle(AJointName);
  for LIndex := 0 to High(FEmitters) do
    if FEmitters[LIndex].Joint = LJoint then
    begin
      FEmitters[LIndex].Time := FGame.GetTime;
      FActor.BecomeActive(D3_TH_UPDATEPARTICLES);
    end;
end;

procedure TD3AIParticles.SetTimes(const ATime: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(FEmitters) do
    FEmitters[LIndex].Time := ATime;
end;

procedure TD3AIParticles.SetVisibility(const AIndex: Integer; const AVisible: Boolean);
var
  LTime: Integer;
begin
  if AIndex >= Count then
  begin
    FGame.Warning(AnsiString(Format(SOutOfRange, [AIndex, Count, string(FActor.GetName)])));
    Exit;
  end;
  LTime := 0;
  if AVisible then
  begin
    LTime := FGame.GetTime;
    FActor.BecomeActive(D3_TH_UPDATEPARTICLES);
  end;
  if AIndex >= 0 then
    FEmitters[AIndex].Time := LTime
  else
    SetTimes(LTime);
end;

procedure TD3AIParticles.DormantBegin;
begin
  SetTimes(0);
end;

procedure TD3AIParticles.DormantEnd;
begin
  if Count > 0 then
    SetTimes(FGame.GetTime);
end;

procedure TD3AIParticles.StopRestarting;
begin
  FRestart := False;
end;

procedure TD3AIParticles.SaveTo(const ASave: ID3SaveGame);
var
  LEmitter: TD3ParticleEmitter;
begin
  ASave.WriteInt(Count);
  for LEmitter in FEmitters do
  begin
    // WriteParticle writes the name of the declaration
    ASave.WriteString(LEmitter.Name);
    ASave.WriteInt(LEmitter.Time);
    ASave.WriteJoint(LEmitter.Joint);
  end;
  ASave.WriteBool(FRestart);
end;

procedure TD3AIParticles.RestoreFrom(const ARestore: ID3RestoreGame);
var
  LIndex: Integer;
  LCount: Integer;
begin
  LCount := ARestore.ReadInt;
  if (LCount < 0) or (LCount > MAX_SAVED_EMITTERS) then
    ARestore.Error(AnsiString(Format(SSaveCount, [LCount, string(FActor.GetName)])));
  FEmitters := nil;
  SetLength(FEmitters, LCount);
  for LIndex := 0 to High(FEmitters) do
  begin
    FEmitters[LIndex].Name := ARestore.ReadString;
    FEmitters[LIndex].Time := ARestore.ReadInt;
    FEmitters[LIndex].Joint := ARestore.ReadJoint;
    if Assigned(FSmokeEmitter) and (FEmitters[LIndex].Name <> '') then
      FEmitters[LIndex].Particle := FSmokeEmitter.FindSmoke(FEmitters[LIndex].Name);
  end;
  FRestart := ARestore.ReadBool;
end;

end.
