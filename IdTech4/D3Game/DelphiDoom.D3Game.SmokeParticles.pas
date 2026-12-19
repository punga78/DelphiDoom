{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idSmokeParticles                          }
{                                                                              }
{  Port of Doom 3 (id Software): game\SmokeParticles.h, SmokeParticles.cpp     }
{  (Init, Shutdown, FreeSmokes, EmitSmoke, UpdateRenderEntity); the render     }
{  entity of the smoke is TD3SmokeRunner, its model TD3SmokeRenderModel.       }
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
unit DelphiDoom.D3Game.SmokeParticles;

{$I DelphiDoom.D3Game.inc}

// the seeds of the stepping random numbers wrap around as in the original
{$Q-}
{$R-}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Random, DelphiDoom.MathCore.Float.Mat3,
  DelphiDoom.Decl.Particle.Types, DelphiDoom.Decl.Particle.Intf, DelphiDoom.D3Game.SmokeParticles.Types;

type
  /// <summary>
  ///   idSmokeParticles: the particles emitted off of things that are constantly changing position and
  ///   orientation (the smoke of a projectile, of a muzzle, the blood of a wound). Each emitted particle keeps its own
  ///   origin, axis and random numbers; the model of all of them is made at every view (<c>UpdateRenderEntity</c>).
  ///   <para>The pool is the array of the original with indexes in place of the pointers (-1 is NULL); a new smoke goes
  ///   at the head of its stage, a new stage at the end of the active stages, a stage is removed with the shift of
  ///   idList::RemoveIndex: every order of the original is kept. The stage of a declaration is the pair declaration,
  ///   number of the stage (the pointer of the original).</para>
  ///   <para>The time of the game, the new frame flag and the local client are injected (gameLocal.time,
  ///   gameLocal.isNewFrame, gameLocal.localClientNum &gt;= 0); the print is gameLocal.Printf. The expressions of the
  ///   original that mix an int and floats are computed in Double and rounded once (the x87 of the original keeps them
  ///   wider than a float); the parity with the C++ is Tools\Verifica\255\Build-Harness-Smoke.ps1.</para>
  /// </summary>
  TD3SmokeParticles = class
  strict private
    type
      TSmoke = record
        Next: Integer;
        PrivateStartTime: Integer;
        Index: Integer;
        Random: TIdRandom;
        Origin: TIdVec3;
        Axis: TIdMat3;
      end;
      TActiveStage = record
        Particle: IDeclParticle;
        StageNum: Integer;
        Stage: TParticleStage;
        Smokes: Integer;
      end;
  strict private
    FGenerator: IParticleGenerator;
    FTime: TFunc<Integer>;
    FPrint: TProc<AnsiString>;
    FInitialized: Boolean;
    FSmokes: TArray<TSmoke>;
    FActiveStages: TArray<TActiveStage>;
    FNumActiveStages: Integer;
    FFreeSmokes: Integer;
    FNumActiveSmokes: Integer;
    FCurrentParticleTime: Integer;
    FIsNewFrame: Boolean;
    FHasLocalClient: Boolean;
    FTotalEmitted: Integer;
    function FindActiveStage(const ASmoke: IDeclParticle; const AStageNum: Integer): Integer;
    procedure RemoveActiveStage(const AIndex: Integer);
    procedure ReleaseSmoke(const AActive, ALast, ASmoke: Integer);
    function Fraction(const AActive, ASmoke: Integer): Single;
  public
    /// <summary>
    ///   idSmokeParticles(): not initialized, no free smoke. The generator makes the particles of the views; the time is
    ///   gameLocal.time; the print (nil: nothing) is gameLocal.Printf
    /// </summary>
    constructor Create(const AGenerator: IParticleGenerator; const ATime: TFunc<Integer>;
      const APrint: TProc<AnsiString>);
    /// <summary>idSmokeParticles::Init: every smoke free, no active stage (after Shutdown if initialized)</summary>
    procedure Init;
    /// <summary>idSmokeParticles::Shutdown: not initialized (the smokes stay as they are, as in the original)</summary>
    procedure Shutdown;
    /// <summary>
    ///   idSmokeParticles::EmitSmoke: spits out the particles of the stages that are still emitting at the time of the
    ///   game; false if the system will not emit any more particles in the future (also for no declaration, a frame
    ///   that is not new, no local client, a start in the future)
    /// </summary>
    function EmitSmoke(const ASmoke: IDeclParticle; const ASystemStartTime: Integer; const ADiversity: Single;
      const AOrigin: TIdVec3; const AAxis: TIdMat3): Boolean;
    /// <summary>idSmokeParticles::FreeSmokes: the smokes whose life is over go back to the free list</summary>
    procedure FreeSmokes;
    /// <summary>
    ///   idSmokeParticles::UpdateRenderEntity: the model of the smoke for a view (its time, forceUpdate and axis): one
    ///   surface (id 0) for every active stage with a material and particles alive at the time of the game, the dead
    ///   ones freed. The model is emptied first: without a view (<c>AHasView</c> false) or at the time already made
    ///   (and no forceUpdate) the surfaces are none and the result is false, as the original
    /// </summary>
    function UpdateRenderEntity(const AHasView: Boolean; const AViewTime: Integer; const AForceUpdate: Boolean;
      const AViewAxis: TIdMat3; out ASurfaces: TArray<TParticleSurface>): Boolean;
    /// <summary>numActiveSmokes</summary>
    function NumActiveSmokes: Integer;
    /// <summary>The smokes on the free list</summary>
    function NumFreeSmokes: Integer;
    /// <summary>activeStages.Num()</summary>
    function NumActiveStages: Integer;
    /// <summary>The declaration and the number of the stage of an active stage</summary>
    procedure GetActiveStage(const AIndex: Integer; out AParticle: IDeclParticle; out AStageNum: Integer);
    /// <summary>The smokes of an active stage, head first</summary>
    function ActiveStageSmokes(const AIndex: Integer): TArray<TD3SingleSmoke>;
    /// <summary>The smokes EmitSmoke took from the free list since the creation (a count for the summary)</summary>
    property TotalEmitted: Integer read FTotalEmitted;
    /// <summary>initialized</summary>
    property Initialized: Boolean read FInitialized;
    /// <summary>gameLocal.isNewFrame (true by default)</summary>
    property IsNewFrame: Boolean read FIsNewFrame write FIsNewFrame;
    /// <summary>gameLocal.localClientNum &gt;= 0 (true by default: a dedicated server does not smoke)</summary>
    property HasLocalClient: Boolean read FHasLocalClient write FHasLocalClient;
  end;

