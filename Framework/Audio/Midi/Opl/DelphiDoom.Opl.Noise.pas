{******************************************************************************}
{                                                                              }
{  DelphiDoom: OPL2 (YM3812) library - the white noise of the rhythm section    }
{                                                                              }
{  Port of fmopl.c (MAME 0.37a fork for OpenXcom, LGPL 2.1 or later)            }
{  See DelphiDoom.Opl.Types for the copyright notice                            }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the units of Opl have no shared include file
unit DelphiDoom.Opl.Noise;

interface

uses
  DelphiDoom.Opl.Intf, DelphiDoom.MathCore.MsvcRandom;

type
  /// <summary>
  ///   The noise of the chip from rand() of the Windows C runtime (TMsvcRandom, the generator OpenXcom gets from
  ///   MinGW and MSVC). The chip only uses the lowest bit of each value. The C library has one global sequence;
  ///   here each noise source is its own sequence, starting from the seed given (srand(1) is the default of the C
  ///   library)
  /// </summary>
  TOplMsvcrtNoise = class(TInterfacedObject, IOplNoiseSource)
  strict private
    FRandom: TMsvcRandom;
  public
    /// <summary>A noise source whose sequence starts from ASeed (1 is what the C library uses before srand is called)</summary>
    constructor Create(ASeed: Cardinal = 1);
    /// <summary>Advances the generator and gives the lowest bit of the next number</summary>
    function NextBit: Integer;
  end;

implementation

{ TOplMsvcrtNoise }

constructor TOplMsvcrtNoise.Create(ASeed: Cardinal);
begin
  inherited Create;
  FRandom.Seed(ASeed);
end;

function TOplMsvcrtNoise.NextBit: Integer;
begin
  Result := FRandom.Next and 1;
end;

end.
