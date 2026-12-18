{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - IQ3SkinParser                               }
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
unit DelphiDoom.Models.Q3SkinParser.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.Models.Static.Md3.Intf, DelphiDoom.Models.Q3Player.Intf,
  DelphiDoom.Models.Q3Player.Skin.Types, DelphiDoom.Models.Q3Player.Skin.Intf;

type
  /// <summary>The text of a .skin file (the loop of RE_RegisterSkin) as a skin</summary>
  IQ3SkinParser = interface
    ['{91E2B64F-0D3A-4C78-A5B9-2F7E8C1D4A60}']
    /// <summary>nil when the file names no surface (the original then uses the default skin)</summary>
    function Parse(const AName, AText: AnsiString): IQ3Skin;
  end;

implementation

end.
