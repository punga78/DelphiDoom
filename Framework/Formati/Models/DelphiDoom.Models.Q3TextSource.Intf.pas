{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - IQ3TextSource                               }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): cgame\          }
{  cg_players.c, cgame\cg_ents.c, renderer\tr_model.c. Copyright (C) 1999-2005 }
{  Id Software, Inc. This unit is derived from the Quake III Arena source code }
{  and is therefore available under the GNU General Public License, version 2  }
{  or (at your option) any later version.                                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Q3TextSource.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Models.Static.Md3.Intf,
  DelphiDoom.Models.Q3Player.Types;

type
  /// <summary>The text of a file, from wherever the caller keeps it (a pak, a folder, the memory of a test)</summary>
  IQ3TextSource = interface
    ['{2B9D6F18-4C35-4E7A-8A01-D5F7E3B20C64}']
    /// <summary>The bytes of the file as text; empty if the file does not exist</summary>
    function ReadText(const AFileName: string): AnsiString;
  end;

implementation

end.
