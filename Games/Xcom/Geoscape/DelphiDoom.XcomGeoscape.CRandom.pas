{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - rand() of the C runtime of Windows,     }
{  that the globe uses for the noise of the shadow. Derived from OpenXcom (the }
{  OpenXcom Developers), available under the GNU General Public License,       }
{  version 3 or (at your option) any later version; see                        }
{  Games\Xcom\Formats\README.md                                                }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomGeoscape.CRandom;

interface

type
  /// <summary>
  ///   The generator of rand() of the C runtime of Windows (msvcrt: a linear congruential generator seeded with 1),
  ///   that Globe uses for the noise of the shadow. OpenXcom never calls srand, so every run draws the same noise
  /// </summary>
  TXcomCRandom = record
  strict private
    FSeed: Cardinal;
  public
    /// <summary>srand: the generator starts from ASeed</summary>
    constructor Create(ASeed: Cardinal);
    /// <summary>rand: the next number, 0..32767</summary>
    function Next: Integer;
  end;

implementation

constructor TXcomCRandom.Create(ASeed: Cardinal);
begin
  FSeed := ASeed;
end;

function TXcomCRandom.Next: Integer;
begin
  // 32 bit arithmetic that wraps, as the unsigned of the C runtime
  FSeed := Cardinal((UInt64(FSeed) * 214013 + 2531011) and $FFFFFFFF);
  Result := (FSeed shr 16) and $7FFF;
end;

end.
