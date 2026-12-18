{******************************************************************************}
{                                                                              }
{  DelphiDoom: map file library - a "shadowModel" of a .proc file              }
{                                                                              }
{  Model of the shadow volume that idRenderWorldLocal::ParseShadowModel        }
{  builds (RenderWorld_load.cpp), Doom 3 GPL Source Code. Based on the Doom 3  }
{  GPL Source Code (id Software). Copyright (C) 1999-2011 id Software LLC, a   }
{  ZeniMax Media company. This unit is derived from the Doom 3 GPL source      }
{  code and is therefore available under the GNU General Public License,       }
{  version 3 or (at your option) any later version, with the additional terms  }
{  of the Doom 3 Source Code License (Reference\doom3\COPYING.txt:             }
{  preservation of legal notices and trademarks, no use of the licensors'      }
{  names for publicity, warranty disclaimer). The repository as a whole is     }
{  GPL v2 or later.                                                            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.MapFile.Proc.ShadowModel;

interface

uses
  DelphiDoom.Geometry.Vec3, DelphiDoom.Geometry.Bounds;

type
  /// <summary>
  ///   The shadow volume of a light ("_prelight_NAME"): the vertices (the fourth coordinate,
  ///   always 1 in the original, is not stored), the indexes, the two counts that separate the
  ///   caps from the sides and the bits of the cap planes
  /// </summary>
  TProcShadowModel = class
  strict private
    FName: AnsiString;
    FNumShadowIndexesNoCaps: Integer;
    FNumShadowIndexesNoFrontCaps: Integer;
    FShadowCapPlaneBits: Integer;
    FVertices: TArray<TGeoVec3>;
    FIndexes: TArray<Integer>;
  public
    /// <summary>Creates a shadow model with the given name and no vertices or indexes.</summary>
    constructor Create(const AName: AnsiString);
    /// <summary>Name of the shadow model, "_prelight_NAME" for the light NAME.</summary>
    property Name: AnsiString read FName write FName;
    /// <summary>Number of indexes that draw the volume without its caps.</summary>
    property NumShadowIndexesNoCaps: Integer read FNumShadowIndexesNoCaps write FNumShadowIndexesNoCaps;
    /// <summary>Number of indexes that draw the volume without the front caps.</summary>
    property NumShadowIndexesNoFrontCaps: Integer read FNumShadowIndexesNoFrontCaps
      write FNumShadowIndexesNoFrontCaps;
    /// <summary>Bit mask of the planes whose caps are in the volume, as the file gives it.</summary>
    property ShadowCapPlaneBits: Integer read FShadowCapPlaneBits write FShadowCapPlaneBits;
    /// <summary>
    ///   Positions of the vertices of the volume in world units; the fourth coordinate is not stored.
    /// </summary>
    property Vertices: TArray<TGeoVec3> read FVertices write FVertices;
    /// <summary>Indexes into <c>Vertices</c>, three for every triangle.</summary>
    property Indexes: TArray<Integer> read FIndexes write FIndexes;
    /// <summary>The bounds of the vertices (cleared, as idBounds::Clear, when there are none)</summary>
    function Bounds: TGeoBounds;
  end;

implementation

{ TProcShadowModel }

constructor TProcShadowModel.Create(const AName: AnsiString);
begin
  inherited Create;
  FName := AName;
end;

function TProcShadowModel.Bounds: TGeoBounds;
var
  LIndex: Integer;
begin
  Result := TGeoBounds.Cleared;
  for LIndex := 0 to High(FVertices) do
    Result.AddPoint(FVertices[LIndex]);
end;

end.
