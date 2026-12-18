{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the subviews a view needs                 }
{                                                                              }
{  Port of R_GenerateSubViews, R_GenerateSurfaceSubview, R_MirrorViewBySurface,}
{  R_MirrorPoint, R_MirrorVector, R_PlaneForSurface and the decisions of       }
{  R_RemoteRender, R_MirrorRender and R_XrayRender (tr_subview.cpp) of the     }
{  Doom 3 GPL Source Code, without rendering the views. Copyright (C)          }
{  1999-2011 id Software LLC, a ZeniMax Media company. This unit is derived    }
{  from the Doom 3 GPL source code and is therefore available under the GNU    }
{  General Public License, version 3 or (at your option) any later version,    }
{  with the additional terms of the Doom 3 Source Code License                 }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.SubviewPlanner;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.Materials.Intf, DelphiDoom.D3Render.EntityDefs, DelphiDoom.D3Render.ViewSetup;

type
  /// <summary>
  ///   R_GenerateSubViews as a decision: for every sorted surface of a view whose material has a subview, the precise
  ///   cull, the scissor cropped by it and the subview to make (a mirror with its mirrored eye and clip plane for a
  ///   SS_SUBVIEW material; for the stages, a remote camera, a mirror or an xray view, each stage once per frame).
  ///   Nothing is rendered and there is no recursion (the views of the subviews are not made here). Nothing is owned
  /// </summary>
  TD3SubviewPlanner = class sealed
  strict private
    class function MirrorView(const ASetup: TD3ViewSetup; const AModelMatrix: TD3Matrix4;
      const AVerts: TArray<TGeoVec3>; const AIndexes: TArray<Integer>; var ARequest: TD3SubviewRequest): Boolean;
      static;
  public
    /// <summary>The subviews of the sorted surfaces, in their order</summary>
    class function Plan(const ASetup: TD3ViewSetup; const ADrawSurfs: TArray<TD3DrawSurf>;
      const AMaterials: ID3RenderMaterials; const AEntities: TD3EntityDefList): TArray<TD3SubviewRequest>; static;
  end;

implementation

uses
  System.Generics.Collections, DelphiDoom.Geometry.Mat3, DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.Bounds,
  DelphiDoom.D3Render.ScreenRect, DelphiDoom.D3Render.Material.Intf, DelphiDoom.D3Render.EntityDef,
  DelphiDoom.D3Render.Transform, DelphiDoom.D3Render.PreciseCull;

type
  // orientation_t
  TOrientation = record
    Origin: TGeoVec3;
    Axis: TGeoMat3;
  end;

// R_MirrorPoint
function MirrorPoint(const APoint: TGeoVec3; const ASurface, ACamera: TOrientation): TGeoVec3;
var
  LIndex: Integer;
  LLocal, LTransformed: TGeoVec3;
begin
  LLocal := APoint - ASurface.Origin;
  LTransformed := TGeoVec3.Make(0, 0, 0);
  for LIndex := 0 to 2 do
    LTransformed := LTransformed + LLocal.Dot(ASurface.Axis.Rows[LIndex]) * ACamera.Axis.Rows[LIndex];
  Result := LTransformed + ACamera.Origin;
end;

// R_MirrorVector
function MirrorVector(const AVector: TGeoVec3; const ASurface, ACamera: TOrientation): TGeoVec3;
var
  LIndex: Integer;
begin
  Result := TGeoVec3.Make(0, 0, 0);
  for LIndex := 0 to 2 do
    Result := Result + AVector.Dot(ASurface.Axis.Rows[LIndex]) * ACamera.Axis.Rows[LIndex];
end;

{ TD3SubviewPlanner }

class function TD3SubviewPlanner.MirrorView(const ASetup: TD3ViewSetup; const AModelMatrix: TD3Matrix4;
  const AVerts: TArray<TGeoVec3>; const AIndexes: TArray<Integer>; var ARequest: TD3SubviewRequest): Boolean;
