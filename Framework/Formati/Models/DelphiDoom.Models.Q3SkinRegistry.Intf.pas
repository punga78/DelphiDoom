{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - IQ3SkinRegistry                             }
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
unit DelphiDoom.Models.Q3SkinRegistry.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.Models.Static.Md3.Intf, DelphiDoom.Models.Q3Player.Intf,
  DelphiDoom.Models.Q3Player.Skin.Types, DelphiDoom.Models.Q3Player.Skin.Intf;

type
  /// <summary>RE_RegisterSkin and R_GetSkinByHandle: the skins of the renderer, by handle</summary>
  IQ3SkinRegistry = interface
    /// <summary>Getter of SkinCount: always at least 1 because of the default skin at handle 0.</summary>
    ['{C5F09A3E-6B21-47D8-8E14-D93A7B0F2C56}']
    function GetSkinCount: Integer;
    /// <summary>tr.numSkins: the default skin and the ones registered, the failed ones too</summary>
    property SkinCount: Integer read GetSkinCount;
    /// <summary>The handle of the skin, 0 (the default skin) if the name is wrong or the file gives no surface</summary>
    function RegisterSkin(const AName: AnsiString): Integer;
    /// <summary>The skin of a handle; the default skin for 0 or a handle that does not exist</summary>
    function GetSkin(const AHandle: Integer): IQ3Skin;
  end;

implementation

end.
