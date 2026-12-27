{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - MDR skeletal models of ioquake3: tags       }
{  contract. Based on ioquake3 (renderergl1\tr_model.c), itself based on the  }
{  Quake III Arena GPL Source Code. Copyright (C) 1999-2005 Id Software, Inc.  }
{  and the ioquake3 contributors. This unit is derived from that source code   }
{  and is therefore available under the GNU General Public License, version 2 }
{  or (at your option) any later version.                                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.MdrTagLerper.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  DelphiDoom.Models.Mdr.Intf, DelphiDoom.Models.Q3Player.Types;

type
  /// <summary>R_GetAnimTag and the MOD_MDR branch of R_LerpTag of renderergl1\tr_model.c</summary>
  IMdrTagLerper = interface
    ['{E71C5B08-3A94-4D26-B1F3-0C8E92A64D57}']
    /// <summary>
    ///   The tag of that name (the first one, case matters) between two frames: origin and axes of its bone lerped by
    ///   AFraction, then the axes normalized. A frame past the last is the last. False, with the identity and the
    ///   origin 0, when AModel is nil, the tag is not there or a frame is negative (the C reads before the frames)
    /// </summary>
    function LerpTag(const AModel: IMdrModel; AStartFrame, AEndFrame: Integer; AFraction: Single;
      const ATagName: AnsiString; out ATag: TQ3Orientation): Boolean;
  end;

implementation

end.
