{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the path an AI would walk                 }
{                                                                              }
{  Port of Doom 3 (id Software): game\ai\AI_pathing.cpp (PathTrace,            }
{  idAI::PredictPath).                                                         }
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
unit DelphiDoom.D3Game.AI.PathPredictor;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Aas.D3.Intf, DelphiDoom.D3Game.Entity;

const
  /// <summary>SE_BLOCKED: the path ends against something</summary>
  D3_SE_BLOCKED = 1 shl 0;
  /// <summary>SE_ENTER_LEDGE_AREA: the path enters an area that is a ledge</summary>
  D3_SE_ENTER_LEDGE_AREA = 1 shl 1;
  /// <summary>SE_ENTER_OBSTACLE: the path enters an area that an obstacle made invalid</summary>
  D3_SE_ENTER_OBSTACLE = 1 shl 2;

type
  /// <summary>predictedPath_t</summary>
  TD3PredictedPath = record
    EndPos: TIdVec3;
    EndVelocity: TIdVec3;
    EndNormal: TIdVec3;
    /// <summary>The <c>D3_SE_</c> event that ended the path; 0 if it ran its time</summary>
    EndEvent: Integer;
    EndTime: Integer;
    /// <summary>What the path ran into; nil for nothing</summary>
    BlockingEntity: TD3Entity;
  end;

  /// <summary>
  ///   idAI::PredictPath: where a body would go in a given time from a start and a velocity, sliding along what it
  ///   hits, stepping up and falling under gravity. With a navigation it first follows the AAS (and can stop on a
  ///   ledge or an obstacle) and then the clip models of the entities; without it only the clip of the game.
  /// </summary>
  // stile-ok: S05 il record del risultato della sola classe
  TD3PathPredictor = class
  strict private
    type
      // pathTrace_t
      TPathTrace = record
        Fraction: Single;
        EndPos: TIdVec3;
        Normal: TIdVec3;
        BlockingEntity: TD3Entity;
      end;
  strict private
    FGame: ID3EntityGame;
    function EntityOf(const ANumber: Integer): TD3Entity;
    function TraceClip(const AEntity: TD3Entity; const AStart, AEnd: TIdVec3; out ATrace: TPathTrace): Boolean;
    function TraceAas(const AEntity: TD3Entity; const AAas: IAasNavigator; const AStart, AEnd: TIdVec3;
      const AStopEvent: Integer; out ATrace: TPathTrace; var APath: TD3PredictedPath): Boolean;
    function PathTrace(const AEntity: TD3Entity; const AAas: IAasNavigator; const AStart, AEnd: TIdVec3;
      const AStopEvent: Integer; out ATrace: TPathTrace; var APath: TD3PredictedPath): Boolean;
  public
    /// <summary>A predictor on the clip and the entities of a game</summary>
    constructor Create(const AGame: ID3EntityGame);
    /// <summary>idAI::PredictPath</summary>
    /// <param name="AEntity">the body that moves: its clip model and the entity that the clip passes over</param>
    /// <param name="AAas">the navigation; nil to follow the clip only</param>
    /// <param name="AStopEvent">the <c>D3_SE_</c> events that end the path</param>
    /// <returns>true if a stop event ended the path</returns>
    function PredictPath(const AEntity: TD3Entity; const AAas: IAasNavigator; const AStart, AVelocity: TIdVec3;
      const ATotalTime, AFrameTime, AStopEvent: Integer; out APath: TD3PredictedPath): Boolean;
  end;

implementation

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.MapFile.Aas.Trace, DelphiDoom.MapFile.Aas.Types,
  DelphiDoom.Collision.Types, DelphiDoom.D3Game.ClipConvert, DelphiDoom.D3Game.ClipModel,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Physics.Intf;

