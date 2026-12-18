{******************************************************************************}
{                                                                              }
{  DelphiDoom: geometry library - a point with texture coordinates             }
{                                                                              }
{  The idVec5 of Doom 3 (a position and its s and t), as the points of         }
{  TGeoTexturedWinding. Written for the repository.                            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Geometry.TexturedPoint;

{$I DelphiDoom.Geometry.inc}

interface

uses
  DelphiDoom.Geometry.Vec3;

type
  /// <summary>A point of a winding with its texture coordinates (idVec5)</summary>
  TGeoTexturedPoint = record
    Xyz: TGeoVec3;
    S: Single;
    T: Single;
    /// <summary>A point with the texture coordinates</summary>
    class function Make(const AXyz: TGeoVec3; const ASCoord, ATCoord: Single): TGeoTexturedPoint; static;
  end;

implementation

{ TGeoTexturedPoint }

class function TGeoTexturedPoint.Make(const AXyz: TGeoVec3; const ASCoord, ATCoord: Single): TGeoTexturedPoint;
begin
  Result.Xyz := AXyz;
  Result.S := ASCoord;
  Result.T := ATCoord;
end;

end.