implementation

uses
  System.Math;

const
  SNilGenerator = 'AGenerator';
  SNilTime = 'ATime';
  SNoFreeSmokes = 'idSmokeParticles::EmitSmoke: no free smokes with %d active stages';
  // USERCMD_MSEC: the time of a frame
  USERCMD_MSEC = 16;
  NO_SMOKE = -1;
  // just always draw the particles
  SMOKE_BOUNDS = 99999;

{ TD3SmokeParticles }

constructor TD3SmokeParticles.Create(const AGenerator: IParticleGenerator; const ATime: TFunc<Integer>;
  const APrint: TProc<AnsiString>);
begin
  inherited Create;
  if not Assigned(AGenerator) then
    raise EArgumentNilException.Create(SNilGenerator);
  if not Assigned(ATime) then
    raise EArgumentNilException.Create(SNilTime);
  FGenerator := AGenerator;
  FTime := ATime;
  FPrint := APrint;
  FIsNewFrame := True;
  FHasLocalClient := True;
  SetLength(FSmokes, D3_MAX_SMOKE_PARTICLES);
  FFreeSmokes := NO_SMOKE;
  FNumActiveSmokes := 0;
  FCurrentParticleTime := -1;
end;

procedure TD3SmokeParticles.Init;
var
  LIndex: Integer;
begin
  if FInitialized then
    Shutdown;
  // set up the free list
  for LIndex := 0 to D3_MAX_SMOKE_PARTICLES - 2 do
    FSmokes[LIndex].Next := LIndex + 1;
  FSmokes[D3_MAX_SMOKE_PARTICLES - 1].Next := NO_SMOKE;
  FFreeSmokes := 0;
  FNumActiveSmokes := 0;
  FActiveStages := nil;
  FNumActiveStages := 0;
  FCurrentParticleTime := -1;
  FInitialized := True;
end;

procedure TD3SmokeParticles.Shutdown;
begin
  FInitialized := False;
end;

function TD3SmokeParticles.FindActiveStage(const ASmoke: IDeclParticle; const AStageNum: Integer): Integer;
var
  LIndex: Integer;
begin
  for LIndex := 0 to FNumActiveStages - 1 do
    if (Pointer(FActiveStages[LIndex].Particle) = Pointer(ASmoke)) and (FActiveStages[LIndex].StageNum = AStageNum) then
      Exit(LIndex);
  Result := -1;
end;

procedure TD3SmokeParticles.RemoveActiveStage(const AIndex: Integer);
var
  LIndex: Integer;
