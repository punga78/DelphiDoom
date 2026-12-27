{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - MDR skeletal models of ioquake3: skinning   }
{  contract. Based on ioquake3 (renderergl1\tr_animation.c), itself based on  }
{  the Quake III Arena GPL Source Code. Copyright (C) 1999-2005 Id Software,   }
{  Inc. and the ioquake3 contributors. This unit is derived from that source   }
{  code and is therefore available under the GNU General Public License,       }
{  version 2 or (at your option) any later version.                            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.MdrSkinner.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  DelphiDoom.Models.Mdr.Intf;

type
  /// <summary>The skinning of RB_MDRSurfaceAnim of renderergl1\tr_animation.c</summary>
  IMdrSkinner = interface
    ['{8B4D27E9-15C6-4A3F-9E80-6F2C1D7A5B94}']
    /// <summary>
    ///   Positions and normals of the vertexes of a surface of a level of detail between two frames (ABackLerp is
    ///   the weight of the old one; with AOldFrame = AFrame or ABackLerp = 0 the bones of AFrame are used as they
    ///   are). Vertex N goes to the floats (AFirstVertex + N) * 4 + 0..2 of AXyz and ANormal; the fourth float is not
    ///   touched and the normals are not normalized, as in the C. EArgumentOutOfRangeException for a level, surface
    ///   or frame the model does not have or for buffers too small
    /// </summary>
    procedure Skin(const AModel: IMdrModel; ALod, ASurface, AFrame, AOldFrame: Integer; ABackLerp: Single;
      var AXyz, ANormal: array of Single; AFirstVertex: Integer);
  end;

implementation

end.