const
  // CONTENTS_SOLID | CONTENTS_MONSTERCLIP | CONTENTS_BODY
  D3_MASK_MONSTERSOLID = $1 or $20000 or $4000000;
  // the push away from a plane
  D3_OVERCLIP: Single = 1.001;
  D3_MAX_FRAME_SLIDE = 5;
  D3_STEP_ATTEMPTS = 3;
  // gravity, step and floor of a body with no navigation (DEFAULT_GRAVITY_VEC3)
  D3_DEFAULT_GRAVITY: Single = 1066.0;
  D3_DEFAULT_STEP_HEIGHT: Single = 14.0;
  D3_DEFAULT_FLOOR_COS: Single = 0.7;
  MILLISECONDS_PER_SECOND = 1000;

constructor TD3PathPredictor.Create(const AGame: ID3EntityGame);
begin
  inherited Create;
  FGame := AGame;
end;

function TD3PathPredictor.EntityOf(const ANumber: Integer): TD3Entity;
begin
  Result := nil;
  if (ANumber >= 0) and (ANumber < D3_MAX_GENTITIES) then
    Result := FGame.GetEntityByNumber(ANumber);
end;

// the clip model of the body against the world and the entities
function TD3PathPredictor.TraceClip(const AEntity: TD3Entity; const AStart, AEnd: TIdVec3;
  out ATrace: TPathTrace): Boolean;
var
  LClip: TCollisionTrace;
  LModel: TD3ClipModel;
begin
  LModel := AEntity.GetPhysics.GetClipModel;
  FGame.GetClip.Translation(LClip, TD3ClipConvert.ToGeo(AStart), TD3ClipConvert.ToGeo(AEnd), LModel, LModel.Axis,
    D3_MASK_MONSTERSOLID, AEntity);
  ATrace.Fraction := LClip.Fraction;
  ATrace.EndPos := TD3ClipConvert.ToId(LClip.EndPos);
  ATrace.Normal.Zero;
  ATrace.BlockingEntity := nil;
  if LClip.Fraction < 1.0 then
  begin
    ATrace.Normal := TD3ClipConvert.ToId(LClip.C.Normal);
    ATrace.BlockingEntity := EntityOf(LClip.C.EntityNum);
  end;
  Result := False;
end;

// the navigation up to what blocks it, then the entities on that stretch; true if a stop event happened
function TD3PathPredictor.TraceAas(const AEntity: TD3Entity; const AAas: IAasNavigator; const AStart, AEnd: TIdVec3;
  const AStopEvent: Integer; out ATrace: TPathTrace; var APath: TD3PredictedPath): Boolean;
var
  LAasTrace: TAasTrace;
  LClip: TCollisionTrace;
  LModel: TD3ClipModel;
begin
  Result := False;
  LAasTrace := TAasTrace.Init;
  LAasTrace.GetOutOfSolid := True;
  if (AStopEvent and D3_SE_ENTER_LEDGE_AREA) <> 0 then
    LAasTrace.Flags := LAasTrace.Flags or AREA_LEDGE;
  if (AStopEvent and D3_SE_ENTER_OBSTACLE) <> 0 then
    LAasTrace.TravelFlags := LAasTrace.TravelFlags or TFL_INVALID;
  AAas.Trace(LAasTrace, TD3ClipConvert.ToGeo(AStart), TD3ClipConvert.ToGeo(AEnd));

  LModel := AEntity.GetPhysics.GetClipModel;
  FGame.GetClip.TranslationEntities(LClip, TD3ClipConvert.ToGeo(AStart), LAasTrace.EndPos, LModel, LModel.Axis,
    D3_MASK_MONSTERSOLID, AEntity);
  if LClip.Fraction < 1.0 then
  begin
    ATrace.Fraction := LClip.Fraction;
    ATrace.EndPos := TD3ClipConvert.ToId(LClip.EndPos);
    ATrace.Normal := TD3ClipConvert.ToId(LClip.C.Normal);
    ATrace.BlockingEntity := EntityOf(LClip.C.EntityNum);
    Exit;
  end;

  ATrace.Fraction := LAasTrace.Fraction;
  ATrace.EndPos := TD3ClipConvert.ToId(LAasTrace.EndPos);
  ATrace.Normal := TD3ClipConvert.ToId(AAas.GetPlane(LAasTrace.PlaneNum).Normal);
  ATrace.BlockingEntity := EntityOf(D3_ENTITYNUM_WORLD);
  if LAasTrace.Fraction >= 1.0 then
    Exit;
  if ((AStopEvent and D3_SE_ENTER_LEDGE_AREA) <> 0) and
    ((AAas.AreaFlags(LAasTrace.BlockingAreaNum) and AREA_LEDGE) <> 0) then
    APath.EndEvent := D3_SE_ENTER_LEDGE_AREA
  else if ((AStopEvent and D3_SE_ENTER_OBSTACLE) <> 0) and
    ((AAas.AreaTravelFlags(LAasTrace.BlockingAreaNum) and TFL_INVALID) <> 0) then
    APath.EndEvent := D3_SE_ENTER_OBSTACLE
  else
    Exit;
  APath.EndPos := ATrace.EndPos;
  APath.EndNormal := ATrace.Normal;
  APath.BlockingEntity := ATrace.BlockingEntity;
  Result := True;
