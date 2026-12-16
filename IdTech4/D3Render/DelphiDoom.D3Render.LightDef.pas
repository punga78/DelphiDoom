{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - a light definition                       }
{                                                                              }
{  Port of the part of idRenderLightLocal (tr_local.h) and of                  }
{  R_DeriveLightData (tr_lightrun.cpp) that the render world needs to put a    }
{  light in its areas, of the Doom 3 GPL Source Code. Copyright (C) 1999-2011  }
{  id Software LLC, a ZeniMax Media company. This unit is derived from the     }
{  Doom 3 GPL source code and is therefore available under the GNU General     }
{  Public License, version 3 or (at your option) any later version, with the   }
{  additional terms of the Doom 3 Source Code License                          }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.LightDef;

{$I DelphiDoom.D3Render.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Plane, DelphiDoom.Geometry.Winding,
  DelphiDoom.Geometry.Bounds, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Material.Intf,
  DelphiDoom.D3Render.Geometry.Types, DelphiDoom.D3Render.LightProjection;

type
  /// <summary>
  ///   A light in the render world (idRenderLightLocal): its handle, a copy of the parameters, the area of its
  ///   origin and the areas it has a reference in (the order of the original: the newest first is not kept here,
  ///   the list is in the order the tree reached them).
  ///   <para><c>Derive</c> makes the projection (<c>R_SetLightProject</c>, or the box of a point light) and the six
  ///   planes of the volume of the original (<c>R_SetLightFrustum</c> turned into the world: -x, -y, +x, +y, -z, +z
  ///   for a point light). A <b>projected light</b> has the faces and vertices of <c>R_PolytopeSurface</c> (a face
  ///   may be missing: its winding is nil); a <b>point light</b> keeps its box: the eight corners (not the 24
  ///   vertices of R_PolytopeSurface: same points, the last bits may differ) and the four corners of each face.</para>
  /// </summary>
  TD3RenderLightLocal = class
  strict private
    FIndex: Integer;
    FParms: TD3RenderLightParms;
    FModelMatrix: TD3Matrix4;
    FGlobalLightOrigin: TGeoVec3;
    FAreaNum: Integer;
    FHasVolume: Boolean;
    FCorners: array[0..7] of TGeoVec3;
    FFrustum: array[0..5] of TGeoPlane;
    FWindings: array[0..5] of TGeoWinding;
    FAreas: TList<Integer>;
    FViewCount: Integer;
    FLightShader: ID3RenderMaterial;
    FLightHasMoved: Boolean;
    FShadowFrustums: TArray<TD3ShadowFrustum>;
    FLightProject: TD3LightProject;
    FFrustumVerts: TArray<TGeoVec3>;
    FFrustumIndexes: TArray<Integer>;
    FFrustumTrisBounds: TGeoBounds;
    FFoggedPortals: TList<Integer>;
    procedure FreeWindings;
    procedure DerivePointVolume;
    procedure DeriveProjectedVolume;
    function GetLightProject(AIndex: Integer): TGeoPlane;
    function GetCorner(AIndex: Integer): TGeoVec3;
    function GetFrustumPlane(AIndex: Integer): TGeoPlane;
    function GetFrustumWinding(AIndex: Integer): TGeoWinding;
  public
    /// <summary>A definition with this handle</summary>
    constructor Create(const AIndex: Integer);
    destructor Destroy; override;
    /// <summary>
    ///   R_DeriveLightData for the shape: projection, model matrix, global light origin (with <c>LightCenter</c>, or
    ///   100000 units along it for a parallel light), the volume and the shadow frustums
    /// </summary>
    procedure Derive;
    /// <summary>The handle (index in the list of the world)</summary>
    property Index: Integer read FIndex;
    /// <summary>The parameters (a copy)</summary>
    property Parms: TD3RenderLightParms read FParms write FParms;
    /// <summary>The model matrix from the axis and origin of the parameters</summary>
    property ModelMatrix: TD3Matrix4 read FModelMatrix;
    /// <summary>Where the light comes from (globalLightOrigin)</summary>
    property GlobalLightOrigin: TGeoVec3 read FGlobalLightOrigin;
    /// <summary>The area of the light origin, -1 if none (set by the world)</summary>
    property AreaNum: Integer read FAreaNum write FAreaNum;
    /// <summary>The volume was derived (true after <c>Derive</c>, for point and projected lights)</summary>
    property HasVolume: Boolean read FHasVolume;
    /// <summary>A corner of the box of a point light, 0..7</summary>
    property Corners[AIndex: Integer]: TGeoVec3 read GetCorner;
    /// <summary>A plane of the volume, 0..5, positive side out</summary>
    property FrustumPlanes[AIndex: Integer]: TGeoPlane read GetFrustumPlane;
    /// <summary>A face of the volume, 0..5, on the plane of the same index (owned); nil for a degenerate face</summary>
    property FrustumWindings[AIndex: Integer]: TGeoWinding read GetFrustumWinding;
    /// <summary>The projection of the light in the world, 0..3 (lightProject)</summary>
    property LightProject[AIndex: Integer]: TGeoPlane read GetLightProject;
    /// <summary>
    ///   The vertices of the volume (frustumTris): the eight corners of a point light, the vertices of every face of
    ///   R_PolytopeSurface for a projected light
    /// </summary>
    property FrustumVerts: TArray<TGeoVec3> read FFrustumVerts;
    /// <summary>The triangles of the volume of a projected light (frustumTris), none for a point light</summary>
    property FrustumIndexes: TArray<Integer> read FFrustumIndexes;
    /// <summary>
    ///   The portals (numbers of the double portals) a fog light closes (foggedPortals; owned, kept by the world)
    /// </summary>
    property FoggedPortals: TList<Integer> read FFoggedPortals;
    /// <summary>The frustums the shadows are projected in (R_MakeShadowFrustums), one for a projected light</summary>
    property ShadowFrustums: TArray<TD3ShadowFrustum> read FShadowFrustums;
    /// <summary>The areas of the references (owned; the world keeps it in step with the areas)</summary>
    property Areas: TList<Integer> read FAreas;
    /// <summary>The view count of the last view that has it, -1 once a view dropped it (viewCount)</summary>
    property ViewCount: Integer read FViewCount write FViewCount;
    /// <summary>The light material (lightShader); nil until the list of the world resolves it</summary>
    property LightShader: ID3RenderMaterial read FLightShader write FLightShader;
    /// <summary>The shape changed once: the prelight model is no longer valid (lightHasMoved)</summary>
    property LightHasMoved: Boolean read FLightHasMoved write FLightHasMoved;
    /// <summary>The name of the light material, '' without one (compared to the new shader by UpdateLightDef)</summary>
    function LightShaderName: AnsiString;
    /// <summary>The light material casts shadows; true without a material</summary>
    function LightCastsShadows: Boolean;
    /// <summary>The bounds of the corners of the volume (frustumTris->bounds), cleared without a volume</summary>
    function FrustumBounds: TGeoBounds;
  end;

implementation

uses
  DelphiDoom.D3Render.Transform, DelphiDoom.D3Render.ShadowFrustumBuilder, DelphiDoom.D3Render.LightPolytope;

const
  // the corners of each face (bit 0 is x, bit 1 y, bit 2 z) in the order of the planes of R_SetLightFrustum for a
  // point light: -x, -y, +x, +y, -z, +z
  FACE_CORNERS: array[0..5, 0..3] of Integer = (
    (0, 4, 6, 2), (0, 1, 5, 4),
    (1, 3, 7, 5), (2, 6, 7, 3),
    (0, 2, 3, 1), (4, 5, 7, 6));

{ TD3RenderLightLocal }

constructor TD3RenderLightLocal.Create(const AIndex: Integer);
begin
  inherited Create;
  FIndex := AIndex;
  FAreaNum := -1;
  FAreas := TList<Integer>.Create;
  FFoggedPortals := TList<Integer>.Create;
end;

destructor TD3RenderLightLocal.Destroy;
begin
  FreeWindings;
  FFoggedPortals.Free;
  FAreas.Free;
  inherited Destroy;
end;

procedure TD3RenderLightLocal.FreeWindings;
var
  LIndex: Integer;
begin
  for LIndex := 0 to 5 do
  begin
    FWindings[LIndex].Free;
    FWindings[LIndex] := nil;
  end;
end;

function TD3RenderLightLocal.GetCorner(AIndex: Integer): TGeoVec3;
begin
  Result := FCorners[AIndex];
end;

function TD3RenderLightLocal.GetFrustumPlane(AIndex: Integer): TGeoPlane;
begin
  Result := FFrustum[AIndex];
end;

function TD3RenderLightLocal.GetFrustumWinding(AIndex: Integer): TGeoWinding;
begin
  Result := FWindings[AIndex];
end;

function TD3RenderLightLocal.GetLightProject(AIndex: Integer): TGeoPlane;
begin
  Result := FLightProject[AIndex];
end;

function TD3RenderLightLocal.LightShaderName: AnsiString;
begin
  if Assigned(FLightShader) then
    Result := FLightShader.Info.Name
  else
    Result := '';
end;

function TD3RenderLightLocal.LightCastsShadows: Boolean;
begin
  Result := not Assigned(FLightShader) or FLightShader.Info.LightCastsShadows;
end;

function TD3RenderLightLocal.FrustumBounds: TGeoBounds;
begin
  if not FHasVolume then
    Result.Clear
  else
    Result := FFrustumTrisBounds;
end;

procedure TD3RenderLightLocal.Derive;
var
  LDirection: TGeoVec3;
  LIndex: Integer;
  LProject: TD3LightProject;
  LFrustum: TD3LightFrustumPlanes;
begin
  // set the projection, in the space of the light
  if not FParms.PointLight then
    LProject := TD3LightProjection.SetLightProject(TGeoVec3.Make(0, 0, 0), FParms.Target, FParms.Right, FParms.Up,
      FParms.Start, FParms.EndPoint)
  else
    LProject := TD3LightProjection.PointLightProject(FParms.LightRadius);

  // rotate the light planes and projections by the axis
  FModelMatrix := TD3Transform.AxisToModelMatrix(FParms.Axis, FParms.Origin);
  for LIndex := 0 to 3 do
    FLightProject[LIndex] := TD3Transform.LocalPlaneToGlobal(FModelMatrix, LProject[LIndex]);

  // adjust global light origin for off center projections and parallel projections; parallel is faked by making
  // it a very far off center
  if FParms.Parallel then
  begin
    LDirection := FParms.LightCenter;
    if LDirection.NormalizeSelf = 0 then
    begin
      // make point straight up if not specified
      LDirection.Z := 1;
    end;
    FGlobalLightOrigin := FParms.Origin + LDirection * 100000;
  end
  else
    FGlobalLightOrigin := FParms.Origin + FParms.LightCenter * FParms.Axis;

  // set the frustum planes, in the world (R_SetLightFrustum, R_LocalPlaneToGlobal)
  LFrustum := TD3LightProjection.SetLightFrustum(LProject);
  for LIndex := 0 to 5 do
    FFrustum[LIndex] := TD3Transform.LocalPlaneToGlobal(FModelMatrix, LFrustum[LIndex]);

  FreeWindings;
  if FParms.PointLight then
    DerivePointVolume
  else
    DeriveProjectedVolume;
  FHasVolume := True;

  // a projected light will have one shadow frustum, a point light six unless the light center is outside the box
  if FParms.PointLight then
    FShadowFrustums := TD3ShadowFrustumBuilder.Make(FParms, FGlobalLightOrigin)
  else
    FShadowFrustums := TD3ShadowFrustumBuilder.MakeProjected(FFrustum);
end;

procedure TD3RenderLightLocal.DeriveProjectedVolume;
var
  LSurface: TD3PolytopeSurface;
begin
  LSurface := TD3LightPolytope.Make(FFrustum, FWindings);
  FFrustumVerts := LSurface.Verts;
  FFrustumIndexes := LSurface.Indexes;
  FFrustumTrisBounds := LSurface.Bounds;
end;

procedure TD3RenderLightLocal.DerivePointVolume;
var
  LLocal: TGeoVec3;
  LIndex, LPoint: Integer;
begin
  for LIndex := 0 to 7 do
  begin
    if LIndex and 1 = 0 then
      LLocal.X := -FParms.LightRadius.X
    else
      LLocal.X := FParms.LightRadius.X;
    if (LIndex shr 1) and 1 = 0 then
      LLocal.Y := -FParms.LightRadius.Y
    else
      LLocal.Y := FParms.LightRadius.Y;
    if (LIndex shr 2) and 1 = 0 then
      LLocal.Z := -FParms.LightRadius.Z
    else
      LLocal.Z := FParms.LightRadius.Z;
    FCorners[LIndex] := TD3Transform.LocalPointToGlobal(FModelMatrix, LLocal);
  end;

  // the faces of the box on the planes of R_SetLightFrustum
  for LIndex := 0 to 5 do
  begin
    FWindings[LIndex] := TGeoWinding.Create;
    for LPoint := 0 to 3 do
      FWindings[LIndex].AddPoint(FCorners[FACE_CORNERS[LIndex, LPoint]]);
  end;

  SetLength(FFrustumVerts, 8);
  FFrustumTrisBounds.Clear;
  for LIndex := 0 to 7 do
  begin
    FFrustumVerts[LIndex] := FCorners[LIndex];
    FFrustumTrisBounds.AddPoint(FCorners[LIndex]);
  end;
  FFrustumIndexes := nil;
end;

end.
