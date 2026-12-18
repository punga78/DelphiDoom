{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - static models: MD3 (Quake 3), contracts     }
{                                                                              }
{  Based on the Doom 3 GPL Source Code (id Software): renderer\Model_md3.cpp,  }
{  renderer\Model_local.h. Copyright (C) 1999-2011 id Software LLC, a ZeniMax  }
{  Media company. This unit is derived from the Doom 3 GPL source code and is  }
{  therefore available under the GNU General Public License, version 3 or (at  }
{  your option) any later version, with the additional terms of the Doom 3     }
{  Source Code License (Reference\doom3\COPYING.txt: preservation of legal     }
{  notices and trademarks, no use of the licensors' names for publicity,       }
{  warranty disclaimer). The repository as a whole is GPL v2 or later.         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Static.Md3.Intf;

interface

uses
  System.SysUtils,
  DelphiDoom.Geometry.Bounds,
  DelphiDoom.Models.Static.Intf,
  DelphiDoom.Models.Static.Md3.Types;

type
  /// <summary>
  ///   An MD3 model as the file has it (idRenderModelMD3): frames, tags and surfaces with the
  ///   vertexes of every frame, and the instance for a frame or between two frames
  /// </summary>
  IMd3Model = interface
    /// <summary>Name passed to the reader, normally the file name (the name inside the file is ignored).</summary>
    ['{5D2B8F10-7A43-4E96-B1C7-3F8A0E6D9C52}']
    function GetName: string;
    /// <summary>Number of frames of the model; the reader guarantees at least 1.</summary>
    function GetNumFrames: Integer;
    /// <summary>Tags in each frame; every frame has the same number.</summary>
    function GetNumTags: Integer;
    /// <summary>Number of surfaces (meshes) of the model.</summary>
    function GetNumSurfaces: Integer;
    /// <summary>Bounds, local origin, radius and name of one frame.</summary>
    /// <param name="AIndex">Zero based frame number.</param>
    /// <remarks>Raises EStaticModelException when the frame does not exist.</remarks>
    function GetFrame(const AIndex: Integer): TMd3Frame;
    /// <summary>Tag ATag of frame AFrame: name, origin and the three axis vectors.</summary>
    /// <param name="AFrame">Zero based frame number.</param>
    /// <param name="ATag">Zero based tag number, 0 to NumTags - 1.</param>
    /// <remarks>
    /// Raises EStaticModelException for a bad frame and EArgumentOutOfRangeException for a bad tag.
    /// </remarks>
    function GetTag(const AFrame, ATag: Integer): TMd3Tag;
    /// <summary>Surface record with all frames of vertexes, triangles, texture points and shader names.</summary>
    /// <param name="AIndex">Zero based surface number.</param>
    /// <remarks>Raises EArgumentOutOfRangeException when out of range.</remarks>
    function GetSurface(const AIndex: Integer): TMd3Surface;
    /// <summary>Model name as given to Read.</summary>
    property Name: string read GetName;
    /// <summary>Frames in the file; Frames accepts 0 to NumFrames - 1.</summary>
    property NumFrames: Integer read GetNumFrames;
    /// <summary>The tags of every frame</summary>
    property NumTags: Integer read GetNumTags;
    /// <summary>Surfaces in the file; Surfaces accepts 0 to NumSurfaces - 1.</summary>
    property NumSurfaces: Integer read GetNumSurfaces;
    /// <summary>Frame by position; EStaticModelException for a bad index.</summary>
    property Frames[const AIndex: Integer]: TMd3Frame read GetFrame;
    /// <summary>The tag ATag of the frame AFrame</summary>
    property Tags[const AFrame, ATag: Integer]: TMd3Tag read GetTag;
    /// <summary>Surface by position; EArgumentOutOfRangeException for a bad index.</summary>
    property Surfaces[const AIndex: Integer]: TMd3Surface read GetSurface;
    /// <summary>idRenderModelMD3::Bounds with an entity: the box of the first frame</summary>
    function Bounds: TGeoBounds;
    /// <summary>
    ///   idRenderModelMD3::InstantiateDynamicModel: a static model with the vertexes of AFrame, or
    ///   the interpolation between AOldFrame and AFrame by ABackLerp (the weight of the old
    ///   frame, 0 for none): the position is xyz * (1/64); texture coordinates and indexes as in
    ///   the file; the normals and tangents are not computed (as in the original).
    /// </summary>
    function Instantiate(const AFrame, AOldFrame: Integer; const ABackLerp: Single): IStaticModel;
  end;

  /// <summary>Reads the bytes of an .md3 file into a model with all its frames</summary>
  IMd3Reader = interface
    ['{C47E91A8-2B3D-4F56-8E10-6A9D5B2C7F83}']
    /// <summary>Raises EStaticModelException when the file cannot be read</summary>
    function Read(const AData: TBytes; const AName: string): IMd3Model;
  end;

implementation

end.
