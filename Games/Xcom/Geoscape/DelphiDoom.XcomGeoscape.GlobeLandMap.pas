{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - Globe::insideLand for the logic         }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomGeoscape.GlobeLandMap;

{$I DelphiDoom.XcomGeoscape.inc}

interface

uses
  DelphiDoom.XcomGeoscape.Globe, DelphiDoom.XcomStrategy.LandMap.Intf;

type
  /// <summary>The globe of the geoscape as the land map that the logic asks (not owned; it must outlive the object)</summary>
  TXcomGlobeLandMap = class(TInterfacedObject, IXcomLandMap)
  strict private
    FGlobe: TXcomGlobe;
  public
    /// <summary>Creates the land map on top of the globe.</summary>
    constructor Create(AGlobe: TXcomGlobe);
    /// <summary>Tells whether the position lies on land.</summary>
    function InsideLand(ALongitude, ALatitude: Double): Boolean;
  end;

implementation

{ TXcomGlobeLandMap }

constructor TXcomGlobeLandMap.Create(AGlobe: TXcomGlobe);
begin
  inherited Create;
  FGlobe := AGlobe;
end;

function TXcomGlobeLandMap.InsideLand(ALongitude, ALatitude: Double): Boolean;
begin
  Result := FGlobe.InsideLand(ALongitude, ALatitude);
end;

end.
