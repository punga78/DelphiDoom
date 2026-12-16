{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - a model made of surfaces                  }
{                                                                              }
{  A render model given by its surfaces (the snapshot a dynamic model makes,   }
{  an idRenderModelStatic seen by the frontend). Written for the repository.   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.SurfaceModel;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Bounds, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Frontend.Types,
  DelphiDoom.D3Render.ModelSurfaces.Intf, DelphiDoom.D3Render.TriSurface.Intf,
  DelphiDoom.D3Render.ModelGeometry.Intf;

type
  /// <summary>
  ///   A model with the surfaces given: its bounds are those of all the surfaces (cleared without one); it is not
  ///   a model of an area unless told so and needs no portal sky. The surfaces may have their triangles (one for
  ///   every surface, nil for a surface without); without them the frontend decides without geometry
  /// </summary>
  TD3SurfaceModel = class(TInterfacedObject, ID3RenderModel, ID3RenderModelSurfaces, ID3RenderModelGeometry)
  strict private
    FName: AnsiString;
    FSurfaces: TArray<TD3ModelSurface>;
    FGeometries: TArray<ID3TriSurface>;
    FBounds: TGeoBounds;
    FIsStaticWorldModel: Boolean;
  public
    /// <summary>A model with these surfaces (copied), without triangles</summary>
    constructor Create(const AName: AnsiString; const ASurfaces: TArray<TD3ModelSurface>;
      const AIsStaticWorldModel: Boolean = False); overload;
    /// <summary>A model with these surfaces and their triangles (as many as the surfaces; copied)</summary>
    constructor Create(const AName: AnsiString; const ASurfaces: TArray<TD3ModelSurface>;
      const AGeometries: TArray<ID3TriSurface>); overload;
    /// <summary>The name</summary>
    function Name: AnsiString;
    /// <summary>The bounds of the surfaces</summary>
    function Bounds: TGeoBounds;
    /// <summary>As given</summary>
    function IsStaticWorldModel: Boolean;
    /// <summary>False</summary>
    function NeedsPortalSky: Boolean;
    /// <summary>The number of surfaces</summary>
    function NumSurfaces: Integer;
    /// <summary>A surface</summary>
    function Surface(const AIndex: Integer): TD3ModelSurface;
    /// <summary>The triangles of a surface, nil without</summary>
    function SurfaceGeometry(const AIndex: Integer): ID3TriSurface;
  end;

implementation

const
  SBadGeometries = 'TD3SurfaceModel: %d surfaces and %d triangle surfaces';

{ TD3SurfaceModel }

constructor TD3SurfaceModel.Create(const AName: AnsiString; const ASurfaces: TArray<TD3ModelSurface>;
  const AIsStaticWorldModel: Boolean);
var
  LIndex: Integer;
begin
  inherited Create;
  FName := AName;
  FSurfaces := Copy(ASurfaces);
  FIsStaticWorldModel := AIsStaticWorldModel;
  FBounds.Clear;
  for LIndex := 0 to High(FSurfaces) do
  begin
    FBounds.AddPoint(FSurfaces[LIndex].Bounds.Mins);
    FBounds.AddPoint(FSurfaces[LIndex].Bounds.Maxs);
  end;
end;

constructor TD3SurfaceModel.Create(const AName: AnsiString; const ASurfaces: TArray<TD3ModelSurface>;
  const AGeometries: TArray<ID3TriSurface>);
begin
  if Length(AGeometries) <> Length(ASurfaces) then
    raise ED3RenderException.CreateFmt(SBadGeometries, [Length(ASurfaces), Length(AGeometries)]);
  Create(AName, ASurfaces, False);
  FGeometries := Copy(AGeometries);
end;

function TD3SurfaceModel.Name: AnsiString;
begin
  Result := FName;
end;

function TD3SurfaceModel.Bounds: TGeoBounds;
begin
  Result := FBounds;
end;

function TD3SurfaceModel.IsStaticWorldModel: Boolean;
begin
  Result := FIsStaticWorldModel;
end;

function TD3SurfaceModel.NeedsPortalSky: Boolean;
begin
  Result := False;
end;

function TD3SurfaceModel.NumSurfaces: Integer;
begin
  Result := Length(FSurfaces);
end;

function TD3SurfaceModel.Surface(const AIndex: Integer): TD3ModelSurface;
begin
  Result := FSurfaces[AIndex];
end;

function TD3SurfaceModel.SurfaceGeometry(const AIndex: Integer): ID3TriSurface;
begin
  if Length(FGeometries) = 0 then
    Exit(nil);
  Result := FGeometries[AIndex];
end;

end.
