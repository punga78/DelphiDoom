{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - MDR skeletal models of ioquake3: the bones  }
{  of the compressed frames (MC_UnCompress and the MC_ macros of               }
{  renderergl1\tr_animation.c and tr_local.h). Based on ioquake3, itself based }
{  on the Quake III Arena GPL Source Code. Copyright (C) 1999-2005 Id          }
{  Software, Inc. and the ioquake3 contributors. This unit is derived from     }
{  that source code and is therefore available under the GNU General Public   }
{  License, version 2 or (at your option) any later version.                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Mdr.BoneDecompressor;

{$I DelphiDoom.Models.inc}

{$Q-}
{$R-}

interface

uses
  DelphiDoom.Models.Mdr.Types;

type
  /// <summary>
  ///   MC_UnCompress: twelve little endian 16 bit numbers, less 32768, times 1/64 for the translation (the fourth
  ///   column) and times 1/32766 (MC_SCALE_VECT) for the 3 x 3 rotation. Every product is one float operation, as
  ///   with the SSE of the C. No state
  /// </summary>
  TMdrBoneDecompressor = class sealed
  public
    /// <summary>The 3 x 4 matrix (by rows) of a compressed bone</summary>
    class procedure UnCompress(const AComp: TMdrCompressedBone; out AMatrix: TMdrBoneMatrix); static;
  end;

implementation

const
  // MC_SCALE_X, MC_SCALE_Y, MC_SCALE_Z: 1.0f / 64
  TRANSLATION_SCALE: Single = 1 / 64;
  // MC_SCALE_VECT = 1.0f / (float)((1 << 15) - 2) as the C compiler rounds it (mdr.golden.txt, line "sizes")
  ROTATION_SCALE_BITS: Cardinal = $38000200;
  // 1 << (MC_BITS_X - 1)
  HALF_RANGE = 32768;
  // the place in the matrix of each of the twelve numbers: [0][3], [1][3], [2][3], then the rows of the rotation
  MATRIX_PLACE: array[0..MDR_BONE_FLOATS - 1] of Integer = (3, 7, 11, 0, 1, 2, 4, 5, 6, 8, 9, 10);

class procedure TMdrBoneDecompressor.UnCompress(const AComp: TMdrCompressedBone; out AMatrix: TMdrBoneMatrix);
var
  LIndex, LValue: Integer;
  LScale, LNumber, LProduct: Single;
begin
  for LIndex := 0 to MDR_BONE_FLOATS - 1 do
  begin
    LValue := (AComp[LIndex * 2] or (AComp[LIndex * 2 + 1] shl 8)) - HALF_RANGE;
    if LIndex < 3 then
      LScale := TRANSLATION_SCALE
    else
      LScale := PSingle(@ROTATION_SCALE_BITS)^;
    LNumber := LValue;
    LProduct := LNumber * LScale;
    AMatrix[MATRIX_PLACE[LIndex]] := LProduct;
  end;
end;

end.
