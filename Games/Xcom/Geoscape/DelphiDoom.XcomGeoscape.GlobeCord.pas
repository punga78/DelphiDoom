{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - a vector of the unit sphere of the      }
{  globe (Cord of Globe.cpp) Derived from OpenXcom (the OpenXcom Developers),  }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version; see Games\Xcom\Formats\README.md                 }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomGeoscape.GlobeCord;

interface

type
  /// <summary>A vector of the unit sphere (Cord of Globe.cpp)</summary>
  TXcomCord = record
    X: Double;
    Y: Double;
    Z: Double;
  end;

implementation

end.
