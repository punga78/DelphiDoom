{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - MD4 skeletal models: skinning contract      }
{  Based on the Quake III Arena GPL Source Code (id Software).                 }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Md4Skinner.Intf;

{$I DelphiDoom.Models.inc}

interface

uses
  DelphiDoom.Models.Md4.Intf;

type
  /// <summary>The skinning of RB_SurfaceAnim of renderer\tr_animation.c</summary>
  IMd4Skinner = interface
    ['{2F68D1C4-93AB-4E57-8C20-5B14F7A9D836}']
    /// <summary>
    ///   Positions and normals of the vertexes of a surface between two frames (ABackLerp is the weight of the old
    ///   one; with AOldFrame = AFrame or 0 the bones of AFrame are used as they are). Vertex N goes to the floats
    ///   (AFirstVertex + N) * 4 + 0..2 of AXyz and ANormal; the fourth float is not touched and the normals are not
    ///   normalized, as in the C. EArgumentOutOfRangeException for a surface or frame the model does not have or
    ///   for buffers too small
    /// </summary>
    procedure Skin(const AModel: IMd4Model; ALod, ASurface, AFrame, AOldFrame: Integer; ABackLerp: Single;
      var AXyz, ANormal: array of Single; AFirstVertex: Integer);
  end;

implementation

end.