begin
  // idList::RemoveIndex: the stages after it move down
  for LIndex := AIndex to FNumActiveStages - 2 do
    FActiveStages[LIndex] := FActiveStages[LIndex + 1];
  Dec(FNumActiveStages);
  FActiveStages[FNumActiveStages] := Default(TActiveStage);
end;

procedure TD3SmokeParticles.ReleaseSmoke(const AActive, ALast, ASmoke: Integer);
begin
  // remove the particle from the stage list
  if ALast <> NO_SMOKE then
    FSmokes[ALast].Next := FSmokes[ASmoke].Next
  else
    FActiveStages[AActive].Smokes := FSmokes[ASmoke].Next;
  // put the particle on the free list
  FSmokes[ASmoke].Next := FFreeSmokes;
  FFreeSmokes := ASmoke;
  Dec(FNumActiveSmokes);
end;

function TD3SmokeParticles.Fraction(const AActive, ASmoke: Integer): Single;
var
  LExpression: Double;
begin
  // (float)( gameLocal.time - privateStartTime ) / ( particleLife * 1000 ), into a float
  LExpression := (FTime() - FSmokes[ASmoke].PrivateStartTime) /
    (Double(FActiveStages[AActive].Stage.ParticleLife) * 1000);
  Result := LExpression;
end;

procedure TD3SmokeParticles.FreeSmokes;
var
  LActive, LSmoke, LNext, LLast: Integer;
begin
  LActive := 0;
  while LActive < FNumActiveStages do
  begin
    LLast := NO_SMOKE;
    LSmoke := FActiveStages[LActive].Smokes;
    while LSmoke <> NO_SMOKE do
    begin
      LNext := FSmokes[LSmoke].Next;
      if Fraction(LActive, LSmoke) >= 1.0 then
        ReleaseSmoke(LActive, LLast, LSmoke)
      else
        LLast := LSmoke;
      LSmoke := LNext;
    end;
    if FActiveStages[LActive].Smokes = NO_SMOKE then
      // remove this from the activeStages list
      RemoveActiveStage(LActive)
    else
      Inc(LActive);
  end;
end;

function TD3SmokeParticles.EmitSmoke(const ASmoke: IDeclParticle; const ASystemStartTime: Integer;
  const ADiversity: Single; const AOrigin: TIdVec3; const AAxis: TIdMat3): Boolean;
var
  LSteppingRandom: TIdRandom;
  LStage: TParticleStage;
  LStageNum, LFinalParticleTime, LDeltaMsec, LNowCount, LPrevCount, LActive, LNewSmoke, LTime: Integer;
  LExpression: Double;
