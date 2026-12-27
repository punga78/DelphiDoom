{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - MDR skeletal models of ioquake3: contracts  }
{  Based on ioquake3 (qcommon\qfiles.h), itself based on the Quake III Arena   }
{  GPL Source Code. Copyright (C) 1999-2005 Id Software, Inc. and the ioquake3 }
{  contributors. This unit is derived from that source code and is therefore  }
{  available under the GNU General Public License, version 2 or (at your       }
{  option) any later version.                                                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Mdr.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.Models.Mdr.Types;

type
  /// <summary>
  ///   An MDR model as R_LoadMDR leaves it: the frames (compressed bones already uncompressed) and the tags are shared
  ///   by the levels of detail
  /// </summary>
  IMdrModel = interface
    ['{5E2A9C41-7B3D-4F08-A6E1-93D0C4B7F215}']
    /// <summary>The name of the header (at most 63 characters, as Q_strncpyz copies it)</summary>
    function GetName: AnsiString;
    /// <summary>At least 1</summary>
    function GetNumFrames: Integer;
    /// <summary>0 or more (the loader of the C has no upper limit)</summary>
    function GetNumBones: Integer;
    /// <summary>numLODs of the file as it is: 0 or less means no level of detail (nothing is drawn)</summary>
    function GetNumLods: Integer;
    /// <summary>The tags</summary>
    function GetNumTags: Integer;
    /// <summary>EArgumentOutOfRangeException for a bad index</summary>
    function GetFrame(AIndex: Integer): TMdrFrame;
    /// <summary>EArgumentOutOfRangeException for a bad index</summary>
    function GetLod(AIndex: Integer): TMdrLod;
    /// <summary>EArgumentOutOfRangeException for a bad index</summary>
    function GetTag(AIndex: Integer): TMdrTag;
    /// <summary>The name of the header</summary>
    property Name: AnsiString read GetName;
    /// <summary>Frames of the model</summary>
    property NumFrames: Integer read GetNumFrames;
    /// <summary>Bones of every frame</summary>
    property NumBones: Integer read GetNumBones;
    /// <summary>Levels of detail (mod->numLods)</summary>
    property NumLods: Integer read GetNumLods;
    /// <summary>Tags of the model</summary>
    property NumTags: Integer read GetNumTags;
    /// <summary>Frame by position</summary>
    property Frames[AIndex: Integer]: TMdrFrame read GetFrame;
    /// <summary>Level of detail by position (0 is the most detailed)</summary>
    property Lods[AIndex: Integer]: TMdrLod read GetLod;
    /// <summary>Tag by position</summary>
    property Tags[AIndex: Integer]: TMdrTag read GetTag;
  end;

implementation

end.
