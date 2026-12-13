{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the fields of view                        }
{                                                                              }
{  Port of Doom 3 (id Software): idGameLocal::CalcFov (game\Game_local.cpp)    }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.ViewFov;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>idGameLocal::CalcFov: the vertical and horizontal fields of view of a horizontal one at 4:3</summary>
  TD3ViewFov = class
  public
    /// <summary>
    ///   <c>AAspectRatio</c> is <c>r_aspectRatio</c>: 0 4:3, 1 16:9, 2 16:10. False if the result is not positive
    ///   (the original stops the game with an error).
    /// </summary>
    class function Calc(const ABaseFov: Single; const AAspectRatio: Integer; out AFovX, AFovY: Single): Boolean;
      static;
  end;

implementation

uses
  System.Math;

class function TD3ViewFov.Calc(const ABaseFov: Single; const AAspectRatio: Integer;
  out AFovX, AFovY: Single): Boolean;
const
  // idMath::PI is a float
  D3_PI: Single = 3.14159265358979323846;
var
  LX: Single;
  LY: Single;
  LRatioX: Single;
  LRatioY: Single;
  LAngle: Single;
begin
  // first, calculate the vertical fov based on a 640x480 view
  LAngle := ABaseFov / 360 * D3_PI;
  LX := 640 / Tan(LAngle);
  LY := ArcTan2(480, LX);
  AFovY := LY * 360 / D3_PI;
  AFovX := ABaseFov;
  if AFovY <= 0 then
    Exit(False);

  case AAspectRatio of
    1:
      begin
        LRatioX := 16;
        LRatioY := 9;
      end;
    2:
      begin
        LRatioX := 16;
        LRatioY := 10;
      end;
  else
    // 4:3
    Exit(True);
  end;

  LAngle := AFovY / 360 * D3_PI;
  LY := LRatioY / Tan(LAngle);
  AFovX := ArcTan2(LRatioX, LY) * 360 / D3_PI;

  if AFovX < ABaseFov then
  begin
    AFovX := ABaseFov;
    LAngle := AFovX / 360 * D3_PI;
    LX := LRatioX / Tan(LAngle);
    AFovY := ArcTan2(LRatioY, LX) * 360 / D3_PI;
  end;
  Result := (AFovX > 0) and (AFovY > 0);
end;

end.