end;

// PathTrace of the original: true if a stop event was triggered
function TD3PathPredictor.PathTrace(const AEntity: TD3Entity; const AAas: IAasNavigator; const AStart, AEnd: TIdVec3;
  const AStopEvent: Integer; out ATrace: TPathTrace; var APath: TD3PredictedPath): Boolean;
begin
  ATrace := Default(TPathTrace);
  if Assigned(AAas) and Assigned(AAas.GetSettings) then
    Result := TraceAas(AEntity, AAas, AStart, AEnd, AStopEvent, ATrace, APath)
  else
    Result := TraceClip(AEntity, AStart, AEnd, ATrace);
  if (not Result) and (ATrace.Fraction >= 1.0) then
    ATrace.BlockingEntity := nil;
end;

function TD3PathPredictor.PredictPath(const AEntity: TD3Entity; const AAas: IAasNavigator; const AStart,
  AVelocity: TIdVec3; const ATotalTime, AFrameTime, AStopEvent: Integer; out APath: TD3PredictedPath): Boolean;
var
  LFrame, LSlide, LStep, LFrameCount, LCurrentFrameTime: Integer;
  LDelta, LCurrentStart, LCurrentEnd, LCurrentVelocity, LLastEnd, LStepUp, LTemporaryStart: TIdVec3;
  LGravity, LGravityDir, LInvGravityDir, LLine: TIdVec3;
  LMaxStepHeight, LMinFloorCos: Single;
  LTrace: TPathTrace;
