{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer without OpenGL - the views through a portal  }
{  or a mirror                                                                 }
{                                                                              }
{  R_PlaneForSurface, R_GetPortalOrientations, IsMirror, SurfIsOffscreen,      }
{  R_MirrorPoint, R_MirrorVector and R_MirrorViewBySurface of                  }
{  renderer\tr_main.c, and the clip plane of RB_BeginDrawingView              }
{  (tr_backend.c). Every float operation of the original goes through a local }
{  Single. Based on the Quake III Arena GPL Source Code (id Software).         }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU       }
{  General Public License, version 2 or (at your option) any later version.   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.View.Portal;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  System.SysUtils, DelphiDoom.Collision.Q3.Types, DelphiDoom.MapFile.Bsp.RenderTypes, DelphiDoom.Q3Render.Intf,
  DelphiDoom.Q3Render.Scene.Types;

type
  /// <summary>orientation_t: a point and three axes</summary>
  TQ3PortalOrientation = record
    Origin: TQ3Vec3;
    Axis: array[0..2] of TQ3Vec3;
  end;

  /// <summary>The plane that the backend gives to glClipPlane for a view through a portal (plane2 of the C)</summary>
  TQ3PortalClipPlane = array[0..3] of Double;

  /// <summary>Why a portal surface did not give a view (the counters of TQ3PortalView)</summary>
  TQ3PortalViewStats = record // stile-ok: S05 i record dei risultati della sola TQ3PortalView
    /// <summary>The view that was asked for is itself through a portal: no recursion</summary>
    Recursive: Integer;
    /// <summary>r_noportals or r_fastsky 1</summary>
    Disabled: Integer;
    /// <summary>SurfIsOffscreen: outside the frustum, every triangle backfaced or past the range</summary>
    Offscreen: Integer;
    /// <summary>No RT_PORTALSURFACE entity within 64 units of the plane</summary>
    NoPortalEntity: Integer;
    /// <summary>
    ///   The surface is not a face nor a triangle soup: it has no points here (the C tessellates it), so it counts
    ///   as off the screen
    /// </summary>
    NotTessellated: Integer;
    /// <summary>Views made</summary>
    Views: Integer;
  end;

  /// <summary>
  ///   The views through the surfaces whose shader sorts as SS_PORTAL: the plane of the surface, the portal entity
  ///   that cgame put near it (RT_PORTALSURFACE: a mirror when its two origins are the same, a camera otherwise), the
  ///   test that the surface is on the screen and the parameters of the mirrored view
  /// </summary>
  /// <remarks>
  ///   The points of a surface (what SurfIsOffscreen asks RB_BeginSurface and rb_surfaceTable for) are known for the
  ///   faces and the triangle soups of the world; any other kind (grid, poly, md3, sprite) has none here and is off
  ///   the screen (counted in Stats.NotTessellated). The normals are the ones RB_SurfaceFace and
  ///   RB_SurfaceTriangles write (every shader of 1.32 has needsNormal set)
  /// </remarks>
  TQ3PortalView = class
  strict private
    FWorld: IQ3RenderWorld;
    FShaders: IQ3ShaderTable;
    FSettings: TQ3RenderSettings;
    FSurfaces: TArray<TQ3WorldSurface>;
    FFaces: TArray<TBspFaceSurface>;
    FTriangles: TArray<TBspTriangleSurface>;
    FStats: TQ3PortalViewStats;
    class function Subtract(const AFirst, ASecond: TQ3Vec3): TQ3Vec3; static;
    class function Dot(const AFirst, ASecond: TQ3Vec3): Single; static;
    class function PlaneFromPoints(const AFirst, ASecond, AThird: TQ3Vec3; out APlane: TQ3Plane): Boolean; static;
    class procedure LocalNormalToWorld(const ALocal: TQ3Vec3; const AOrientation: TQ3ViewOrientation;
      out AWorld: TQ3Vec3); static;
    function SurfacePoints(const ASurface: TQ3SurfaceRef; out APoints, ANormals: TArray<TQ3Vec3>;
      out AIndexes: TArray<Integer>): Boolean;
    function FindPortalEntity(const ADrawSurf: TQ3DrawSurf; AEntityNumber: Integer; const AView: TQ3FrontViewParms;
      const AEntities: TArray<TQ3RefEntity>; const APolys: TArray<TQ3ScenePoly>; out AOriginalPlane,
      APlane: TQ3Plane): Integer;
  public
    /// <summary>The world (nil: no surface of the world is known), the shader table and the cvars</summary>
    constructor Create(const AWorld: IQ3RenderWorld; const AShaders: IQ3ShaderTable;
      const ASettings: TQ3RenderSettings);
    /// <summary>R_PlaneForSurface: the plane of a face, a triangle soup or a poly; (1, 0, 0) and 0 for the rest</summary>
    function PlaneForSurface(const ASurface: TQ3SurfaceRef; const APolys: TArray<TQ3ScenePoly>): TQ3Plane;
    /// <summary>
    ///   R_GetPortalOrientations: False when no portal entity is near the plane of the surface; otherwise the
    ///   orientation of the surface and of the camera, the point the PVS of the view is taken from and whether the
    ///   portal is a mirror
    /// </summary>
    function GetPortalOrientations(const ADrawSurf: TQ3DrawSurf; AEntityNumber: Integer;
      const AView: TQ3FrontViewParms; const ARefDef: TQ3RefDef; const AEntities: TArray<TQ3RefEntity>;
      const APolys: TArray<TQ3ScenePoly>; out ASurface, ACamera: TQ3PortalOrientation; var APvsOrigin: TQ3Vec3;
      out AMirror: Boolean): Boolean;
    /// <summary>IsMirror of tr_main.c: the first portal entity near the plane has its two origins the same</summary>
    function IsMirror(const ADrawSurf: TQ3DrawSurf; AEntityNumber: Integer; const AView: TQ3FrontViewParms;
      const AEntities: TArray<TQ3RefEntity>; const APolys: TArray<TQ3ScenePoly>): Boolean;
    /// <summary>
    ///   SurfIsOffscreen: every point outside one plane of the clip space, every triangle backfaced, or (not a
    ///   mirror) the nearest vertex farther than the portalRange of the shader
    /// </summary>
    function SurfIsOffscreen(const ADrawSurf: TQ3DrawSurf; const AView: TQ3FrontViewParms;
      const AEntities: TArray<TQ3RefEntity>; const APolys: TArray<TQ3ScenePoly>): Boolean;
    /// <summary>R_TransformModelToClip: the point in the coordinates of the eye and of the clip space</summary>
    class procedure TransformModelToClip(const APoint: TQ3Vec3; const AModelMatrix, AProjectionMatrix: array of Single;
      out AEye, AClip: array of Single); static;
    /// <summary>R_MirrorPoint</summary>
    class function MirrorPoint(const APoint: TQ3Vec3; const ASurface, ACamera: TQ3PortalOrientation): TQ3Vec3; static;
    /// <summary>R_MirrorVector</summary>
    class function MirrorVector(const AVector: TQ3Vec3; const ASurface, ACamera: TQ3PortalOrientation): TQ3Vec3;
      static;
    /// <summary>
    ///   R_MirrorViewBySurface up to the call of R_RenderView: True when the surface gives a view, with its parameters
    ///   in ANewView (isPortal, isMirror, the mirrored viewer, the PVS origin and the portal plane). A view that is
    ///   itself through a portal gives none (no recursion)
    /// </summary>
    function MirrorViewBySurface(const ADrawSurf: TQ3DrawSurf; AEntityNumber: Integer;
      const AView: TQ3FrontViewParms; const ARefDef: TQ3RefDef; const AEntities: TArray<TQ3RefEntity>;
      const APolys: TArray<TQ3ScenePoly>; out ANewView: TQ3FrontViewParms): Boolean;
    /// <summary>
    ///   The plane of RB_BeginDrawingView for glClipPlane: the portal plane in the coordinates of the eye (the C
    ///   computes it in float and keeps it in doubles)
    /// </summary>
    class function ClipPlane(const AView: TQ3FrontViewParms): TQ3PortalClipPlane; static;
    /// <summary>What happened to the portal surfaces asked about</summary>
    property Stats: TQ3PortalViewStats read FStats;
  end;

implementation

uses
  DelphiDoom.Collision.Q3.Math, DelphiDoom.Collision.Q3.VectorMath, DelphiDoom.Decl.Q3Shader.Types,
  DelphiDoom.Q3Render.Draw.List, DelphiDoom.Q3Render.View.Setup;

const
  // the distance of a portal entity from the plane of its surface
  PortalEntityRange: Single = 64;
  // float shortest = 100000000
  FarthestShortest: Single = 100000000;
  Thousand: Single = 1000.0;
  BobbingRate: Single = 0.003;
  BobbingScale: Single = 4;

constructor TQ3PortalView.Create(const AWorld: IQ3RenderWorld; const AShaders: IQ3ShaderTable;
  const ASettings: TQ3RenderSettings);
begin
  inherited Create;
  if not Assigned(AShaders) then
    raise EArgumentNilException.Create('AShaders');
  FWorld := AWorld;
  FShaders := AShaders;
  FSettings := ASettings;
  if Assigned(AWorld) then
  begin
    FSurfaces := AWorld.GetSurfaces;
    FFaces := AWorld.GetFaces;
    FTriangles := AWorld.GetTriangleSurfaces;
  end;
end;

// VectorSubtract: 0 - x is +0 for a zero, -x would be -0
class function TQ3PortalView.Subtract(const AFirst, ASecond: TQ3Vec3): TQ3Vec3;
begin
  Result[0] := AFirst[0] - ASecond[0];
  Result[1] := AFirst[1] - ASecond[1];
  Result[2] := AFirst[2] - ASecond[2];
end;

class function TQ3PortalView.Dot(const AFirst, ASecond: TQ3Vec3): Single;
begin
  Result := TQ3VectorMath.Dot(AFirst, ASecond);
end;

class function TQ3PortalView.PlaneFromPoints(const AFirst, ASecond, AThird: TQ3Vec3; out APlane: TQ3Plane): Boolean;
var
  LFirstEdge, LSecondEdge: TQ3Vec3;
begin
  APlane := Default(TQ3Plane);
  LFirstEdge := Subtract(ASecond, AFirst);
  LSecondEdge := Subtract(AThird, AFirst);
  APlane.Normal := TQ3VectorMath.Cross(LSecondEdge, LFirstEdge);
  // a degenerate triangle: the C leaves plane[3] as it was (an uninitialized local), here 0
  if TQ3VectorMath.Normalize(APlane.Normal) = 0 then
    Exit(False);
  APlane.Dist := Dot(AFirst, APlane.Normal);
  Result := True;
end;

class procedure TQ3PortalView.LocalNormalToWorld(const ALocal: TQ3Vec3; const AOrientation: TQ3ViewOrientation;
  out AWorld: TQ3Vec3);
var
  LAxis: Integer;
  LSum, LTerm: Single;
begin
  for LAxis := 0 to 2 do
  begin
    LSum := ALocal[0] * AOrientation.Axis[0][LAxis];
    LTerm := ALocal[1] * AOrientation.Axis[1][LAxis];
    LSum := LSum + LTerm;
    LTerm := ALocal[2] * AOrientation.Axis[2][LAxis];
    AWorld[LAxis] := LSum + LTerm;
  end;
end;

class procedure TQ3PortalView.TransformModelToClip(const APoint: TQ3Vec3; const AModelMatrix,
  AProjectionMatrix: array of Single; out AEye, AClip: array of Single);
var
  LIndex: Integer;
  LSum, LTerm: Single;
begin
  for LIndex := 0 to 3 do
  begin
    LSum := APoint[0] * AModelMatrix[LIndex];
    LTerm := APoint[1] * AModelMatrix[LIndex + 4];
    LSum := LSum + LTerm;
    LTerm := APoint[2] * AModelMatrix[LIndex + 8];
    LSum := LSum + LTerm;
    AEye[LIndex] := LSum + AModelMatrix[LIndex + 12];
  end;
  for LIndex := 0 to 3 do
  begin
    LSum := AEye[0] * AProjectionMatrix[LIndex];
    LTerm := AEye[1] * AProjectionMatrix[LIndex + 4];
    LSum := LSum + LTerm;
    LTerm := AEye[2] * AProjectionMatrix[LIndex + 8];
    LSum := LSum + LTerm;
    LTerm := AEye[3] * AProjectionMatrix[LIndex + 12];
    AClip[LIndex] := LSum + LTerm;
  end;
end;

function TQ3PortalView.PlaneForSurface(const ASurface: TQ3SurfaceRef; const APolys: TArray<TQ3ScenePoly>): TQ3Plane;
var
  LData, LIndex: Integer;
  LPoints: array[0..2] of TQ3Vec3;
  LAxis: Integer;
begin
  Result := Default(TQ3Plane);
  Result.Normal[0] := 1;
  case ASurface.Kind of
    skFace, skTriangles:
      begin
        if (ASurface.Index < 0) or (ASurface.Index > High(FSurfaces)) then
          Exit;
        LData := FSurfaces[ASurface.Index].DataIndex;
        if ASurface.Kind = skFace then
        begin
          if (LData < 0) or (LData > High(FFaces)) then
            Exit;
          for LAxis := 0 to 2 do
            Result.Normal[LAxis] := FFaces[LData].PlaneNormal[LAxis];
          Result.Dist := FFaces[LData].PlaneDist;
          Result.PlaneType := FFaces[LData].PlaneType;
          Result.SignBits := FFaces[LData].PlaneSignBits;
        end
        else
        begin
          if (LData < 0) or (LData > High(FTriangles)) or (Length(FTriangles[LData].Indexes) < 3) then
            Exit;
          for LIndex := 0 to 2 do
            for LAxis := 0 to 2 do
              LPoints[LIndex][LAxis] := FTriangles[LData].Verts[FTriangles[LData].Indexes[LIndex]].Xyz[LAxis];
          PlaneFromPoints(LPoints[0], LPoints[1], LPoints[2], Result);
        end;
      end;
    skPoly:
      begin
        if (ASurface.Index < 0) or (ASurface.Index > High(APolys)) or (Length(APolys[ASurface.Index].Verts) < 3) then
          Exit;
        for LIndex := 0 to 2 do
          LPoints[LIndex] := APolys[ASurface.Index].Verts[LIndex].Xyz;
        PlaneFromPoints(LPoints[0], LPoints[1], LPoints[2], Result);
      end;
  end;
end;

// the plane of the surface (rotated by its entity) and the first portal entity within 64 units of the unrotated
// plane; -1 when there is none
function TQ3PortalView.FindPortalEntity(const ADrawSurf: TQ3DrawSurf; AEntityNumber: Integer;
  const AView: TQ3FrontViewParms; const AEntities: TArray<TQ3RefEntity>; const APolys: TArray<TQ3ScenePoly>;
  out AOriginalPlane, APlane: TQ3Plane): Integer;
var
  LOrientation: TQ3ViewOrientation;
  LIndex: Integer;
  LDistance: Single;
begin
  AOriginalPlane := PlaneForSurface(ADrawSurf.Surface, APolys);
  if (AEntityNumber <> Q3_ENTITYNUM_WORLD) and (AEntityNumber >= 0) and (AEntityNumber <= High(AEntities)) then
  begin
    // the orientation of the entity; the plane is rotated, but the unrotated one is kept to match the entities
    TQ3ViewSetup.RotateForEntity(AEntities[AEntityNumber], AView, LOrientation);
    APlane := AOriginalPlane;
    LocalNormalToWorld(AOriginalPlane.Normal, LOrientation, APlane.Normal);
    LDistance := Dot(APlane.Normal, LOrientation.Origin);
    APlane.Dist := AOriginalPlane.Dist + LDistance;
    // the original plane is translated
    LDistance := Dot(AOriginalPlane.Normal, LOrientation.Origin);
    AOriginalPlane.Dist := AOriginalPlane.Dist + LDistance;
  end
  else
    APlane := AOriginalPlane;
  for LIndex := 0 to High(AEntities) do
  begin
    if AEntities[LIndex].ReType <> RT_PORTALSURFACE then
      Continue;
    LDistance := Dot(AEntities[LIndex].Origin, AOriginalPlane.Normal);
    LDistance := LDistance - AOriginalPlane.Dist;
    if (LDistance > PortalEntityRange) or (LDistance < -PortalEntityRange) then
      Continue;
    Exit(LIndex);
  end;
  Result := -1;
end;

function TQ3PortalView.GetPortalOrientations(const ADrawSurf: TQ3DrawSurf; AEntityNumber: Integer;
  const AView: TQ3FrontViewParms; const ARefDef: TQ3RefDef; const AEntities: TArray<TQ3RefEntity>;
  const APolys: TArray<TQ3ScenePoly>; out ASurface, ACamera: TQ3PortalOrientation; var APvsOrigin: TQ3Vec3;
  out AMirror: Boolean): Boolean;
var
  LOriginalPlane, LPlane: TQ3Plane;
  LNumber, LAxis: Integer;
  LEntity: TQ3RefEntity;
  LDistance, LTerm: Single;
  LTransformed, LZero: TQ3Vec3;
  LAngle: Double;
begin
  ASurface := Default(TQ3PortalOrientation);
  ACamera := Default(TQ3PortalOrientation);
  AMirror := False;
  LNumber := FindPortalEntity(ADrawSurf, AEntityNumber, AView, AEntities, APolys, LOriginalPlane, LPlane);
  ASurface.Axis[0] := LPlane.Normal;
  ASurface.Axis[1] := TQ3VectorMath.PerpendicularVector(ASurface.Axis[0]);
  ASurface.Axis[2] := TQ3VectorMath.Cross(ASurface.Axis[0], ASurface.Axis[1]);
  // without a portal entity nothing is drawn: the server has not sent the entities of the other side
  if LNumber < 0 then
    Exit(False);
  LEntity := AEntities[LNumber];
  APvsOrigin := LEntity.OldOrigin;
  LZero := Default(TQ3Vec3);
  // just a mirror: no camera point
  if (LEntity.OldOrigin[0] = LEntity.Origin[0]) and (LEntity.OldOrigin[1] = LEntity.Origin[1]) and
    (LEntity.OldOrigin[2] = LEntity.Origin[2]) then
  begin
    ASurface.Origin := TQ3VectorMath.Scale(LPlane.Normal, LPlane.Dist);
    ACamera.Origin := ASurface.Origin;
    ACamera.Axis[0] := Subtract(LZero, ASurface.Axis[0]);
    ACamera.Axis[1] := ASurface.Axis[1];
    ACamera.Axis[2] := ASurface.Axis[2];
    AMirror := True;
    Exit(True);
  end;
  // the origin of the entity projected on the plane: the point to rotate around
  LDistance := Dot(LEntity.Origin, LPlane.Normal);
  LDistance := LDistance - LPlane.Dist;
  ASurface.Origin := TQ3VectorMath.MultiplyAdd(LEntity.Origin, -LDistance, ASurface.Axis[0]);
  // the camera
  ACamera.Origin := LEntity.OldOrigin;
  for LAxis := 0 to 2 do
    ACamera.Axis[LAxis] := LEntity.Axis[LAxis];
  ACamera.Axis[0] := Subtract(LZero, ACamera.Axis[0]);
  ACamera.Axis[1] := Subtract(LZero, ACamera.Axis[1]);
  LDistance := 0;
  if LEntity.OldFrame <> 0 then
  begin
    if LEntity.Frame <> 0 then
    begin
      // continuous rotation: (time / 1000.0f) * frame, the time made a float first
      LTerm := ARefDef.Time;
      LDistance := LTerm / Thousand;
      LTerm := LEntity.Frame;
      LDistance := LDistance * LTerm;
    end
    else
    begin
      // bobbing rotation, with skinNum the offset: sin of a float, kept in a float
      LTerm := ARefDef.Time;
      LTerm := LTerm * BobbingRate;
      LAngle := Sin(Double(LTerm));
      LDistance := LAngle;
      LDistance := LDistance * BobbingScale;
      LTerm := LEntity.SkinNum;
      LDistance := LTerm + LDistance;
    end;
  end
  else if LEntity.SkinNum <> 0 then
    LDistance := LEntity.SkinNum;
  if (LEntity.OldFrame <> 0) or (LEntity.SkinNum <> 0) then
  begin
    LTransformed := ACamera.Axis[1];
    ACamera.Axis[1] := TQ3VectorMath.RotatePointAroundVector(ACamera.Axis[0], LTransformed, LDistance);
    ACamera.Axis[2] := TQ3VectorMath.Cross(ACamera.Axis[0], ACamera.Axis[1]);
  end;
  Result := True;
end;

function TQ3PortalView.IsMirror(const ADrawSurf: TQ3DrawSurf; AEntityNumber: Integer; const AView: TQ3FrontViewParms;
  const AEntities: TArray<TQ3RefEntity>; const APolys: TArray<TQ3ScenePoly>): Boolean;
var
  LOriginalPlane, LPlane: TQ3Plane;
  LNumber: Integer;
begin
  LNumber := FindPortalEntity(ADrawSurf, AEntityNumber, AView, AEntities, APolys, LOriginalPlane, LPlane);
  if LNumber < 0 then
    Exit(False);
  Result := (AEntities[LNumber].OldOrigin[0] = AEntities[LNumber].Origin[0]) and
    (AEntities[LNumber].OldOrigin[1] = AEntities[LNumber].Origin[1]) and
    (AEntities[LNumber].OldOrigin[2] = AEntities[LNumber].Origin[2]);
end;

function TQ3PortalView.SurfacePoints(const ASurface: TQ3SurfaceRef; out APoints, ANormals: TArray<TQ3Vec3>;
  out AIndexes: TArray<Integer>): Boolean;
var
  LData, LIndex, LAxis: Integer;
begin
  APoints := nil;
  ANormals := nil;
  AIndexes := nil;
  if (not (ASurface.Kind in [skFace, skTriangles])) or (ASurface.Index < 0) or (ASurface.Index > High(FSurfaces)) then
    Exit(False);
  LData := FSurfaces[ASurface.Index].DataIndex;
  if ASurface.Kind = skFace then
  begin
    if (LData < 0) or (LData > High(FFaces)) then
      Exit(False);
    // RB_SurfaceFace: the plane normal for every point
    SetLength(APoints, Length(FFaces[LData].Points));
    SetLength(ANormals, Length(APoints));
    for LIndex := 0 to High(APoints) do
      for LAxis := 0 to 2 do
      begin
        APoints[LIndex][LAxis] := FFaces[LData].Points[LIndex].Xyz[LAxis];
        ANormals[LIndex][LAxis] := FFaces[LData].PlaneNormal[LAxis];
      end;
    AIndexes := Copy(FFaces[LData].Indexes);
  end
  else
  begin
    if (LData < 0) or (LData > High(FTriangles)) then
      Exit(False);
    // RB_SurfaceTriangles: the normals of the vertexes
    SetLength(APoints, Length(FTriangles[LData].Verts));
    SetLength(ANormals, Length(APoints));
    for LIndex := 0 to High(APoints) do
      for LAxis := 0 to 2 do
      begin
        APoints[LIndex][LAxis] := FTriangles[LData].Verts[LIndex].Xyz[LAxis];
        ANormals[LIndex][LAxis] := FTriangles[LData].Verts[LIndex].Normal[LAxis];
      end;
    AIndexes := Copy(FTriangles[LData].Indexes);
  end;
  Result := True;
end;

function TQ3PortalView.SurfIsOffscreen(const ADrawSurf: TQ3DrawSurf; const AView: TQ3FrontViewParms;
  const AEntities: TArray<TQ3RefEntity>; const APolys: TArray<TQ3ScenePoly>): Boolean;
var
  LEntityNumber, LSortedShader, LFog, LDlight: Integer;
  LWorldView: TQ3FrontViewParms;
  LWorld: TQ3ViewOrientation;
  LPoints, LNormals: TArray<TQ3Vec3>;
  LIndexes: TArray<Integer>;
  LEye, LClip: array[0..3] of Single;
  LIndex, LAxis, LTriangles: Integer;
  LPointFlags, LPointAnd: Cardinal;
  LNormal: TQ3Vec3;
  LShortest, LLength, LRange: Single;
  LEntry: TQ3ShaderEntry;
begin
  // R_RotateForViewer: the world orientation, also for a surface of an entity
  LWorldView := AView;
  TQ3ViewSetup.RotateForViewer(LWorldView, LWorld);
  TQ3DrawList.Decompose(ADrawSurf.Sort, LEntityNumber, LSortedShader, LFog, LDlight);
  if not SurfacePoints(ADrawSurf.Surface, LPoints, LNormals, LIndexes) then
  begin
    // tess stays empty: pointAnd keeps every bit and the surface is rejected
    Inc(FStats.NotTessellated);
    Exit(True);
  end;
  // pointOr of the C is computed and never read
  LPointAnd := not Cardinal(0);
  for LIndex := 0 to High(LPoints) do
  begin
    LPointFlags := 0;
    TransformModelToClip(LPoints[LIndex], LWorld.ModelMatrix, AView.ProjectionMatrix, LEye, LClip);
    for LAxis := 0 to 2 do
      if LClip[LAxis] >= LClip[3] then
        LPointFlags := LPointFlags or (Cardinal(1) shl (LAxis * 2))
      else if LClip[LAxis] <= -LClip[3] then
        LPointFlags := LPointFlags or (Cardinal(1) shl (LAxis * 2 + 1));
    LPointAnd := LPointAnd and LPointFlags;
  end;
  // trivially rejected
  if LPointAnd <> 0 then
    Exit(True);
  // backfaced, and the distance to the nearest vertex for the range of the portal (the range of a vertex, not of
  // the surface: good enough for the portals of the game)
  LShortest := FarthestShortest;
  LTriangles := Length(LIndexes) div 3;
  LIndex := 0;
  while LIndex < Length(LIndexes) do
  begin
    LNormal := Subtract(LPoints[LIndexes[LIndex]], AView.Orientation.Origin);
    LLength := TQ3VectorMath.LengthSquared(LNormal);
    if LLength < LShortest then
      LShortest := LLength;
    if Dot(LNormal, LNormals[LIndexes[LIndex]]) >= 0 then
      Dec(LTriangles);
    Inc(LIndex, 3);
  end;
  if LTriangles = 0 then
    Exit(True);
  // a mirror has no fade over distance
  if IsMirror(ADrawSurf, LEntityNumber, AView, AEntities, APolys) then
    Exit(False);
  LEntry := FShaders.GetSortedEntry(LSortedShader);
  LRange := LEntry.Data.PortalRange;
  LRange := LRange * LRange;
  Result := LShortest > LRange;
end;

class function TQ3PortalView.MirrorPoint(const APoint: TQ3Vec3; const ASurface,
  ACamera: TQ3PortalOrientation): TQ3Vec3;
var
  LLocal, LTransformed: TQ3Vec3;
  LIndex: Integer;
  LDistance: Single;
begin
  LLocal := Subtract(APoint, ASurface.Origin);
  LTransformed := Default(TQ3Vec3);
  for LIndex := 0 to 2 do
  begin
    LDistance := Dot(LLocal, ASurface.Axis[LIndex]);
    LTransformed := TQ3VectorMath.MultiplyAdd(LTransformed, LDistance, ACamera.Axis[LIndex]);
  end;
  Result := TQ3VectorMath.Add(LTransformed, ACamera.Origin);
end;

class function TQ3PortalView.MirrorVector(const AVector: TQ3Vec3; const ASurface,
  ACamera: TQ3PortalOrientation): TQ3Vec3;
var
  LIndex: Integer;
  LDistance: Single;
begin
  Result := Default(TQ3Vec3);
  for LIndex := 0 to 2 do
  begin
    LDistance := Dot(AVector, ASurface.Axis[LIndex]);
    Result := TQ3VectorMath.MultiplyAdd(Result, LDistance, ACamera.Axis[LIndex]);
  end;
end;

function TQ3PortalView.MirrorViewBySurface(const ADrawSurf: TQ3DrawSurf; AEntityNumber: Integer;
  const AView: TQ3FrontViewParms; const ARefDef: TQ3RefDef; const AEntities: TArray<TQ3RefEntity>;
  const APolys: TArray<TQ3ScenePoly>; out ANewView: TQ3FrontViewParms): Boolean;
var
  LSurface, LCamera: TQ3PortalOrientation;
  LMirror: Boolean;
  LZero: TQ3Vec3;
  LAxis: Integer;
begin
  ANewView := AView;
  // no recursive mirror
  if AView.IsPortal then
  begin
    Inc(FStats.Recursive);
    Exit(False);
  end;
  if FSettings.NoPortals or FSettings.FastSky then
  begin
    Inc(FStats.Disabled);
    Exit(False);
  end;
  if SurfIsOffscreen(ADrawSurf, AView, AEntities, APolys) then
  begin
    Inc(FStats.Offscreen);
    Exit(False);
  end;
  ANewView.IsPortal := True;
  if not GetPortalOrientations(ADrawSurf, AEntityNumber, AView, ARefDef, AEntities, APolys, LSurface, LCamera,
    ANewView.PvsOrigin, LMirror) then
  begin
    Inc(FStats.NoPortalEntity);
    ANewView := AView;
    Exit(False);
  end;
  ANewView.IsMirror := LMirror;
  ANewView.Orientation.Origin := MirrorPoint(AView.Orientation.Origin, LSurface, LCamera);
  LZero := Default(TQ3Vec3);
  ANewView.PortalPlane.Normal := Subtract(LZero, LCamera.Axis[0]);
  ANewView.PortalPlane.Dist := Dot(LCamera.Origin, ANewView.PortalPlane.Normal);
  for LAxis := 0 to 2 do
    ANewView.Orientation.Axis[LAxis] := MirrorVector(AView.Orientation.Axis[LAxis], LSurface, LCamera);
  Inc(FStats.Views);
  Result := True;
end;

class function TQ3PortalView.ClipPlane(const AView: TQ3FrontViewParms): TQ3PortalClipPlane;
var
  LPlane: TQ3Vec3;
  LIndex: Integer;
  LValue: Single;
begin
  LPlane := AView.PortalPlane.Normal;
  for LIndex := 0 to 2 do
  begin
    LValue := Dot(AView.Orientation.Axis[LIndex], LPlane);
    Result[LIndex] := LValue;
  end;
  LValue := Dot(LPlane, AView.Orientation.Origin);
  LValue := LValue - AView.PortalPlane.Dist;
  Result[3] := LValue;
end;

end.
