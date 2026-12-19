{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - IQ3AnimationParser                          }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): cgame\          }
{  cg_players.c, cgame\cg_ents.c, renderer\tr_model.c. Copyright (C) 1999-2005 }
{  Id Software, Inc. This unit is derived from the Quake III Arena source code }
{  and is therefore available under the GNU General Public License, version 2  }
{  or (at your option) any later version.                                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Q3AnimationParser.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Models.Static.Md3.Intf,
  DelphiDoom.Models.Q3Player.Types, DelphiDoom.Models.Q3Player.Intf;

type
  /// <summary>CG_ParseAnimationFile on a text</summary>
  IQ3AnimationParser = interface
    ['{A4C83E91-5D27-4B60-9F13-0E6B2A7D8C45}']
    /// <summary>Raises EQ3PlayerException (with the line) when the text is not an animation file</summary>
    function Parse(const AText: AnsiString; const AFileName: string): IQ3AnimationConfig;
  end;

implementation

end.
