{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the prelight shadow of a .proc file       }
{                                                                              }
{  The name, the bounds and the volume of a shadow model "_prelight_NAME" of a }
{  .proc file, the static shadow volume dmap made for a light, as the frontend }
{  reads it.                                                                   }
{  Written for the repository.                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.ProcShadowModel;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Bounds, DelphiDoom.MapFile.Proc.ShadowModel, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Geometry.Types, DelphiDoom.D3Render.ShadowModel.Intf;

type
  /// <summary>
  ///   A prelight shadow model of a .proc file: its name and the bounds of its vertices (the bounds the frontend
  ///   culls it with, in world space) and its volume. It is not a model of an area and needs no portal sky. Taken
  ///   when it is made: the model of the file is not kept
  /// </summary>
  TD3ProcShadowModel = class(TInterfacedObject, ID3RenderModel, ID3RenderShadowModel)
  strict private
    FName: AnsiString;
    FBounds: TGeoBounds;
    FVolume: TD3ShadowVolume;
  public
    /// <summary>The shadow model of the file</summary>
    constructor Create(const AModel: TProcShadowModel);
    /// <summary>The name of the model (_prelight_NAME)</summary>
    function Name: AnsiString;
    /// <summary>The bounds of the vertices</summary>
    function Bounds: TGeoBounds;
    /// <summary>False</summary>
    function IsStaticWorldModel: Boolean;
    /// <summary>False</summary>
    function NeedsPortalSky: Boolean;
    /// <summary>The volume of the file, the vertexes with W 1</summary>
    function ShadowVolume: TD3ShadowVolume;
  end;

implementation

{ TD3ProcShadowModel }

constructor TD3ProcShadowModel.Create(const AModel: TProcShadowModel);
var
  LIndex: Integer;
begin
  inherited Create;
  FName := AModel.Name;
  FBounds := AModel.Bounds;
  FVolume.NumVerts := Length(AModel.Vertices);
  SetLength(FVolume.Verts, FVolume.NumVerts);
  for LIndex := 0 to FVolume.NumVerts - 1 do
  begin
    FVolume.Verts[LIndex].X := AModel.Vertices[LIndex].X;
    FVolume.Verts[LIndex].Y := AModel.Vertices[LIndex].Y;
    FVolume.Verts[LIndex].Z := AModel.Vertices[LIndex].Z;
    // no homogenous value
    FVolume.Verts[LIndex].W := 1;
  end;
  FVolume.Indexes := AModel.Indexes;
  FVolume.NumShadowIndexesNoCaps := AModel.NumShadowIndexesNoCaps;
  FVolume.NumShadowIndexesNoFrontCaps := AModel.NumShadowIndexesNoFrontCaps;
  FVolume.ShadowCapPlaneBits := AModel.ShadowCapPlaneBits;
  FVolume.Bounds := FBounds;
end;

function TD3ProcShadowModel.Name: AnsiString;
begin
  Result := FName;
end;

function TD3ProcShadowModel.Bounds: TGeoBounds;
begin
  Result := FBounds;
end;

function TD3ProcShadowModel.IsStaticWorldModel: Boolean;
begin
  Result := False;
end;

function TD3ProcShadowModel.NeedsPortalSky: Boolean;
begin
  Result := False;
end;

function TD3ProcShadowModel.ShadowVolume: TD3ShadowVolume;
begin
  Result := FVolume;
end;

end.
