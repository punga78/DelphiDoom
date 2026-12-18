{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the overlays of an entity                 }
{                                                                              }
{  Port of idRenderModelOverlay (ModelOverlay.h, ModelOverlay.cpp) and of      }
{  idSIMD_Generic::OverlayPointCull (Simd_Generic.cpp) of the Doom 3 GPL Source }
{  Code, without the demo files: the overlay surfaces are given as records for }
{  a model that decorates the snapshot (TD3OverlaidModel) instead of being     }
{  added to it. Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media       }
{  company. This unit is derived from the Doom 3 GPL source code and is        }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.RenderModelOverlay;

{$I DelphiDoom.D3Render.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.Geometry.Vec3, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Materials.Intf,
  DelphiDoom.D3Render.Decal.Types;

type
  /// <summary>
  ///   The overlays of an entity (idRenderModelOverlay): for every material the surfaces made by CreateOverlay, at
  ///   most D3_MAX_OVERLAY_SURFACES each, in the order they were made. The surface id of the model is its index
  /// </summary>
  TD3RenderModelOverlay = class
  strict private
    type
      TOverlayMaterial = class
      public
        MaterialName: AnsiString;
        Surfaces: TList<TD3OverlaySurface>;
        constructor Create(const AMaterialName: AnsiString);
        destructor Destroy; override;
      end;
    var
      FMaterials: TObjectList<TOverlayMaterial>;
    function GetMaterialCount: Integer;
    function GetMaterialName(AIndex: Integer): AnsiString;
    function GetSurfaces(AIndex: Integer): TArray<TD3OverlaySurface>;
  public
    /// <summary>No overlay yet</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>
    ///   CreateOverlay: for every base surface of the model with triangles and a material that allows overlays, and
    ///   whose bounds are not wholly off either axis, the triangles not wholly off one side of the 0 .. 1 square of
    ///   the axes, with their vertexes and texture coordinates. The model needs ID3RenderModelSurfaces and
    ///   ID3RenderModelGeometry (otherwise nothing is made)
    /// </summary>
    procedure CreateOverlay(const AModel: ID3RenderModel; const AMaterials: ID3RenderMaterials;
      const ALocalTextureAxis: TD3OverlayAxes; const AMaterialName: AnsiString);
    /// <summary>
    ///   AddOverlaySurfacesToModel: one surface for every material with the positions of the model given (a pose
    ///   of the model the overlay was made on). A surface of the overlay whose vertex is not in the model any more
    ///   ends the work: it is taken off, and the surfaces made so far are given (the original deletes that surface
    ///   of the model and returns)
    /// </summary>
    function AddOverlaySurfaces(const AModel: ID3RenderModel): TArray<TD3OverlayGeometry>;
    /// <summary>
    ///   OverlayPointCull: the texture coordinates of every vertex on the two axes and the bits s &lt; 0, t &lt; 0,
    ///   1 - s &lt; 0, 1 - t &lt; 0 (sign bits: -0 counts)
    /// </summary>
    class procedure PointCull(const AAxes: TD3OverlayAxes; const AVerts: TArray<TGeoVec3>; out ACullBits: TArray<Byte>;
      out ATexCoords: TArray<TD3OverlayTexCoord>); static;
    /// <summary>The number of materials</summary>
    property MaterialCount: Integer read GetMaterialCount;
    /// <summary>The name of a material</summary>
    property MaterialNames[AIndex: Integer]: AnsiString read GetMaterialName;
    /// <summary>The surfaces of a material (a copy), the oldest first</summary>
    property Surfaces[AIndex: Integer]: TArray<TD3OverlaySurface> read GetSurfaces;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Geometry.Bounds, DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.Material.Intf,
  DelphiDoom.D3Render.ModelSurfaces.Intf, DelphiDoom.D3Render.ModelGeometry.Intf,
  DelphiDoom.D3Render.TriSurface.Intf;

{ TD3RenderModelOverlay.TOverlayMaterial }

constructor TD3RenderModelOverlay.TOverlayMaterial.Create(const AMaterialName: AnsiString);
begin
  inherited Create;
  MaterialName := AMaterialName;
  Surfaces := TList<TD3OverlaySurface>.Create;
end;

destructor TD3RenderModelOverlay.TOverlayMaterial.Destroy;
begin
  Surfaces.Free;
  inherited Destroy;
end;

{ TD3RenderModelOverlay }

constructor TD3RenderModelOverlay.Create;
begin
  inherited Create;
  FMaterials := TObjectList<TOverlayMaterial>.Create(True);
end;

destructor TD3RenderModelOverlay.Destroy;
begin
  FMaterials.Free;
  inherited Destroy;
end;

function TD3RenderModelOverlay.GetMaterialCount: Integer;
begin
  Result := FMaterials.Count;
end;

function TD3RenderModelOverlay.GetMaterialName(AIndex: Integer): AnsiString;
begin
  Result := FMaterials[AIndex].MaterialName;
end;

function TD3RenderModelOverlay.GetSurfaces(AIndex: Integer): TArray<TD3OverlaySurface>;
begin
  Result := FMaterials[AIndex].Surfaces.ToArray;
end;

function SignBit(const AValue: Single): Byte; inline;
begin
  Result := PCardinal(@AValue)^ shr 31;
end;

class procedure TD3RenderModelOverlay.PointCull(const AAxes: TD3OverlayAxes; const AVerts: TArray<TGeoVec3>;
  out ACullBits: TArray<Byte>; out ATexCoords: TArray<TD3OverlayTexCoord>);
var
  LIndex: Integer;
  LBits: Byte;
  LD0, LD1: Single;
begin
  SetLength(ACullBits, Length(AVerts));
  SetLength(ATexCoords, Length(AVerts));
  for LIndex := 0 to High(AVerts) do
  begin
    LD0 := AAxes[0].Distance(AVerts[LIndex]);
    LD1 := AAxes[1].Distance(AVerts[LIndex]);
    ATexCoords[LIndex].S := LD0;
    ATexCoords[LIndex].T := LD1;
    LBits := SignBit(LD0);
    LD0 := 1.0 - LD0;
    LBits := LBits or (SignBit(LD1) shl 1);
    LD1 := 1.0 - LD1;
    LBits := LBits or (SignBit(LD0) shl 2);
    LBits := LBits or (SignBit(LD1) shl 3);
    ACullBits[LIndex] := LBits;
  end;
end;

procedure TD3RenderModelOverlay.CreateOverlay(const AModel: ID3RenderModel; const AMaterials: ID3RenderMaterials;
  const ALocalTextureAxis: TD3OverlayAxes; const AMaterialName: AnsiString);
var
  LSurfaces: ID3RenderModelSurfaces;
  LGeometry: ID3RenderModelGeometry;
  LTri: ID3TriSurface;
  LMaterial: ID3RenderMaterial;
  LSurfaceNum, LIndex, LCorner, LVertex, LNumVerts, LNumIndexes, LMaterialIndex: Integer;
  LDistance: Single;
  LBounds: TGeoBounds;
  LCullBits: TArray<Byte>;
  LTexCoords: TArray<TD3OverlayTexCoord>;
  LVertexRemap: TArray<Integer>;
  LIndexes: TArray<Integer>;
  LOverlayVerts: TArray<TD3OverlayVertex>;
  LOverlayIndexes: TArray<Integer>;
  LSurface: TD3OverlaySurface;
  LOverlayMaterial: TOverlayMaterial;
begin
  if not Supports(AModel, ID3RenderModelSurfaces, LSurfaces) or
    not Supports(AModel, ID3RenderModelGeometry, LGeometry) then
    Exit;

  // pull out the triangles we need from the base surfaces
  for LSurfaceNum := 0 to LSurfaces.NumSurfaces - 1 do
  begin
    LTri := LGeometry.SurfaceGeometry(LSurfaceNum);
    if not Assigned(LTri) or (LSurfaces.Surface(LSurfaceNum).MaterialName = '') then
      Continue;
    LMaterial := AMaterials.FindMaterial(LSurfaces.Surface(LSurfaceNum).MaterialName);
    // some surfaces can explicitly disallow overlays
    if not Assigned(LMaterial) or not LMaterial.Info.AllowOverlays then
      Continue;

    // try to cull the whole surface along the first texture axis, then the second
    LBounds := LTri.Bounds;
    LDistance := LBounds.PlaneDistance(ALocalTextureAxis[0]);
    if (LDistance < 0) or (LDistance > 1) then
      Continue;
    LDistance := LBounds.PlaneDistance(ALocalTextureAxis[1]);
    if (LDistance < 0) or (LDistance > 1) then
      Continue;

    PointCull(ALocalTextureAxis, LTri.Verts, LCullBits, LTexCoords);
    SetLength(LVertexRemap, LTri.NumVerts);
    for LIndex := 0 to High(LVertexRemap) do
      LVertexRemap[LIndex] := -1;
    SetLength(LOverlayVerts, LTri.NumVerts);
    SetLength(LOverlayIndexes, LTri.NumIndexes);
    LIndexes := LTri.Indexes;

    // find triangles that need the overlay
    LNumVerts := 0;
    LNumIndexes := 0;
    LIndex := 0;
    while LIndex < LTri.NumIndexes do
    begin
      // skip triangles completely off one side
      if LCullBits[LIndexes[LIndex]] and LCullBits[LIndexes[LIndex + 1]] and LCullBits[LIndexes[LIndex + 2]] <> 0 then
      begin
        Inc(LIndex, 3);
        Continue;
      end;
      // keep this triangle
      for LCorner := 0 to 2 do
      begin
        LVertex := LIndexes[LIndex + LCorner];
        if LVertexRemap[LVertex] = -1 then
        begin
          LVertexRemap[LVertex] := LNumVerts;
          LOverlayVerts[LNumVerts].VertexNum := LVertex;
          LOverlayVerts[LNumVerts].S := LTexCoords[LVertex].S;
          LOverlayVerts[LNumVerts].T := LTexCoords[LVertex].T;
          Inc(LNumVerts);
        end;
        LOverlayIndexes[LNumIndexes] := LVertexRemap[LVertex];
        Inc(LNumIndexes);
      end;
      Inc(LIndex, 3);
    end;

    if LNumIndexes = 0 then
      Continue;

    LSurface.SurfaceNum := LSurfaceNum;
    LSurface.SurfaceId := LSurfaceNum;
    LSurface.Verts := Copy(LOverlayVerts, 0, LNumVerts);
    LSurface.Indexes := Copy(LOverlayIndexes, 0, LNumIndexes);

    LOverlayMaterial := nil;
    for LMaterialIndex := 0 to FMaterials.Count - 1 do
      if FMaterials[LMaterialIndex].MaterialName = AMaterialName then
      begin
        LOverlayMaterial := FMaterials[LMaterialIndex];
        Break;
      end;
    if not Assigned(LOverlayMaterial) then
    begin
      LOverlayMaterial := TOverlayMaterial.Create(AMaterialName);
      FMaterials.Add(LOverlayMaterial);
    end;
    LOverlayMaterial.Surfaces.Add(LSurface);
  end;

  // remove the oldest overlay surfaces if there are too many per material
  for LMaterialIndex := 0 to FMaterials.Count - 1 do
    while FMaterials[LMaterialIndex].Surfaces.Count > D3_MAX_OVERLAY_SURFACES do
      FMaterials[LMaterialIndex].Surfaces.Delete(0);
end;

function TD3RenderModelOverlay.AddOverlaySurfaces(const AModel: ID3RenderModel): TArray<TD3OverlayGeometry>;
var
  LSurfaces: ID3RenderModelSurfaces;
  LGeometry: ID3RenderModelGeometry;
  LBaseTri: ID3TriSurface;
  LBaseVerts: TArray<TGeoVec3>;
  LMaterialIndex, LSurface, LIndex, LNumVerts, LNumIndexes: Integer;
  LOverlaySurface: TD3OverlaySurface;
  LResult: TD3OverlayGeometry;
  LList: TList<TD3OverlayGeometry>;
begin
  Result := nil;
  if not Supports(AModel, ID3RenderModelSurfaces, LSurfaces) or
    not Supports(AModel, ID3RenderModelGeometry, LGeometry) or (LSurfaces.NumSurfaces = 0) then
    Exit;

  LList := TList<TD3OverlayGeometry>.Create;
  try
    for LMaterialIndex := 0 to FMaterials.Count - 1 do
    begin
      LResult := Default(TD3OverlayGeometry);
      LResult.Id := -1 - LMaterialIndex;
      LResult.MaterialName := FMaterials[LMaterialIndex].MaterialName;
      LNumVerts := 0;
      LNumIndexes := 0;
      for LSurface := 0 to FMaterials[LMaterialIndex].Surfaces.Count - 1 do
      begin
        Inc(LNumVerts, Length(FMaterials[LMaterialIndex].Surfaces[LSurface].Verts));
        Inc(LNumIndexes, Length(FMaterials[LMaterialIndex].Surfaces[LSurface].Indexes));
      end;
      SetLength(LResult.Verts, LNumVerts);
      SetLength(LResult.St, LNumVerts);
      SetLength(LResult.Indexes, LNumIndexes);

      LNumVerts := 0;
      LNumIndexes := 0;
      LSurface := 0;
      while LSurface < FMaterials[LMaterialIndex].Surfaces.Count do
      begin
        LOverlaySurface := FMaterials[LMaterialIndex].Surfaces[LSurface];
        // the model surface for this overlay surface; the surface with this id no longer exists
        if LOverlaySurface.SurfaceNum < LSurfaces.NumSurfaces then
          LBaseTri := LGeometry.SurfaceGeometry(LOverlaySurface.SurfaceNum)
        else
          LBaseTri := nil;
        if not Assigned(LBaseTri) then
        begin
          FMaterials[LMaterialIndex].Surfaces.Delete(LSurface);
          Continue;
        end;
        LBaseVerts := LBaseTri.Verts;

        // copy indexes
        for LIndex := 0 to High(LOverlaySurface.Indexes) do
          LResult.Indexes[LNumIndexes + LIndex] := LNumVerts + LOverlaySurface.Indexes[LIndex];
        Inc(LNumIndexes, Length(LOverlaySurface.Indexes));

        // copy vertices
        for LIndex := 0 to High(LOverlaySurface.Verts) do
        begin
          if LOverlaySurface.Verts[LIndex].VertexNum >= LBaseTri.NumVerts then
          begin
            // the model has probably changed since generating the overlay
            FMaterials[LMaterialIndex].Surfaces.Delete(LSurface);
            Exit(LList.ToArray);
          end;
          LResult.St[LNumVerts].S := LOverlaySurface.Verts[LIndex].S;
          LResult.St[LNumVerts].T := LOverlaySurface.Verts[LIndex].T;
          LResult.Verts[LNumVerts] := LBaseVerts[LOverlaySurface.Verts[LIndex].VertexNum];
          Inc(LNumVerts);
        end;
        Inc(LSurface);
      end;

      SetLength(LResult.Verts, LNumVerts);
      SetLength(LResult.St, LNumVerts);
      SetLength(LResult.Indexes, LNumIndexes);
      LResult.Bounds.Clear;
      for LIndex := 0 to LNumVerts - 1 do
        LResult.Bounds.AddPoint(LResult.Verts[LIndex]);
      LList.Add(LResult);
    end;
    Result := LList.ToArray;
  finally
    LList.Free;
  end;
end;

end.
