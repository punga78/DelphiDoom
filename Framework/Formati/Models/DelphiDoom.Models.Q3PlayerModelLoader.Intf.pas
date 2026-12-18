{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - IQ3PlayerModelLoader                        }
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
unit DelphiDoom.Models.Q3PlayerModelLoader.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.Models.Static.Md3.Intf, DelphiDoom.Models.Q3Player.Intf,
  DelphiDoom.Models.Q3Player.Skin.Types, DelphiDoom.Models.Q3PlayerModel.Intf;

type
  /// <summary>CG_RegisterClientModelname</summary>
  IQ3PlayerModelLoader = interface
    ['{5E83C7A1-D92B-4F60-B418-A06D1C9E3F72}']
    /// <summary>
    ///   False (with the warnings of the original in the log) when a file is missing; a malformed
    ///   animation.cfg raises EQ3PlayerException, which is a fatal error in the game
    /// </summary>
    function Load(const ARequest: TQ3PlayerModelRequest; out AModel: IQ3PlayerModel): Boolean;
  end;

implementation

end.
