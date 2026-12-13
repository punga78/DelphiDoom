{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 map viewer - the triangles of a material                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.View.Batch;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.MapFile.Proc.Surface, DelphiDoom.Doom3.View.Types,
  DelphiDoom.Doom3.View.Placement;

const
  /// <summary>Alpha of a blended material that has no image</summary>
  D3_VIEW_FLAT_ALPHA = 80;

type
  /// <summary>
  ///   All the triangles of one material, ready for the card. Until a texture is given the vertices carry the flat
  ///   color of the material, shaded by their normal so that the shapes can be told apart
  /// </summary>
  TD3ViewBatch = class
  strict private
    FName: string;
    FMaterial: TD3ViewMaterial;
    FColor: TD3ViewColor;
    FVertices: TArray<TD3ViewVertex>;
    FIndexes: TArray<Integer>;
    FVertexCount: Integer;
    FIndexCount: Integer;
    FTexture: Integer;
    function Shaded(const ANormal: TGeoVec3): TD3ViewColor;
  public
    /// <summary>An empty batch of the material</summary>
    constructor Create(const AName: string; const AMaterial: TD3ViewMaterial; const AColor: TD3ViewColor);
    /// <summary>Adds the triangles of a surface; a triangle with an index outside the vertices is left out</summary>
    procedure Append(const ASurface: TProcSurface; const APlacement: TD3ViewPlacement);
    /// <summary>The texture to draw with; with one (not 0) the vertices become white</summary>
    procedure SetTexture(const ATexture: Integer);
    /// <summary>The name of the material</summary>
    property Name: string read FName;
    /// <summary>What was taken from the material</summary>
    property Material: TD3ViewMaterial read FMaterial;
    /// <summary>0 when the batch is drawn with its flat color</summary>
    property Texture: Integer read FTexture;
    /// <summary>The first <c>VertexCount</c> are used</summary>
    property Vertices: TArray<TD3ViewVertex> read FVertices;
    /// <summary>The vertices in use</summary>
    property VertexCount: Integer read FVertexCount;
    /// <summary>The first <c>IndexCount</c> are used, three for each triangle</summary>
    property Indexes: TArray<Integer> read FIndexes;
    /// <summary>The indexes in use</summary>
    property IndexCount: Integer read FIndexCount;
  end;

implementation

uses
  System.Math, DelphiDoom.MapFile.Proc.Types;

constructor TD3ViewBatch.Create(const AName: string; const AMaterial: TD3ViewMaterial; const AColor: TD3ViewColor);
begin
  inherited Create;
  FName := AName;
  FMaterial := AMaterial;
  FColor := AColor;
  if AMaterial.Mode = vdmBlended then
    FColor.Alpha := D3_VIEW_FLAT_ALPHA;
end;

function TD3ViewBatch.Shaded(const ANormal: TGeoVec3): TD3ViewColor;
var
  LShade: Single;
begin
  // a fixed direction, only to give a different tone to the faces that look different ways
  LShade := 0.55 + 0.45 * Min(1.0, Abs(ANormal.X * 0.40 + ANormal.Y * 0.57 + ANormal.Z * 0.72));
  Result.Red := Round(FColor.Red * LShade);
  Result.Green := Round(FColor.Green * LShade);
  Result.Blue := Round(FColor.Blue * LShade);
  Result.Alpha := FColor.Alpha;
end;

procedure TD3ViewBatch.Append(const ASurface: TProcSurface; const APlacement: TD3ViewPlacement);
var
  LBase: Integer;
  LIndex: Integer;
  LCorner: Integer;
  LVertex: TProcVertex;
  LTriangle: array[0..2] of Integer;
  LValid: Boolean;
begin
  LBase := FVertexCount;
  if LBase + ASurface.NumVertices > Length(FVertices) then
    SetLength(FVertices, Max(LBase + ASurface.NumVertices, Length(FVertices) * 2));
  for LIndex := 0 to ASurface.NumVertices - 1 do
  begin
    LVertex := ASurface.Vertices[LIndex];
    FVertices[LBase + LIndex].Position := APlacement.Apply(LVertex.Position);
    FVertices[LBase + LIndex].S := LVertex.S;
    FVertices[LBase + LIndex].T := LVertex.T;
    FVertices[LBase + LIndex].Color := Shaded(APlacement.Rotate(LVertex.Normal));
  end;
  Inc(FVertexCount, ASurface.NumVertices);
  if FIndexCount + ASurface.NumIndexes > Length(FIndexes) then
    SetLength(FIndexes, Max(FIndexCount + ASurface.NumIndexes, Length(FIndexes) * 2));
  for LIndex := 0 to ASurface.NumIndexes div 3 - 1 do
  begin
    LValid := True;
    for LCorner := 0 to 2 do
    begin
      LTriangle[LCorner] := ASurface.Indexes[LIndex * 3 + LCorner];
      LValid := LValid and (LTriangle[LCorner] >= 0) and (LTriangle[LCorner] < ASurface.NumVertices);
    end;
    if LValid then
      for LCorner := 0 to 2 do
      begin
        FIndexes[FIndexCount] := LBase + LTriangle[LCorner];
        Inc(FIndexCount);
      end;
  end;
end;

procedure TD3ViewBatch.SetTexture(const ATexture: Integer);
var
  LIndex: Integer;
begin
  FTexture := ATexture;
  if ATexture = 0 then
    Exit;
  for LIndex := 0 to FVertexCount - 1 do
  begin
    FVertices[LIndex].Color.Red := 255;
    FVertices[LIndex].Color.Green := 255;
    FVertices[LIndex].Color.Blue := 255;
    FVertices[LIndex].Color.Alpha := 255;
  end;
end;

end.
