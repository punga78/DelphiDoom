{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the model of an area of a .proc file      }
{                                                                              }
{  The bounds, the surfaces and the portal sky of a model of a .proc file      }
{  ("_areaN" and the inline models), as idRenderModelStatic answers them to    }
{  AddWorldModelEntities (RenderWorld_load.cpp) and to the frontend, of the    }
{  Doom 3 GPL Source Code. Copyright (C) 1999-2011 id Software LLC, a ZeniMax  }
{  Media company. This unit is derived from the Doom 3 GPL source code and is  }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.ProcAreaModel;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.Geometry.Bounds, DelphiDoom.MapFile.Proc.Model, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.Frontend.Types, DelphiDoom.D3Render.ModelSurfaces.Intf;

type
  /// <summary>
  ///   A model of a .proc file seen by the render world: its name, the bounds of the vertices of its surfaces
  ///   (cleared for a model with no vertices), whether a surface has the material of the portal sky (the name is
  ///   compared with the case, as <c>idStr ==</c>) and, for the frontend, its surfaces in the order of the file
  ///   (material, bounds of the vertices, indexes; every surface with indexes has silhouette edges, as the cleanup
  ///   of the static surfaces builds them). Everything is taken when it is made: the model of the file is not kept
  /// </summary>
  TD3ProcAreaModel = class(TInterfacedObject, ID3RenderModel, ID3RenderModelSurfaces)
  strict private
    FName: AnsiString;
    FBounds: TGeoBounds;
    FNeedsPortalSky: Boolean;
    FIsArea: Boolean;
    FSurfaces: TArray<TD3ModelSurface>;
  public
    /// <summary>The model of the file; <c>AIsArea</c> for the models _areaN</summary>
    constructor Create(const AModel: TProcModel; const AIsArea: Boolean);
    /// <summary>The name of the model</summary>
    function Name: AnsiString;
    /// <summary>The bounds of the vertices</summary>
    function Bounds: TGeoBounds;
    /// <summary>A model of an area</summary>
    function IsStaticWorldModel: Boolean;
    /// <summary>A surface uses textures/smf/portal_sky</summary>
    function NeedsPortalSky: Boolean;
    /// <summary>The number of surfaces</summary>
    function NumSurfaces: Integer;
    /// <summary>A surface of the file</summary>
    function Surface(const AIndex: Integer): TD3ModelSurface;
  end;

implementation

uses
  DelphiDoom.MapFile.Proc.Surface;

{ TD3ProcAreaModel }

constructor TD3ProcAreaModel.Create(const AModel: TProcModel; const AIsArea: Boolean);
var
  LSurface: TProcSurface;
  LIndex, LCount: Integer;
begin
  inherited Create;
  FName := AModel.Name;
  FIsArea := AIsArea;
  FBounds.Clear;
  SetLength(FSurfaces, AModel.Surfaces.Count);
  LCount := 0;
  for LSurface in AModel.Surfaces do
  begin
    if LSurface.Material = D3_PORTAL_SKY_MATERIAL then
      FNeedsPortalSky := True;
    FSurfaces[LCount].MaterialName := LSurface.Material;
    FSurfaces[LCount].Bounds.Clear;
    FSurfaces[LCount].NumIndexes := LSurface.NumIndexes;
    FSurfaces[LCount].HasSilEdges := LSurface.NumIndexes > 0;
    for LIndex := 0 to LSurface.NumVertices - 1 do
    begin
      FBounds.AddPoint(LSurface.Vertices[LIndex].Position);
      FSurfaces[LCount].Bounds.AddPoint(LSurface.Vertices[LIndex].Position);
    end;
    Inc(LCount);
  end;
end;

function TD3ProcAreaModel.Name: AnsiString;
begin
  Result := FName;
end;

function TD3ProcAreaModel.Bounds: TGeoBounds;
begin
  Result := FBounds;
end;

function TD3ProcAreaModel.IsStaticWorldModel: Boolean;
begin
  Result := FIsArea;
end;

function TD3ProcAreaModel.NeedsPortalSky: Boolean;
begin
  Result := FNeedsPortalSky;
end;

function TD3ProcAreaModel.NumSurfaces: Integer;
begin
  Result := Length(FSurfaces);
end;

function TD3ProcAreaModel.Surface(const AIndex: Integer): TD3ModelSurface;
begin
  Result := FSurfaces[AIndex];
end;

end.