var
  LOriginalPlane, LPlane: TGeoPlane;
  LSurface, LCamera: TOrientation;
  LIndex: Integer;
  LBounds: TGeoBounds;
  LViewOrigin, LLeft, LDown: TGeoVec3;
begin
  if Length(AIndexes) < 3 then
    Exit(False);
  // create plane axis for the portal we are seeing (R_PlaneForSurface: the first triangle)
  LOriginalPlane.FromPoints(AVerts[AIndexes[0]], AVerts[AIndexes[1]], AVerts[AIndexes[2]]);
  LPlane := TD3Transform.LocalPlaneToGlobal(AModelMatrix, LOriginalPlane);

  LSurface.Origin := LPlane.Normal * -LPlane.D;
  LSurface.Axis.Rows[0] := LPlane.Normal;
  LSurface.Axis.Rows[0].NormalVectors(LLeft, LDown);
  LSurface.Axis.Rows[1] := LLeft;
  LSurface.Axis.Rows[2] := -LDown;

  LCamera.Origin := LSurface.Origin;
  LCamera.Axis.Rows[0] := -LSurface.Axis.Rows[0];
  LCamera.Axis.Rows[1] := LSurface.Axis.Rows[1];
  LCamera.Axis.Rows[2] := LSurface.Axis.Rows[2];

  // set the mirrored origin and axis
  ARequest.ViewOrigin := MirrorPoint(ASetup.View.ViewOrigin, LSurface, LCamera);
  for LIndex := 0 to 2 do
    ARequest.ViewAxis.Rows[LIndex] := MirrorVector(ASetup.View.ViewAxis.Rows[LIndex], LSurface, LCamera);

  // make the view origin 16 units away from the center of the surface
  LBounds.Clear;
  for LIndex := 0 to High(AVerts) do
    LBounds.AddPoint(AVerts[LIndex]);
  LViewOrigin := (LBounds.Mins + LBounds.Maxs) * 0.5;
  LViewOrigin := LViewOrigin + LOriginalPlane.Normal * 16;
  ARequest.InitialViewAreaOrigin := TD3Transform.LocalPointToGlobal(AModelMatrix, LViewOrigin);

  // set the mirror clip plane
  ARequest.ClipPlane.SetNormal(-LCamera.Axis.Rows[0]);
  ARequest.ClipPlane.D := -LCamera.Origin.Dot(ARequest.ClipPlane.Normal);
  ARequest.HasView := True;
  Result := True;
end;

class function TD3SubviewPlanner.Plan(const ASetup: TD3ViewSetup; const ADrawSurfs: TArray<TD3DrawSurf>;
  const AMaterials: ID3RenderMaterials; const AEntities: TD3EntityDefList): TArray<TD3SubviewRequest>;
var
  LList: TList<TD3SubviewRequest>;
  LUsedStages: TList<AnsiString>;
  LDrawSurf: TD3DrawSurf;
  LMaterial: ID3RenderMaterial;
  LInfo: TD3MaterialInfo;
  LDef: TD3RenderEntityLocal;
  LVerts: TArray<TGeoVec3>;
  LIndexes: TArray<Integer>;
  LNdcBounds: TGeoBounds;
  LScissor, LViewport: TD3ScreenRect;
  LRequest: TD3SubviewRequest;
  LStage, LVertex: Integer;
  LStageKey: AnsiString;
