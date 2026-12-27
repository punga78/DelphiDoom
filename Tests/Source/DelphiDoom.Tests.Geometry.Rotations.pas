{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the geometry - rotation matrices built by the tests    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Geometry.Rotations;
{$I DelphiDoom.Tests.inc}

interface

uses
  DelphiDoom.IdLib.Math.Mat3;

type
  /// <summary>
  ///   Rotation matrices the tests build by hand (not in idlib's collision code): it was
  ///   TGeoMat3.RotationAboutZ before the geometry types were merged with TIdMat3 (issue #285)
  /// </summary>
  TGeometryTestRotations = class sealed
  public
    /// <summary>
    /// Rotation about the Z axis by an angle in degrees, computed in Double: with v * M the rows are the
    /// images of the axes, so +Z turns X into Y.
    /// </summary>
    class function AboutZ(const ADegrees: Single): TIdMat3; static;
  end;

implementation

uses
  System.Math;

{ TGeometryTestRotations }

class function TGeometryTestRotations.AboutZ(const ADegrees: Single): TIdMat3;
var
  LSin: Double;
  LCos: Double;
begin
  SinCos(Double(ADegrees) * Pi / 180.0, LSin, LCos);
  Result := TIdMat3.Create(LCos, LSin, 0, -LSin, LCos, 0, 0, 0, 1);
end;

end.
