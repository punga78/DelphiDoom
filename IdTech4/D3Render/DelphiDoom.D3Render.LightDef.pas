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
  DelphiDoom.D3Render.Geometry.Types;

type
  /// <summary>
  ///   A light in the render world (idRenderLightLocal): its handle, a copy of the parameters, the area of its
  ///   origin and the areas it has a reference in (the order of the original: the newest first is not kept here,
  ///   the list is in the order the tree reached them).
  ///   <para><c>Derive</c> builds the volume of a <b>point light</b>: the eight corners of its box (the vertices of
  ///   <c>frustumTris</c>), the six planes of the box facing out and the six faces. The original gets them from the
  ///   projection of the light (<c>R_SetLightFrustum</c>, <c>R_PolytopeSurface</c>): same box, the corners may
  ///   differ in the last bits. A projected light has no volume here (<c>HasVolume</c> false): the projection,
  ///   the falloff and the light shaders are not ported.</para>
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
    procedure FreeWindings;
    function GetCorner(AIndex: Integer): TGeoVec3;
    function GetFrustumPlane(AIndex: Integer): TGeoPlane;
    function GetFrustumWinding(AIndex: Integer): TGeoWinding;
  public
    /// <summary>A definition with this handle</summary>
    constructor Create(const AIndex: Integer);
    destructor Destroy; override;
    /// <summary>
    ///   R_DeriveLightData for the shape: model matrix, global light origin (with <c>LightCenter</c>, or 100000
    ///   units along it for a parallel light) and, for a point light, the volume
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
    /// <summary>A point light whose volume was derived</summary>
    property HasVolume: Boolean read FHasVolume;
    /// <summary>A corner of the box, 0..7</summary>
    property Corners[AIndex: Integer]: TGeoVec3 read GetCorner;
    /// <summary>A plane of the box, 0..5, positive side out</summary>
    property FrustumPlanes[AIndex: Integer]: TGeoPlane read GetFrustumPlane;
    /// <summary>A face of the box, 0..5, on the plane of the same index (owned)</summary>
    property FrustumWindings[AIndex: Integer]: TGeoWinding read GetFrustumWinding;
    /// <summary>The frustums the shadows are projected in (R_MakeShadowFrustums), none for a projected light</summary>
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
  DelphiDoom.D3Render.Transform, DelphiDoom.D3Render.ShadowFrustumBuilder;

const
  // the corners of each face (bit 0 is x, bit 1 y, bit 2 z), the face of plane 2k is the minus side of axis k
  FACE_CORNERS: array[0..5, 0..3] of Integer = (
    (0, 4, 6, 2), (1, 3, 7, 5),
    (0, 1, 5, 4), (2, 6, 7, 3),
    (0, 2, 3, 1), (4, 5, 7, 6));

{ TD3RenderLightLocal }

constructor TD3RenderLightLocal.Create(const AIndex: Integer);
begin
  inherited Create;
  FIndex := AIndex;
  FAreaNum := -1;
  FAreas := TList<Integer>.Create;
end;

destructor TD3RenderLightLocal.Destroy;
begin
  FreeWindings;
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
var
  LIndex: Integer;
begin
  Result.Clear;
  if not FHasVolume then
    Exit;
  for LIndex := 0 to 7 do
    Result.AddPoint(FCorners[LIndex]);
end;

procedure TD3RenderLightLocal.Derive;
var
  LDirection, LNormal: TGeoVec3;
  LIndex, LAxis, LPoint: Integer;
  LLocal: TGeoVec3;
  LCenterDistance: Single;
begin
  FModelMatrix := TD3Transform.AxisToModelMatrix(FParms.Axis, FParms.Origin);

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

  FShadowFrustums := TD3ShadowFrustumBuilder.Make(FParms, FGlobalLightOrigin);

  FreeWindings;
  FHasVolume := FParms.PointLight;
  if not FHasVolume then
    Exit;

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

  for LAxis := 0 to 2 do
  begin
    LCenterDistance := FParms.Origin.Dot(FParms.Axis.Rows[LAxis]);
    // the minus side of the axis
    LNormal := -FParms.Axis.Rows[LAxis];
    FFrustum[LAxis * 2].SetNormal(LNormal);
    FFrustum[LAxis * 2].D := LCenterDistance - FParms.LightRadius[LAxis];
    // the plus side
    LNormal := FParms.Axis.Rows[LAxis];
    FFrustum[LAxis * 2 + 1].SetNormal(LNormal);
    FFrustum[LAxis * 2 + 1].D := -LCenterDistance - FParms.LightRadius[LAxis];
  end;

  for LIndex := 0 to 5 do
  begin
    FWindings[LIndex] := TGeoWinding.Create;
    for LPoint := 0 to 3 do
      FWindings[LIndex].AddPoint(FCorners[FACE_CORNERS[LIndex, LPoint]]);
  end;
end;

end.