begin
  LList := TList<TD3SubviewRequest>.Create;
  LUsedStages := TList<AnsiString>.Create;
  try
    // scan the surfaces until we either find a subview, or determine there are no more subview surfaces
    for LDrawSurf in ADrawSurfs do
    begin
      if LDrawSurf.MaterialName = '' then
        Continue;
      LMaterial := AMaterials.FindMaterial(LDrawSurf.MaterialName);
      if not Assigned(LMaterial) then
        Continue;
      LInfo := LMaterial.Info;
      if not LInfo.HasSubview then
        Continue;
      LDef := AEntities.Find(LDrawSurf.EntityHandle);
      if not Assigned(LDef) then
        Continue;
      // the triangles of the surface (a surface decided without them cannot be culled precisely: no subview)
      if LDrawSurf.IsDecal then
      begin
        SetLength(LVerts, Length(LDrawSurf.DecalVerts));
        for LVertex := 0 to High(LVerts) do
          LVerts[LVertex] := LDrawSurf.DecalVerts[LVertex].Xyz;
        LIndexes := LDrawSurf.DecalIndexes;
      end
      else if Assigned(LDrawSurf.Ambient) then
      begin
        LVerts := LDrawSurf.Ambient.Verts;
        LIndexes := LDrawSurf.Ambient.Indexes;
      end
      else
        Continue;

      if TD3PreciseCull.CullSurface(ASetup, LDef.ModelMatrix, LVerts, LIndexes, LNdcBounds) then
        Continue;

      // crop the scissor bounds based on the precise cull
      LViewport := ASetup.View.Viewport;
      LScissor.X1 := LViewport.X1 + Trunc((LViewport.X2 - LViewport.X1 + 1) * Single(0.5) *
        (LNdcBounds.Mins.X + Single(1.0)));
      LScissor.Y1 := LViewport.Y1 + Trunc((LViewport.Y2 - LViewport.Y1 + 1) * Single(0.5) *
        (LNdcBounds.Mins.Y + Single(1.0)));
      LScissor.X2 := LViewport.X1 + Trunc((LViewport.X2 - LViewport.X1 + 1) * Single(0.5) *
        (LNdcBounds.Maxs.X + Single(1.0)));
      LScissor.Y2 := LViewport.Y1 + Trunc((LViewport.Y2 - LViewport.Y1 + 1) * Single(0.5) *
        (LNdcBounds.Maxs.Y + Single(1.0)));
      // nudge a bit for safety
      LScissor.Expand;
      LScissor.Intersect(ASetup.Scissor);
      if LScissor.IsEmpty then
        Continue;

      LRequest := Default(TD3SubviewRequest);
      LRequest.EntityHandle := LDrawSurf.EntityHandle;
      LRequest.SurfaceIndex := LDrawSurf.SurfaceIndex;
      LRequest.MaterialName := LDrawSurf.MaterialName;
      LRequest.ScissorRect := LScissor;

      // see what kind of subview we are making
      if LInfo.Sort <> D3_SS_SUBVIEW then
      begin
        for LStage := 0 to High(LInfo.SubviewStages) do
        begin
          // remote views can be reused in a single frame (dynamicFrameCount of the stage)
          LStageKey := LDrawSurf.MaterialName + AnsiChar('#') + AnsiChar(Ord('0') + LStage);
          if LUsedStages.Contains(LStageKey) then
            Continue;
          LUsedStages.Add(LStageKey);
          LRequest.Kind := LInfo.SubviewStages[LStage];
          LRequest.HasView := False;
          case LRequest.Kind of
            TD3SubviewKind.MirrorRender:
              begin
                MirrorView(ASetup, LDef.ModelMatrix, LVerts, LIndexes, LRequest);
                LRequest.IsMirror := True;
              end;
            TD3SubviewKind.XRayRender:
              begin
                // a copy of the view, not mirrored
                LRequest.ViewOrigin := ASetup.View.ViewOrigin;
                LRequest.ViewAxis := ASetup.View.ViewAxis;
                LRequest.InitialViewAreaOrigin := ASetup.View.ViewOrigin;
                LRequest.HasView := True;
                LRequest.IsMirror := False;
              end;
          else
            // a remote camera: the render view of the entity (remoteRenderView), not in the parameters here
            LRequest.IsMirror := False;
          end;
          LList.Add(LRequest);
        end;
        Continue;
      end;

      // issue a new view command
      LRequest.Kind := TD3SubviewKind.MirrorSurface;
      if not MirrorView(ASetup, LDef.ModelMatrix, LVerts, LIndexes, LRequest) then
        Continue;
      // triangle culling order changes with mirroring
      LRequest.IsMirror := True;
      LList.Add(LRequest);
    end;
    Result := LList.ToArray;
  finally
    LUsedStages.Free;
    LList.Free;
  end;
end;

end.
