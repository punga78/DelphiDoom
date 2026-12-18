{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - IQ3PlayerFileFinder                         }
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
unit DelphiDoom.Models.Q3PlayerFileFinder.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.Models.Static.Md3.Intf, DelphiDoom.Models.Q3Player.Intf,
  DelphiDoom.Models.Q3Player.Skin.Types;

type
  /// <summary>CG_FindClientModelFile and CG_FindClientHeadFile: the file of a skin or an icon of a player</summary>
  IQ3PlayerFileFinder = interface
    ['{6D4A1F98-3C07-4E52-A8B6-F20E9D5C7B31}']
    /// <summary>
    ///   The body parts (base "lower", "upper"): AFileName is the file found; if there is none it is
    ///   the last name tried, as the buffer of the original
    /// </summary>
    function FindModelFile(const AContext: TQ3TeamContext; const ATeamName, AModelName, ASkinName,
      ABase, AExtension: AnsiString; out AFileName: AnsiString): Boolean;
    /// <summary>The head (base "head", "icon"); a head model starting with "*" is in the folder of the heads</summary>
    function FindHeadFile(const AContext: TQ3TeamContext; const ATeamName, AHeadModelName,
      AHeadSkinName, ABase, AExtension: AnsiString; out AFileName: AnsiString): Boolean;
  end;

implementation

end.
