{******************************************************************************}
{                                                                              }
{  DelphiDoom: math core library - rand() of the C runtime of Windows          }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the units of MathCore have no shared include file
unit DelphiDoom.MathCore.MsvcRandom;

{$Q-}
{$R-}

interface

type
  /// <summary>
  ///   The generator of rand() of the C runtime of Windows (msvcrt and ucrt): a linear congruential generator
  ///   on 32 bits, 214013 * state + 2531011, that gives the bits 16..30. The multiplication wraps around at 32
  ///   bits as the unsigned arithmetic of the C does (so the unit turns the overflow and range checks off)
  /// </summary>
  TMsvcRandom = record
  strict private
    FState: Cardinal;
  public
    /// <summary>srand: the generator starts from ASeed (a program that never calls srand starts from 1)</summary>
    constructor Create(ASeed: Cardinal);
    /// <summary>srand: the generator starts again from ASeed</summary>
    procedure Seed(ASeed: Cardinal);
    /// <summary>rand: the next number, from 0 to 32767</summary>
    function Next: Integer;
  end;

implementation

constructor TMsvcRandom.Create(ASeed: Cardinal);
begin
  FState := ASeed;
end;

procedure TMsvcRandom.Seed(ASeed: Cardinal);
begin
  FState := ASeed;
end;

function TMsvcRandom.Next: Integer;
begin
  FState := FState * 214013 + 2531011;
  Result := Integer((FState shr 16) and $7FFF);
end;

end.
