{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom battlescape library - the C library rand() of the look     }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomBattle.LegacyRandom;

interface

uses
  DelphiDoom.MathCore.MsvcRandom;

type
  /// <summary>
  ///   The rand() of the C library (the linear congruential generator of msvcrt and ucrt), that OpenXcom calls
  ///   with std::rand for the colors of the units. It never decides what happens in the battle, only how a unit
  ///   looks, and it is seeded by the caller (srand)
  /// </summary>
  TXcomLegacyRandom = class
  strict private
    FGenerator: TMsvcRandom;
  public
    /// <summary>Creates the generator from the seed.</summary>
    constructor Create(ASeed: Cardinal);
    /// <summary>srand</summary>
    procedure Seed(ASeed: Cardinal);
    /// <summary>rand: from 0 to 32767</summary>
    function Next: Integer;
  end;

implementation

constructor TXcomLegacyRandom.Create(ASeed: Cardinal);
begin
  inherited Create;
  FGenerator := TMsvcRandom.Create(ASeed);
end;

procedure TXcomLegacyRandom.Seed(ASeed: Cardinal);
begin
  FGenerator.Seed(ASeed);
end;

function TXcomLegacyRandom.Next: Integer;
begin
  Result := FGenerator.Next;
end;

end.