begin
  Result := False;
  if not Assigned(ASmoke) then
    Exit;
  if not FIsNewFrame then
    Exit;
  // dedicated doesn't smoke. No UpdateRenderEntity, so they would not be freed
  if not FHasLocalClient then
    Exit;
  LTime := FTime();
  if ASystemStartTime > LTime then
    Exit;

  // idRandom( int ): 0xffff * diversity is a float, truncated
  LExpression := $FFFF * Double(ADiversity);
  LSteppingRandom := TIdRandom.Create(Trunc(LExpression));

  // for each stage in the smoke that is still emitting particles, emit a new singleSmoke_t
  for LStageNum := 0 to ASmoke.GetNumStages - 1 do
  begin
    LStage := ASmoke.GetStage(LStageNum);
    if LStage.CycleMsec = 0 then
      Continue;
    if not Assigned(LStage.Material) then
      Continue;
    if LStage.ParticleLife <= 0 then
      Continue;

    // see how many particles we should emit this tic
    LExpression := LStage.CycleMsec * Double(LStage.SpawnBunching);
    LFinalParticleTime := Trunc(LExpression);
    LDeltaMsec := LTime - ASystemStartTime;

    LNowCount := 0;
    if LFinalParticleTime = 0 then
    begin
      // if spawnBunching is 0, they will all come out at once
      if LTime = ASystemStartTime then
      begin
        LPrevCount := -1;
        LNowCount := LStage.TotalParticles - 1;
      end
      else
        LPrevCount := LStage.TotalParticles;
    end
    else
    begin
      LExpression := LDeltaMsec / LFinalParticleTime * LStage.TotalParticles;
      LNowCount := Floor(LExpression);
      if LNowCount >= LStage.TotalParticles then
        LNowCount := LStage.TotalParticles - 1;
      LExpression := (LDeltaMsec - USERCMD_MSEC) / LFinalParticleTime * LStage.TotalParticles;
      LPrevCount := Floor(LExpression);
      if LPrevCount < -1 then
        LPrevCount := -1;
    end;

    if LPrevCount >= LStage.TotalParticles then
      // no more particles from this stage
      Continue;

    if LNowCount < LStage.TotalParticles - 1 then
      // the system will need to emit particles next frame as well
      Result := True;

    // find an activeSmokeStage that matches this
    LActive := FindActiveStage(ASmoke, LStageNum);
    if LActive < 0 then
    begin
      // add a new one
      if FNumActiveStages = Length(FActiveStages) then
        SetLength(FActiveStages, Max(16, 2 * Length(FActiveStages)));
      LActive := FNumActiveStages;
      FActiveStages[LActive].Particle := ASmoke;
      FActiveStages[LActive].StageNum := LStageNum;
      FActiveStages[LActive].Stage := LStage;
      FActiveStages[LActive].Smokes := NO_SMOKE;
      Inc(FNumActiveStages);
    end;

    // add all the required particles
    Inc(LPrevCount);
    while LPrevCount <= LNowCount do
    begin
      if FFreeSmokes = NO_SMOKE then
      begin
        if Assigned(FPrint) then
          FPrint(AnsiString(Format(SNoFreeSmokes, [FNumActiveStages])));
        Exit(True);
      end;
      LNewSmoke := FFreeSmokes;
      FFreeSmokes := FSmokes[LNewSmoke].Next;
      Inc(FNumActiveSmokes);
      Inc(FTotalEmitted);

      FSmokes[LNewSmoke].Index := LPrevCount;
      FSmokes[LNewSmoke].Axis := AAxis;
      FSmokes[LNewSmoke].Origin := AOrigin;
      FSmokes[LNewSmoke].Random := LSteppingRandom;
      FSmokes[LNewSmoke].PrivateStartTime := ASystemStartTime + LPrevCount * LFinalParticleTime div LStage.TotalParticles;
      FSmokes[LNewSmoke].Next := FActiveStages[LActive].Smokes;
      FActiveStages[LActive].Smokes := LNewSmoke;

      // advance the random
      LSteppingRandom.RandomInt;
      Inc(LPrevCount);
    end;
  end;
end;

function TD3SmokeParticles.UpdateRenderEntity(const AHasView: Boolean; const AViewTime: Integer;
  const AForceUpdate: Boolean; const AViewAxis: TIdMat3; out ASurfaces: TArray<TParticleSurface>): Boolean;
var
  LGen: TParticleGen;
  LActive, LSmoke, LNext, LLast, LCount, LQuads, LNumVerts, LCreated, LItem, LIndex: Integer;
  LSurface: TParticleSurface;
  LParticle: TArray<TParticleVertex>;
