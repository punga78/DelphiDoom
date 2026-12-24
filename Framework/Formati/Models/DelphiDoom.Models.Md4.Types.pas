{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - MD4 skeletal models: types                  }
{  Based on the Quake III Arena GPL Source Code (id Software).                 }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Md4.Types;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils;

const
  /// <summary>"IDP4" read as a little endian integer (MD4_IDENT)</summary>
  MD4_IDENT = $34504449;
  MD4_VERSION = 1;
  MD4_MAX_BONES = 128;
  MD4_MAX_PATH = 64;
  MD4_SHADER_MAX_VERTEXES = 1000;
  MD4_SHADER_MAX_INDEXES = 6 * MD4_SHADER_MAX_VERTEXES;
  MD4_BONE_FLOATS = 12;

type
  /// <summary>A file that is not an MD4 model that can be drawn</summary>
  EMd4Exception = class(Exception);

  TMd4Vector = array[0..2] of Single;

  /// <summary>md4Weight_t: the pull of one bone on a vertex</summary>
  TMd4Weight = record
    BoneIndex: Integer;
    BoneWeight: Single;
    Offset: TMd4Vector;
  end;

  /// <summary>md4Vertex_t; its weights are a run of the weights of the surface</summary>
  TMd4Vertex = record
    Normal: TMd4Vector;
    S, T: Single;
    FirstWeight: Integer;
    NumWeights: Integer;
  end;

  /// <summary>md4Surface_t: the name is lowercased, the shader is a name</summary>
  TMd4Surface = record
    Name: AnsiString;
    Shader: AnsiString;
    Vertexes: TArray<TMd4Vertex>;
    Weights: TArray<TMd4Weight>;
    /// <summary>Three vertex numbers per triangle</summary>
    Triangles: TArray<Integer>;
  end;

  /// <summary>md4LOD_t</summary>
  TMd4Lod = record
    Surfaces: TArray<TMd4Surface>;
  end;

  /// <summary>md4Frame_t: the bones are MD4_BONE_FLOATS floats each (a 3 x 4 matrix by rows)</summary>
  TMd4Frame = record
    BoundsMin, BoundsMax, LocalOrigin: TMd4Vector;
    Radius: Single;
    Bones: TArray<Single>;
  end;

implementation

end.
