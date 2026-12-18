{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - a snapshot of a model with its overlays   }
{                                                                              }
{  The model that idRenderModelOverlay::AddOverlaySurfacesToModel leaves: the  }
{  surfaces of the snapshot of a dynamic model, then one surface for every     }
{  overlay material. Written for the repository (the original adds the         }
{  surfaces to the snapshot; here the snapshot is not changed).                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.OverlaidModel;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Bounds, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.Decal.Types, DelphiDoom.D3Render.ModelSurfaces.Intf, DelphiDoom.D3Render.TriSurface.Intf,
  DelphiDoom.D3Render.ModelGeometry.Intf, DelphiDoom.D3Render.OverlaidModel.Intf;

type
  /// <summary>
  ///   The surfaces of a snapshot followed by one surface for every overlay material (positions of the pose, the
  ///   overlay material, no silhouette edges). Name, bounds and the other answers are those of the snapshot
  /// </summary>
  TD3OverlaidModel = class(TInterfacedObject, ID3RenderModel, ID3RenderModelSurfaces, ID3RenderModelGeometry,
    ID3OverlaidModel)
  strict private
    FBase: ID3RenderModel;
    FBaseSurfaces: ID3RenderModelSurfaces;
    FBaseGeometry: ID3RenderModelGeometry;
    FOverlays: TArray<TD3OverlayGeometry>;
    FOverlayTris: TArray<ID3TriSurface>;
  public
    /// <summary>The snapshot (with ID3RenderModelSurfaces) and the overlay surfaces made on it</summary>
    constructor Create(const ABase: ID3RenderModel; const AOverlays: TArray<TD3OverlayGeometry>);
    /// <summary>The name of the snapshot</summary>
    function Name: AnsiString;
    /// <summary>The bounds of the snapshot</summary>
    function Bounds: TGeoBounds;
    /// <summary>As the snapshot</summary>
    function IsStaticWorldModel: Boolean;
    /// <summary>As the snapshot</summary>
    function NeedsPortalSky: Boolean;
    /// <summary>The surfaces of the snapshot and the overlays</summary>
    function NumSurfaces: Integer;
    /// <summary>A surface</summary>
    function Surface(const AIndex: Integer): TD3ModelSurface;
    /// <summary>The triangles of a surface</summary>
    function SurfaceGeometry(const AIndex: Integer): ID3TriSurface;
    /// <summary>The snapshot</summary>
    function BaseModel: ID3RenderModel;
    /// <summary>The number of overlay surfaces</summary>
    function NumOverlaySurfaces: Integer;
    /// <summary>An overlay surface</summary>
    function OverlaySurface(const AIndex: Integer): TD3OverlayGeometry;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Render.TriSurface;

const
  SNoSurfaces = 'TD3OverlaidModel: the model %s has no surfaces';

{ TD3OverlaidModel }

constructor TD3OverlaidModel.Create(const ABase: ID3RenderModel; const AOverlays: TArray<TD3OverlayGeometry>);
var
  LIndex: Integer;
begin
  inherited Create;
  FBase := ABase;
  if not Supports(ABase, ID3RenderModelSurfaces, FBaseSurfaces) then
    raise ED3RenderException.CreateFmt(SNoSurfaces, [string(ABase.Name)]);
  if not Supports(ABase, ID3RenderModelGeometry, FBaseGeometry) then
    FBaseGeometry := nil;
  FOverlays := Copy(AOverlays);
  SetLength(FOverlayTris, Length(FOverlays));
  for LIndex := 0 to High(FOverlays) do
    FOverlayTris[LIndex] := TD3TriSurface.Create(FOverlays[LIndex].Verts, FOverlays[LIndex].Indexes,
      FOverlays[LIndex].Indexes, nil, False);
end;

function TD3OverlaidModel.Name: AnsiString;
begin
  Result := FBase.Name;
end;

function TD3OverlaidModel.Bounds: TGeoBounds;
begin
  Result := FBase.Bounds;
end;

function TD3OverlaidModel.IsStaticWorldModel: Boolean;
begin
  Result := FBase.IsStaticWorldModel;
end;

function TD3OverlaidModel.NeedsPortalSky: Boolean;
begin
  Result := FBase.NeedsPortalSky;
end;

function TD3OverlaidModel.NumSurfaces: Integer;
begin
  Result := FBaseSurfaces.NumSurfaces + Length(FOverlays);
end;

function TD3OverlaidModel.Surface(const AIndex: Integer): TD3ModelSurface;
var
  LOverlay: Integer;
begin
  if AIndex < FBaseSurfaces.NumSurfaces then
    Exit(FBaseSurfaces.Surface(AIndex));
  LOverlay := AIndex - FBaseSurfaces.NumSurfaces;
  Result := Default(TD3ModelSurface);
  Result.MaterialName := FOverlays[LOverlay].MaterialName;
  Result.Bounds := FOverlays[LOverlay].Bounds;
  Result.NumIndexes := Length(FOverlays[LOverlay].Indexes);
  Result.HasSilEdges := False;
end;

function TD3OverlaidModel.SurfaceGeometry(const AIndex: Integer): ID3TriSurface;
begin
  if AIndex >= FBaseSurfaces.NumSurfaces then
    Exit(FOverlayTris[AIndex - FBaseSurfaces.NumSurfaces]);
  if not Assigned(FBaseGeometry) then
    Exit(nil);
  Result := FBaseGeometry.SurfaceGeometry(AIndex);
end;

function TD3OverlaidModel.BaseModel: ID3RenderModel;
begin
  Result := FBase;
end;

function TD3OverlaidModel.NumOverlaySurfaces: Integer;
begin
  Result := Length(FOverlays);
end;

function TD3OverlaidModel.OverlaySurface(const AIndex: Integer): TD3OverlayGeometry;
begin
  Result := FOverlays[AIndex];
end;

end.
