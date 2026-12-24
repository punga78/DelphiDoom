{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - MD4 skeletal models: reader contract        }
{  Based on the Quake III Arena GPL Source Code (id Software).                 }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Md4Reader.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.Models.Md4.Intf;

type
  /// <summary>R_LoadMD4 of renderer\tr_model.c</summary>
  IMd4Reader = interface
    ['{B4A90D27-6E13-4C8A-A05F-2D7918C6E3B1}']
    /// <summary>
    ///   Decodes a little endian MD4 file. EMd4Exception for another version, no frames, no level of detail, too many
    ///   bones, vertexes or triangles, or a table, bone or vertex number out of the file
    /// </summary>
    function Read(const AData: TBytes; const AName: AnsiString): IMd4Model;
  end;

implementation

end.
