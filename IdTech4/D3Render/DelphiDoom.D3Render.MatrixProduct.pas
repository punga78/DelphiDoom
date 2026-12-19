{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the product of two 4x4 matrices          }
{                                                                              }
{  Port of myGlMultMatrix (tr_main.cpp) of the Doom 3 GPL Source Code.         }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.MatrixProduct;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.D3Render.Types;

type
  /// <summary>myGlMultMatrix (static methods)</summary>
  TD3MatrixProduct = class sealed
  public
    /// <summary>
    ///   out[i * 4 + j] = sum over k of a[i * 4 + k] * b[k * 4 + j]: the four products are added from the first,
    ///   every step rounded to a float (Win32 and Win64 give the same bits)
    /// </summary>
    class function Multiply(const AA, AB: TD3Matrix4): TD3Matrix4; static;
  end;

implementation

{ TD3MatrixProduct }

class function TD3MatrixProduct.Multiply(const AA, AB: TD3Matrix4): TD3Matrix4;
var
  LRow, LColumn: Integer;
  LSum, LProduct: Single;
  LResult: TD3Matrix4;
begin
  // a local result: the caller may pass the variable that receives the product as one of the factors
  for LRow := 0 to 3 do
    for LColumn := 0 to 3 do
    begin
      LSum := AA[LRow * 4 + 0] * AB[0 * 4 + LColumn];
      LProduct := AA[LRow * 4 + 1] * AB[1 * 4 + LColumn];
      LSum := LSum + LProduct;
      LProduct := AA[LRow * 4 + 2] * AB[2 * 4 + LColumn];
      LSum := LSum + LProduct;
      LProduct := AA[LRow * 4 + 3] * AB[3 * 4 + LColumn];
      LResult[LRow * 4 + LColumn] := LSum + LProduct;
    end;
  Result := LResult;
end;

end.
