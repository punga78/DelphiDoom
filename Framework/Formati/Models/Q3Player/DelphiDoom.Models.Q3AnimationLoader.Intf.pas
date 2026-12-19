{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - IQ3AnimationLoader                          }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): cgame\          }
{  cg_players.c, cgame\cg_ents.c, renderer\tr_model.c. Copyright (C) 1999-2005 }
{  Id Software, Inc. This unit is derived from the Quake III Arena source code }
{  and is therefore available under the GNU General Public License, version 2  }
{  or (at your option) any later version.                                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Q3AnimationLoader.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Models.Static.Md3.Intf,
  DelphiDoom.Models.Q3Player.Types, DelphiDoom.Models.Q3Player.Intf;

type
  /// <summary>Reads the animation file from a source and parses it</summary>
  IQ3AnimationLoader = interface
    ['{F1D7A3B6-2E84-4C59-B037-6A9C5E1D8F20}']
    /// <summary>Raises EQ3AnimationMissingException if the source has no such file</summary>
    function Load(const AFileName: string): IQ3AnimationConfig;
  end;

implementation

end.
