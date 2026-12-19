{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer - the types of the marks on the walls        }
{                                                                              }
{  markFragment_t of tr_types.h and the limits of renderer\tr_marks.c, for     }
{  TQ3MarkFragments, the host adapter and their tests. Based on the Quake III  }
{  Arena GPL Source Code (id Software). Copyright (C) 1999-2005 Id Software,   }
{  Inc. This unit is derived from the Quake III Arena source code and is       }
{  therefore available under the GNU General Public License, version 2 or (at  }
{  your option) any later version.                                             }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Mark.Types;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  DelphiDoom.Collision.Q3.Types;

const
  /// <summary>
  ///   MAX_VERTS_ON_POLY of tr_marks.c: the points of the polygon that make its planes, and of a fragment
  /// </summary>
  Q3_MARK_MAX_POLYGON_POINTS = 64;
  /// <summary>The surfaces R_MarkFragments looks at (surfaces[64]: the list stops there)</summary>
  Q3_MARK_MAX_SURFACES = 64;

type
  /// <summary>markFragment_t: where the points of a fragment are in the point buffer</summary>
  TQ3MarkFragment = record
    FirstPoint: Integer;
    NumPoints: Integer;
  end;

  /// <summary>What a world surface lets the marks know of its shader: shader_t.surfaceFlags and contentFlags</summary>
  TQ3MarkSurfaceFlags = record
    SurfaceFlags: Integer;
    ContentFlags: Integer;
  end;

  /// <summary>The answer of R_MarkFragments: the point buffer and the fragments, as many as the C writes</summary>
  TQ3MarkResult = record
    /// <summary>The points written (PointCount of them)</summary>
    Points: TArray<TQ3Vec3>;
    PointCount: Integer;
    /// <summary>The fragments written (FragmentCount of them: the value R_MarkFragments returns)</summary>
    Fragments: TArray<TQ3MarkFragment>;
    FragmentCount: Integer;
  end;

implementation

end.
