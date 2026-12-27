{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - MDR skeletal models of ioquake3: types      }
{  Based on ioquake3 (qcommon\qfiles.h, renderergl1\tr_model.c), itself based  }
{  on the Quake III Arena GPL Source Code. Copyright (C) 1999-2005 Id Software, }
{  Inc. and the ioquake3 contributors. This unit is derived from that source   }
{  code and is therefore available under the GNU General Public License,       }
{  version 2 or (at your option) any later version.                            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Mdr.Types;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils;

const
  /// <summary>"RDM5" read as a little endian integer (MDR_IDENT)</summary>
  MDR_IDENT = $354D4452;
  MDR_VERSION = 2;
  /// <summary>MDR_MAX_BONES: the size of the work array of RB_MDRSurfaceAnim (the loader does not check it)</summary>
  MDR_MAX_BONES = 128;
  MDR_MAX_PATH = 64;
  MDR_FRAME_NAME_SIZE = 16;
  MDR_TAG_NAME_SIZE = 32;
  MDR_SHADER_MAX_VERTEXES = 1000;
  MDR_SHADER_MAX_INDEXES = 6 * MDR_SHADER_MAX_VERTEXES;
  /// <summary>A bone is a 3 x 4 matrix by rows</summary>
  MDR_BONE_FLOATS = 12;
  /// <summary>The bytes of a compressed bone (mdrCompBone_t)</summary>
  MDR_COMPRESSED_BONE_BYTES = 24;

type
  /// <summary>Why a file is not a model that can be drawn</summary>
  TMdrLoadError = (
    /// <summary>"has wrong version" of R_LoadMDR</summary>
    mleVersion,
    /// <summary>"Header ... is broken. Wrong filesize declared!"</summary>
    mleFileSize,
    /// <summary>"has broken structure": a count or the end of the file does not leave room for the data</summary>
    mleStructure,
    /// <summary>"has no frames"</summary>
    mleNoFrames,
    /// <summary>"has more than 999 verts"</summary>
    mleVertexes,
    /// <summary>"has more than 1999 triangles"</summary>
    mleTriangles,
    /// <summary>A block the counts and offsets name is not in the file (the C reads outside the buffer)</summary>
    mleOutOfFile,
    /// <summary>A bone or vertex number names nothing (the C reads outside the model when drawing)</summary>
    mleBadIndex);

  /// <summary>A file that is not an MDR model that can be drawn</summary>
  EMdrException = class(Exception)
  strict private
    FReason: TMdrLoadError;
  public
    /// <summary>The message and the reason</summary>
    constructor CreateReason(AReason: TMdrLoadError; const AMessage: string);
    /// <summary>What R_LoadMDR would have said, or the check that the C does not make</summary>
    property Reason: TMdrLoadError read FReason;
  end;

  TMdrVector = array[0..2] of Single;

  /// <summary>mdrHeader_t as it is in the file (104 bytes)</summary>
  TMdrFileHeader = packed record
    Ident: Integer;
    Version: Integer;
    Name: array[0..MDR_MAX_PATH - 1] of AnsiChar;
    NumFrames: Integer;
    NumBones: Integer;
    /// <summary>Negative for compressed frames: the frames are at -OfsFrames</summary>
    OfsFrames: Integer;
    NumLods: Integer;
    OfsLods: Integer;
    NumTags: Integer;
    OfsTags: Integer;
    OfsEnd: Integer;
  end;

  /// <summary>The fixed part of mdrFrame_t and mdrCompFrame_t (40 bytes): the name and the bones follow</summary>
  TMdrFileFrameHeader = packed record
    BoundsMin: TMdrVector;
    BoundsMax: TMdrVector;
    LocalOrigin: TMdrVector;
    Radius: Single;
  end;

  /// <summary>mdrLOD_t (12 bytes)</summary>
  TMdrFileLod = packed record
    NumSurfaces: Integer;
    OfsSurfaces: Integer;
    OfsEnd: Integer;
  end;

  /// <summary>mdrSurface_t (168 bytes); the offsets are from the start of the surface</summary>
  TMdrFileSurface = packed record
    Ident: Integer;
    Name: array[0..MDR_MAX_PATH - 1] of AnsiChar;
    Shader: array[0..MDR_MAX_PATH - 1] of AnsiChar;
    ShaderIndex: Integer;
    OfsHeader: Integer;
    NumVerts: Integer;
    OfsVerts: Integer;
    NumTriangles: Integer;
    OfsTriangles: Integer;
    NumBoneReferences: Integer;
    OfsBoneReferences: Integer;
    OfsEnd: Integer;
  end;

  /// <summary>The fixed part of mdrVertex_t (24 bytes): NumWeights mdrWeight_t follow</summary>
  TMdrFileVertex = packed record
    Normal: TMdrVector;
    TexCoords: array[0..1] of Single;
    NumWeights: Integer;
  end;

  /// <summary>mdrWeight_t (20 bytes)</summary>
  TMdrFileWeight = packed record
    BoneIndex: Integer;
    BoneWeight: Single;
    Offset: TMdrVector;
  end;

  /// <summary>mdrTag_t (36 bytes)</summary>
  TMdrFileTag = packed record
    BoneIndex: Integer;
    Name: array[0..MDR_TAG_NAME_SIZE - 1] of AnsiChar;
  end;

  /// <summary>mdrCompBone_t: twelve little endian 16 bit numbers</summary>
  TMdrCompressedBone = packed array[0..MDR_COMPRESSED_BONE_BYTES - 1] of Byte;

  /// <summary>mdrBone_t: a 3 x 4 matrix by rows (48 bytes)</summary>
  TMdrBoneMatrix = packed array[0..MDR_BONE_FLOATS - 1] of Single;

  /// <summary>mdrWeight_t: the pull of one bone on a vertex</summary>
  TMdrWeight = record
    BoneIndex: Integer;
    BoneWeight: Single;
    Offset: TMdrVector;
  end;

  /// <summary>mdrVertex_t; its weights are a run of the weights of the surface</summary>
  TMdrVertex = record
    Normal: TMdrVector;
    S, T: Single;
    FirstWeight: Integer;
    NumWeights: Integer;
  end;

  /// <summary>mdrSurface_t: the name is lowercased, the shader is a name</summary>
  TMdrSurface = record
    Name: AnsiString;
    Shader: AnsiString;
    Vertexes: TArray<TMdrVertex>;
    Weights: TArray<TMdrWeight>;
    /// <summary>Three vertex numbers per triangle</summary>
    Triangles: TArray<Integer>;
  end;

  /// <summary>mdrLOD_t</summary>
  TMdrLod = record
    Surfaces: TArray<TMdrSurface>;
  end;

  /// <summary>mdrFrame_t: the bones are MDR_BONE_FLOATS floats each; a compressed frame has no name</summary>
  TMdrFrame = record
    BoundsMin, BoundsMax, LocalOrigin: TMdrVector;
    Radius: Single;
    Name: AnsiString;
    Bones: TArray<Single>;
  end;

  /// <summary>mdrTag_t: a tag is the matrix of a bone</summary>
  TMdrTag = record
    BoneIndex: Integer;
    Name: AnsiString;
  end;

implementation

{ EMdrException }

constructor EMdrException.CreateReason(AReason: TMdrLoadError; const AMessage: string);
begin
  inherited Create(AMessage);
  FReason := AReason;
end;

end.
