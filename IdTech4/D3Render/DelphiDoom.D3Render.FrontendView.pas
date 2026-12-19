{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - a view in the frontend                    }
{                                                                              }
{  Port of the part of viewDef_t (tr_local.h) that the frontend fills, of      }
{  R_SetEntityDefViewEntity, R_TestPointInViewLight, R_PointInFrustum and      }
{  R_SetLightDefViewLight (tr_light.cpp) and of the ambientViewCount of the    }
{  surfaces, of the Doom 3 GPL Source Code. Copyright (C) 1999-2011 id         }
{  Software LLC, a ZeniMax Media company. This unit is derived from the Doom 3 }
{  GPL source code and is therefore available under the GNU General Public     }
{  License, version 3 or (at your option) any later version, with the          }
{  additional terms of the Doom 3 Source Code License                          }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.FrontendView;

{$I DelphiDoom.D3Render.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.Geometry.Frustum, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.ScreenRect, DelphiDoom.D3Render.ViewSetup,
  DelphiDoom.D3Render.EntityDef, DelphiDoom.D3Render.LightDef, DelphiDoom.D3Render.ViewEntity,
  DelphiDoom.D3Render.ViewLight;

type
  /// <summary>
  ///   What the frontend keeps of one view (viewDef_t): the setup, the view frustum (constrained once the
  ///   entities and lights are known), the result of the portal flow, the entities and lights of the view, the
  ///   ambient surfaces and which surfaces of which models were drawn in this view (ambientViewCount).
  ///   <para>The original links the view entities and lights at the head of their lists; here they are kept in
  ///   the order they were added and walked from the last (<c>EntityAt</c>/<c>LightAt</c> with index 0 for the
  ///   head). The view owns the setup and its entities and lights, not the definitions.</para>
  /// </summary>
  TD3FrontendView = class
  strict private
    type
      // NativeInt: no padding at 64 bit (the default comparer of a record compares all its bytes)
      TSurfaceKey = record
        Model: Pointer;
        Index: NativeInt;
      end;
  strict private
    FViewCount: Integer;
    FSetup: TD3ViewSetup;
    FEntities: TObjectList<TD3ViewEntity>;
    FLights: TObjectList<TD3ViewLight>;
    FEntityMap: TDictionary<TD3RenderEntityLocal, TD3ViewEntity>;
    FLightMap: TDictionary<TD3RenderLightLocal, TD3ViewLight>;
    FDrawnSurfaces: TDictionary<TSurfaceKey, Boolean>;
    FDrawSurfs: TList<TD3DrawSurf>;
    FGuiSurfaces: TList<TD3GuiSurface>;
    class function MakeKey(const AModel: ID3RenderModel; const AIndex: Integer): TSurfaceKey; static;
    function TestPointInViewLight(const ALight: TD3RenderLightLocal): Boolean;
    function PointInFrustum(const ALight: TD3RenderLightLocal): Boolean;
    function ViewSeesShadowPlaneBits(const ALight: TD3RenderLightLocal; const AViewInsideLight: Boolean): Integer;
    function GetEntityAt(AIndex: Integer): TD3ViewEntity;
    function GetLightAt(AIndex: Integer): TD3ViewLight;
  public
    /// <summary>The view frustum (viewFrustum), constrained by R_ConstrainViewFrustum</summary>
    ViewFrustum: TGeoFrustum;
    /// <summary>The result of the portal flow</summary>
    FindResult: TD3ViewResult;
    /// <summary>A view with this view count (tr.viewCount after R_RenderView raised it)</summary>
    constructor Create(const AView: TD3RenderView; const AViewCount: Integer);
    destructor Destroy; override;
    /// <summary>The view count</summary>
    property ViewCount: Integer read FViewCount;
    /// <summary>The setup (planes, matrices, scissor)</summary>
    property Setup: TD3ViewSetup read FSetup;
    /// <summary>
    ///   R_SetEntityDefViewEntity: the view entity of the definition, made (with an empty scissor) the first time in
    ///   this view; the definition gets the view count
    /// </summary>
    function SetEntityDefViewEntity(const ADef: TD3RenderEntityLocal): TD3ViewEntity;
    /// <summary>The view entity of a definition in this view, nil if none</summary>
    function ViewEntityOf(const ADef: TD3RenderEntityLocal): TD3ViewEntity;
    /// <summary>R_SetLightDefViewLight: the view light of the definition, made the first time in this view</summary>
    function SetLightDefViewLight(const ALight: TD3RenderLightLocal): TD3ViewLight;
    /// <summary>The view light of a definition in this view, nil if none</summary>
    function ViewLightOf(const ALight: TD3RenderLightLocal): TD3ViewLight;
    /// <summary>The number of view entities</summary>
    function NumEntities: Integer;
    /// <summary>The view entities, 0 is the head of the list of the original (the last added)</summary>
    property EntityAt[AIndex: Integer]: TD3ViewEntity read GetEntityAt;
    /// <summary>The number of view lights, the removed ones included</summary>
    function NumLights: Integer;
    /// <summary>The view lights, 0 is the head of the list of the original (the last added)</summary>
    property LightAt[AIndex: Integer]: TD3ViewLight read GetLightAt;
    /// <summary>The ambient surfaces in the order they were added (drawSurfs)</summary>
    property DrawSurfs: TList<TD3DrawSurf> read FDrawSurfs;
    /// <summary>The guis of the drawn surfaces of this view, in the order of R_AddDrawSurf</summary>
    property GuiSurfaces: TList<TD3GuiSurface> read FGuiSurfaces;
    /// <summary>A surface of a model was drawn in this view (tri->ambientViewCount = tr.viewCount)</summary>
    procedure MarkSurfaceDrawn(const AModel: ID3RenderModel; const AIndex: Integer);
    /// <summary>The surface of the model was drawn in this view</summary>
    function SurfaceDrawn(const AModel: ID3RenderModel; const AIndex: Integer): Boolean;
  end;

implementation

const
  // this needs to be greater than the dist from origin to corner of near clip plane
  INSIDE_LIGHT_FRUSTUM_SLOP = 32;
  // viewSeesShadowPlaneBits of a light the view is inside of
  ALL_SHADOW_PLANE_BITS = 63;

{ TD3FrontendView }

constructor TD3FrontendView.Create(const AView: TD3RenderView; const AViewCount: Integer);
begin
  inherited Create;
  FViewCount := AViewCount;
  FSetup := TD3ViewSetup.Create(AView);
  ViewFrustum := FSetup.ViewFrustum;
  FEntities := TObjectList<TD3ViewEntity>.Create(True);
  FLights := TObjectList<TD3ViewLight>.Create(True);
  FEntityMap := TDictionary<TD3RenderEntityLocal, TD3ViewEntity>.Create;
  FLightMap := TDictionary<TD3RenderLightLocal, TD3ViewLight>.Create;
  FDrawnSurfaces := TDictionary<TSurfaceKey, Boolean>.Create;
  FDrawSurfs := TList<TD3DrawSurf>.Create;
  FGuiSurfaces := TList<TD3GuiSurface>.Create;
end;

destructor TD3FrontendView.Destroy;
begin
  FGuiSurfaces.Free;
  FDrawSurfs.Free;
  FDrawnSurfaces.Free;
  FLightMap.Free;
  FEntityMap.Free;
  FLights.Free;
  FEntities.Free;
  FSetup.Free;
  inherited Destroy;
end;

class function TD3FrontendView.MakeKey(const AModel: ID3RenderModel; const AIndex: Integer): TSurfaceKey;
begin
  Result.Model := Pointer(AModel);
  Result.Index := AIndex;
end;

function TD3FrontendView.SetEntityDefViewEntity(const ADef: TD3RenderEntityLocal): TD3ViewEntity;
begin
  if (ADef.ViewCount = FViewCount) and FEntityMap.TryGetValue(ADef, Result) then
    Exit;
  ADef.ViewCount := FViewCount;
  Result := TD3ViewEntity.Create(ADef);
  FEntities.Add(Result);
  FEntityMap.AddOrSetValue(ADef, Result);
end;

function TD3FrontendView.ViewEntityOf(const ADef: TD3RenderEntityLocal): TD3ViewEntity;
begin
  if not FEntityMap.TryGetValue(ADef, Result) then
    Result := nil;
end;

function TD3FrontendView.TestPointInViewLight(const ALight: TD3RenderLightLocal): Boolean;
var
  LIndex: Integer;
begin
  for LIndex := 0 to 5 do
    if ALight.FrustumPlanes[LIndex].Distance(FSetup.View.ViewOrigin) > INSIDE_LIGHT_FRUSTUM_SLOP then
      Exit(False);
  Result := True;
end;

function TD3FrontendView.PointInFrustum(const ALight: TD3RenderLightLocal): Boolean;
var
  LIndex: Integer;
begin
  // assumes positive sides face outward
  for LIndex := 0 to 3 do
    if FSetup.FrustumPlanes[LIndex].Distance(ALight.GlobalLightOrigin) > 0 then
      Exit(False);
  Result := True;
end;

function TD3FrontendView.ViewSeesShadowPlaneBits(const ALight: TD3RenderLightLocal;
  const AViewInsideLight: Boolean): Integer;
var
  LIndex: Integer;
  LDistance: Single;
begin
  // this should not be referenced when the view is inside the light
  if AViewInsideLight then
    Exit(ALL_SHADOW_PLANE_BITS);
  Result := 0;
  for LIndex := 0 to High(ALight.ShadowFrustums) do
  begin
    LDistance := ALight.ShadowFrustums[LIndex].Planes[5].Distance(FSetup.View.ViewOrigin);
    if LDistance < INSIDE_LIGHT_FRUSTUM_SLOP then
      Result := Result or (1 shl LIndex);
  end;
end;

function TD3FrontendView.SetLightDefViewLight(const ALight: TD3RenderLightLocal): TD3ViewLight;
begin
  if (ALight.ViewCount = FViewCount) and FLightMap.TryGetValue(ALight, Result) then
    Exit;
  ALight.ViewCount := FViewCount;
  Result := TD3ViewLight.Create(ALight);
  // calculate the shadow cap optimization states
  Result.ViewInsideLight := TestPointInViewLight(ALight);
  Result.ViewSeesShadowPlaneBits := ViewSeesShadowPlaneBits(ALight, Result.ViewInsideLight);
  // see if the light center is in view, which will allow us to cull invisible shadows
  Result.ViewSeesGlobalLightOrigin := PointInFrustum(ALight);
  FLights.Add(Result);
  FLightMap.AddOrSetValue(ALight, Result);
end;

function TD3FrontendView.ViewLightOf(const ALight: TD3RenderLightLocal): TD3ViewLight;
begin
  if not FLightMap.TryGetValue(ALight, Result) then
    Result := nil;
end;

function TD3FrontendView.NumEntities: Integer;
begin
  Result := FEntities.Count;
end;

function TD3FrontendView.GetEntityAt(AIndex: Integer): TD3ViewEntity;
begin
  Result := FEntities[FEntities.Count - 1 - AIndex];
end;

function TD3FrontendView.NumLights: Integer;
begin
  Result := FLights.Count;
end;

function TD3FrontendView.GetLightAt(AIndex: Integer): TD3ViewLight;
begin
  Result := FLights[FLights.Count - 1 - AIndex];
end;

procedure TD3FrontendView.MarkSurfaceDrawn(const AModel: ID3RenderModel; const AIndex: Integer);
begin
  FDrawnSurfaces.AddOrSetValue(MakeKey(AModel, AIndex), True);
end;

function TD3FrontendView.SurfaceDrawn(const AModel: ID3RenderModel; const AIndex: Integer): Boolean;
begin
  Result := FDrawnSurfaces.ContainsKey(MakeKey(AModel, AIndex));
end;

end.
