{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - MD4 skeletal models: contracts              }
{  Based on the Quake III Arena GPL Source Code (id Software).                 }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Md4.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.Models.Md4.Types;

type
  /// <summary>An MD4 model as the file has it: the frames and bones are shared by the levels of detail</summary>
  IMd4Model = interface
    ['{7C1E4A93-2D58-4F06-9B7A-81E3C5D20F64}']
    /// <summary>The name given to the reader</summary>
    function GetName: string;
    /// <summary>At least 1</summary>
    function GetNumFrames: Integer;
    /// <summary>0 to MD4_MAX_BONES</summary>
    function GetNumBones: Integer;
    /// <summary>At least 1</summary>
    function GetNumLods: Integer;
    /// <summary>EArgumentOutOfRangeException for a bad index</summary>
    function GetFrame(AIndex: Integer): TMd4Frame;
    /// <summary>EArgumentOutOfRangeException for a bad index</summary>
    function GetLod(AIndex: Integer): TMd4Lod;
    /// <summary>The name given to the reader</summary>
    property Name: string read GetName;
    /// <summary>Frames of the model</summary>
    property NumFrames: Integer read GetNumFrames;
    /// <summary>Bones of every frame</summary>
    property NumBones: Integer read GetNumBones;
    /// <summary>Levels of detail</summary>
    property NumLods: Integer read GetNumLods;
    /// <summary>Frame by position</summary>
    property Frames[AIndex: Integer]: TMd4Frame read GetFrame;
    /// <summary>Level of detail by position (0 is the one drawn)</summary>
    property Lods[AIndex: Integer]: TMd4Lod read GetLod;
  end;

implementation

end.