begin
  if Assigned(AAas) and Assigned(AAas.GetSettings) then
  begin
    LGravity := TD3ClipConvert.ToId(AAas.GetSettings.Gravity);
    LGravityDir := TD3ClipConvert.ToId(AAas.GetSettings.GravityDir);
    LInvGravityDir := TD3ClipConvert.ToId(AAas.GetSettings.InvGravityDir);
    LMaxStepHeight := AAas.GetSettings.MaxStepHeight;
    LMinFloorCos := AAas.GetSettings.MinFloorCos;
  end
  else
  begin
    LGravity := TIdVec3.Create(0, 0, -D3_DEFAULT_GRAVITY);
    LGravityDir := TIdVec3.Create(0, 0, -1);
    LInvGravityDir := TIdVec3.Create(0, 0, 1);
    LMaxStepHeight := D3_DEFAULT_STEP_HEIGHT;
    LMinFloorCos := D3_DEFAULT_FLOOR_COS;
  end;

  APath := Default(TD3PredictedPath);
  APath.EndPos := AStart;
  APath.EndVelocity := AVelocity;
  LCurrentStart := AStart;
  LCurrentVelocity := AVelocity;
  LLastEnd.Zero;
  LStepUp.Zero;
  LTrace := Default(TPathTrace);

  LFrameCount := (ATotalTime + AFrameTime - 1) div AFrameTime;
  LCurrentFrameTime := AFrameTime;
  for LFrame := 0 to LFrameCount - 1 do
  begin
    if LFrame = LFrameCount - 1 then
      LCurrentFrameTime := ATotalTime - LFrame * LCurrentFrameTime;
    LDelta := LCurrentVelocity * (LCurrentFrameTime * 0.001);
    APath.EndVelocity := LCurrentVelocity;
    APath.EndTime := LFrame * AFrameTime;

    // allow sliding along a few surfaces per frame
    LSlide := 0;
    while LSlide < D3_MAX_FRAME_SLIDE do
    begin
      // allow stepping up three times per frame
      for LStep := 0 to D3_STEP_ATTEMPTS - 1 do
      begin
        LCurrentEnd := LCurrentStart + LDelta;
        if PathTrace(AEntity, AAas, LCurrentStart, LCurrentEnd, AStopEvent, LTrace, APath) then
          Exit(True);

        if LStep > 0 then
        begin
          // step down at the end point
          LTemporaryStart := LTrace.EndPos;
          LCurrentEnd := LTemporaryStart - LStepUp;
          if PathTrace(AEntity, AAas, LTemporaryStart, LCurrentEnd, AStopEvent, LTrace, APath) then
            Exit(True);

          // not moved any further than without stepping up, or not on a floor surface
          LLine := LLastEnd - AStart;
          if (LLine.LengthSqr > (LTrace.EndPos - AStart).LengthSqr - 0.1) or
            ((LTrace.Normal * LInvGravityDir) < LMinFloorCos) then
          begin
            if (AStopEvent and D3_SE_BLOCKED) <> 0 then
            begin
              APath.EndPos := LLastEnd;
              APath.EndEvent := D3_SE_BLOCKED;
              Exit(True);
            end;
            LCurrentStart := LLastEnd;
            Break;
          end;
        end;

        APath.EndNormal := LTrace.Normal;
        APath.BlockingEntity := LTrace.BlockingEntity;

        // the trace is not blocked, or is blocked by a floor surface
        if (LTrace.Fraction >= 1.0) or ((LTrace.Normal * LInvGravityDir) > LMinFloorCos) then
        begin
          LCurrentStart := LTrace.EndPos;
          Break;
        end;

        LLastEnd := LTrace.EndPos;

        // step up
        LStepUp := LInvGravityDir * LMaxStepHeight;
        if PathTrace(AEntity, AAas, LCurrentStart, LCurrentStart + LStepUp, AStopEvent, LTrace, APath) then
          Exit(True);
        LStepUp := LStepUp * LTrace.Fraction;
        LCurrentStart := LTrace.EndPos;
      end;

      if LTrace.Fraction >= 1.0 then
        Break;

      LDelta.ProjectOntoPlane(LTrace.Normal, D3_OVERCLIP);
      LCurrentVelocity.ProjectOntoPlane(LTrace.Normal, D3_OVERCLIP);

      if (AStopEvent and D3_SE_BLOCKED) <> 0 then
      begin
        // going backwards
        if ((LCurrentVelocity - LGravityDir * (LGravityDir * LCurrentVelocity)) *
          (AVelocity - LGravityDir * (LGravityDir * AVelocity))) < 0.0 then
        begin
          APath.EndPos := LCurrentStart;
          APath.EndEvent := D3_SE_BLOCKED;
          Exit(True);
        end;
      end;
      Inc(LSlide);
    end;

    if (LSlide >= D3_MAX_FRAME_SLIDE) and ((AStopEvent and D3_SE_BLOCKED) <> 0) then
    begin
      APath.EndPos := LCurrentStart;
      APath.EndEvent := D3_SE_BLOCKED;
      Exit(True);
    end;

    // add gravity
    LCurrentVelocity := LCurrentVelocity + LGravity * (AFrameTime * 0.001);
  end;

  APath.EndTime := ATotalTime;
  APath.EndVelocity := LCurrentVelocity;
  APath.EndPos := LCurrentStart;
  APath.EndEvent := 0;
  Result := False;
end;

end.
