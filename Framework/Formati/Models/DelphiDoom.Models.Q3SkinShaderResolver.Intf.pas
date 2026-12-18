{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - IQ3SkinShaderResolver                       }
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
unit DelphiDoom.Models.Q3SkinShaderResolver.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.Models.Static.Md3.Intf, DelphiDoom.Models.Q3Player.Intf,
  DelphiDoom.Models.Q3Player.Skin.Types, DelphiDoom.Models.Q3Player.Skin.Intf;

type
  /// <summary>R_AddMD3Surfaces: the shader of every surface of a model</summary>
  IQ3SkinShaderResolver = interface
    ['{47B9E0D3-1A5F-4C86-93E7-8D2B6F0C1A54}']
    /// <summary>
    ///   One name for each surface of the model, empty for the default shader. With a skin the
    ///   shader is the one of the surface of the same name; without it (the handle was 0) the shader
    ///   of the model at ASkinNumber mod the shaders of the surface. A negative skin number raises
    ///   EArgumentOutOfRangeException.
    /// </summary>
    function Resolve(const AModel: IMd3Model; const ASkin: IQ3Skin; const ASkinNumber: Integer): TArray<AnsiString>;
  end;

implementation

end.