begin
  // InitEmpty: the model has no surface
  ASurfaces := nil;
  // this may be triggered by a model trace or other non-view related source, to which we should look like an empty
  // model
  if not AHasView then
    Exit(False);
  // don't regenerate it if it is current
  if (AViewTime = FCurrentParticleTime) and not AForceUpdate then
    Exit(False);
  FCurrentParticleTime := AViewTime;

  // g.renderEnt: the render entity of the smoke (identity axis, shader parms 0 to 3 at 1); g.renderView
  LGen := TParticleGen.Create(TIdRandom.Create(0));
  LGen.Entity := TParticleEntity.Identity;
  for LIndex := 0 to 3 do
    LGen.Entity.ShaderParms[LIndex] := 1;
  LGen.View.ViewAxis := AViewAxis;

  LActive := 0;
  while LActive < FNumActiveStages do
  begin
    if not Assigned(FActiveStages[LActive].Stage.Material) then
    begin
      Inc(LActive);
      Continue;
    end;
    // allocate a srfTriangles that can hold all the particles
    LCount := 0;
    LSmoke := FActiveStages[LActive].Smokes;
    while LSmoke <> NO_SMOKE do
    begin
      Inc(LCount);
      LSmoke := FSmokes[LSmoke].Next;
    end;
    LQuads := LCount * FGenerator.NumQuadsPerParticle(FActiveStages[LActive].Stage);
    LSurface := Default(TParticleSurface);
    // surf.id = 0
    LSurface.StageNum := 0;
    LSurface.MaterialName := FActiveStages[LActive].Stage.Material.GetName;
    SetLength(LSurface.Verts, LQuads * 4);
    LSurface.Bounds.Mins.X := -SMOKE_BOUNDS;
    LSurface.Bounds.Mins.Y := -SMOKE_BOUNDS;
    LSurface.Bounds.Mins.Z := -SMOKE_BOUNDS;
    LSurface.Bounds.Maxs.X := SMOKE_BOUNDS;
    LSurface.Bounds.Maxs.Y := SMOKE_BOUNDS;
    LSurface.Bounds.Maxs.Z := SMOKE_BOUNDS;

    LNumVerts := 0;
    LLast := NO_SMOKE;
    LSmoke := FActiveStages[LActive].Smokes;
    while LSmoke <> NO_SMOKE do
    begin
      LNext := FSmokes[LSmoke].Next;
      LGen.Frac := Fraction(LActive, LSmoke);
      if LGen.Frac >= 1.0 then
      begin
        ReleaseSmoke(LActive, LLast, LSmoke);
        LSmoke := LNext;
        Continue;
      end;
      LGen.Index := FSmokes[LSmoke].Index;
      LGen.Random := FSmokes[LSmoke].Random;
      LGen.Origin := FSmokes[LSmoke].Origin;
      LGen.Axis := FSmokes[LSmoke].Axis;
      LGen.OriginalRandom := LGen.Random;
      LGen.Age := LGen.Frac * FActiveStages[LActive].Stage.ParticleLife;
      LCreated := FGenerator.CreateParticle(FActiveStages[LActive].Stage, LGen, LParticle);
      for LItem := 0 to LCreated - 1 do
        LSurface.Verts[LNumVerts + LItem] := LParticle[LItem];
      Inc(LNumVerts, LCreated);
      if LCreated > 0 then
        Inc(LSurface.NumParticles);
      LLast := LSmoke;
      LSmoke := LNext;
    end;

    if LNumVerts = 0 then
    begin
      // they were all removed
      if FActiveStages[LActive].Smokes = NO_SMOKE then
      begin
        // remove this from the activeStages list
        RemoveActiveStage(LActive);
        Continue;
      end;
    end
    else
    begin
      // build the index list
      SetLength(LSurface.Verts, LNumVerts);
      SetLength(LSurface.Indexes, (LNumVerts div 4) * 6);
      LItem := 0;
      LIndex := 0;
      while LIndex < LNumVerts do
      begin
        LSurface.Indexes[LItem + 0] := LIndex;
        LSurface.Indexes[LItem + 1] := LIndex + 2;
        LSurface.Indexes[LItem + 2] := LIndex + 3;
        LSurface.Indexes[LItem + 3] := LIndex;
        LSurface.Indexes[LItem + 4] := LIndex + 3;
        LSurface.Indexes[LItem + 5] := LIndex + 1;
        Inc(LItem, 6);
        Inc(LIndex, 4);
      end;
      SetLength(ASurfaces, Length(ASurfaces) + 1);
      ASurfaces[High(ASurfaces)] := LSurface;
    end;
    Inc(LActive);
  end;
  Result := True;
end;

function TD3SmokeParticles.NumActiveSmokes: Integer;
begin
  Result := FNumActiveSmokes;
end;

function TD3SmokeParticles.NumFreeSmokes: Integer;
var
  LSmoke: Integer;
begin
  Result := 0;
  LSmoke := FFreeSmokes;
  while LSmoke <> NO_SMOKE do
  begin
    Inc(Result);
    LSmoke := FSmokes[LSmoke].Next;
  end;
end;

function TD3SmokeParticles.NumActiveStages: Integer;
begin
  Result := FNumActiveStages;
end;

procedure TD3SmokeParticles.GetActiveStage(const AIndex: Integer; out AParticle: IDeclParticle;
  out AStageNum: Integer);
begin
  AParticle := FActiveStages[AIndex].Particle;
  AStageNum := FActiveStages[AIndex].StageNum;
end;

function TD3SmokeParticles.ActiveStageSmokes(const AIndex: Integer): TArray<TD3SingleSmoke>;
var
  LSmoke: Integer;
  LItem: TD3SingleSmoke;
begin
  Result := nil;
  LSmoke := FActiveStages[AIndex].Smokes;
  while LSmoke <> NO_SMOKE do
  begin
    LItem.PrivateStartTime := FSmokes[LSmoke].PrivateStartTime;
    LItem.Index := FSmokes[LSmoke].Index;
    LItem.Seed := FSmokes[LSmoke].Random.GetSeed;
    LItem.Origin := FSmokes[LSmoke].Origin;
    LItem.Axis := FSmokes[LSmoke].Axis;
    SetLength(Result, Length(Result) + 1);
    Result[High(Result)] := LItem;
    LSmoke := FSmokes[LSmoke].Next;
  end;
end;

end.
