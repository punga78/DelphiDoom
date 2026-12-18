{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - IQ3ModelSource                              }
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
unit DelphiDoom.Models.Q3ModelSource.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.Models.Static.Md3.Intf, DelphiDoom.Models.Q3Player.Intf,
  DelphiDoom.Models.Q3Player.Skin.Types;

type
  /// <summary>RE_RegisterModel of an MD3: the model of a file, nil if there is none</summary>
  IQ3ModelSource = interface
    /// <summary>
    /// Loads the MD3 of a game path.
    /// </summary>
    /// <returns>The model, or nil (with a warning) for an empty or overlong name, a missing file or a damaged MD3.</returns>
    ['{F2C61B85-9E40-4D37-A1B8-0C5D3E7A9246}']
    function RegisterModel(const AFileName: AnsiString): IMd3Model;
  end;

implementation

end.
