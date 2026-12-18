{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - IQ3FileProbe                                }
{  the files of a player model: contracts                                      }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): renderer\       }
{  tr_image.c (RE_RegisterSkin), renderer\tr_model.c, renderer\tr_mesh.c and   }
{  cgame\cg_players.c. Copyright (C) 1999-2005 Id Software, Inc. This unit is  }
{  derived from the Quake III Arena source code and is therefore available     }
{  under the GNU General Public License, version 2 or (at your option) any     }
{  later version.                                                              }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Q3FileProbe.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.Models.Static.Md3.Intf, DelphiDoom.Models.Q3Player.Intf,
  DelphiDoom.Models.Q3Player.Skin.Types;

type
  /// <summary>trap_FS_FOpenFile of CG_FileExists: the length of a file</summary>
  IQ3FileProbe = interface
    ['{0B8E3D72-A94C-4F15-B6D0-5E1C7A29F483}']
    /// <summary>The bytes of the file, a negative number if it does not exist</summary>
    function FileLength(const AFileName: string): Integer;
  end;

implementation

end.
