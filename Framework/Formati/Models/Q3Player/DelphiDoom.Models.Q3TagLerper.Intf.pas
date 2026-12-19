{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - IQ3TagLerper                                }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): cgame\          }
{  cg_players.c, cgame\cg_ents.c, renderer\tr_model.c. Copyright (C) 1999-2005 }
{  Id Software, Inc. This unit is derived from the Quake III Arena source code }
{  and is therefore available under the GNU General Public License, version 2  }
{  or (at your option) any later version.                                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Q3TagLerper.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Models.Static.Md3.Intf,
  DelphiDoom.Models.Q3Player.Types;

type
  /// <summary>R_LerpTag: the interpolated position of a tag between two frames of an MD3</summary>
  IQ3TagLerper = interface
    ['{E6A19B40-3D58-4C72-B9F4-1A8C0D7E5236}']
    /// <summary>
    ///   False (and an identity orientation) if the model is nil or has no such tag; frames
    ///   after the last one use the last. AFraction is the weight of the end frame.
    /// </summary>
    function LerpTag(const AModel: IMd3Model; const AStartFrame, AEndFrame: Integer; const AFraction: Single;
      const ATagName: AnsiString; out ATag: TQ3Orientation): Boolean;
  end;

implementation

end.
