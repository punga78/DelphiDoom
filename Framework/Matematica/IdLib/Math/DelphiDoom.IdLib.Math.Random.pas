{******************************************************************************}
{                                                                              }
{  DelphiDoom: idLib math - TIdRandom and TIdRandom2, the generators of idLib  }
{                                                                              }
{  Port of idLib (id Software, Doom 3, GPL v3): idlib\math\Random.h.           }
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
unit DelphiDoom.IdLib.Math.Random;

{$I DelphiDoom.IdLib.Math.inc}

{$Q-}
{$R-}

interface

const
  /// <summary>idRandom::MAX_RAND</summary>
  ID_MAX_RAND = $7FFF;

type
  /// <summary>
  ///   idRandom: a linear congruential generator (seed := 69069 * seed + 1) with the state in the
  ///   record, so every owner has its own sequence. Not the generator of the Doom tables
  ///   (that is TGameRandom of Framework\Matematica\MathCore).
  /// </summary>
  TIdRandom = record
  private
    FSeed: Integer;
  public
    /// <summary>
    /// Creates a generator (idRandom) whose sequence starts from the given seed.
    /// </summary>
    /// <param name="ASeed">The initial state; the same seed always gives the same sequence.</param>
    class function Create(const ASeed: Integer = 0): TIdRandom; static;
    /// <summary>
    /// Replaces the generator state, restarting the sequence (Port of idRandom::SetSeed).
    /// </summary>
    procedure SetSeed(const ASeed: Integer);
    /// <summary>
    /// Returns the current state, which is the seed of the next call (Port of idRandom::GetSeed).
    /// </summary>
    function GetSeed: Integer;
    /// <summary>A random integer in [0, MAX_RAND]</summary>
    function RandomInt: Integer; overload;
    /// <summary>A random integer in [0, max[ (0 if max is 0)</summary>
    function RandomInt(const AMax: Integer): Integer; overload;
    /// <summary>A random number in [0, 1]</summary>
    function RandomFloat: Single;
    /// <summary>A random number in [-1, 1]</summary>
    function CRandomFloat: Single;
  end;

  /// <summary>
  ///   idRandom2: the generator of the Numerical Recipes (seed := 1664525 * seed + 1013904223); the
  ///   seed is the 32-bit "unsigned long" of Win32, so the sequence is the same on every platform
  /// </summary>
  TIdRandom2 = record
  private
    FSeed: Cardinal;
  public
    /// <summary>
    /// Creates a generator (idRandom2) whose sequence starts from the given 32-bit seed.
    /// </summary>
    /// <param name="ASeed">The initial state; the same seed always gives the same sequence.</param>
    class function Create(const ASeed: Cardinal = 0): TIdRandom2; static;
    /// <summary>
    /// Replaces the 32-bit generator state, restarting the sequence (Port of idRandom2::SetSeed).
    /// </summary>
    procedure SetSeed(const ASeed: Cardinal);
    /// <summary>
    /// Returns the current 32-bit state (Port of idRandom2::GetSeed).
    /// </summary>
    function GetSeed: Cardinal;
    /// <summary>
    /// Advances the generator and returns the low 15 bits of the new state (Port of idRandom2::RandomInt).
    /// </summary>
    /// <returns>A value in 0..32767.</returns>
    function RandomInt: Integer; overload;
    /// <summary>A random integer in [0, max]</summary>
    function RandomInt(const AMax: Integer): Integer; overload;
    /// <summary>
    /// Advances the generator and returns a float built from the random mantissa bits (Port of idRandom2::RandomFloat).
    /// </summary>
    /// <returns>A value in [0, 1).</returns>
    function RandomFloat: Single;
    /// <summary>
    /// Advances the generator and returns a signed float built from the random mantissa bits
    /// (Port of idRandom2::CRandomFloat).
    /// </summary>
    /// <returns>A value in [-1, 1).</returns>
    function CRandomFloat: Single;
  end;

implementation

uses
  System.Math, DelphiDoom.IdLib.Math.Math;

const
  IEEE_ONE = $3F800000;
  IEEE_MASK = $007FFFFF;

{ TIdRandom }

class function TIdRandom.Create(const ASeed: Integer): TIdRandom;
begin
  Result.FSeed := ASeed;
end;

procedure TIdRandom.SetSeed(const ASeed: Integer);
begin
  FSeed := ASeed;
end;

function TIdRandom.GetSeed: Integer;
begin
  Result := FSeed;
end;

function TIdRandom.RandomInt: Integer;
begin
  FSeed := 69069 * FSeed + 1;
  Result := FSeed and ID_MAX_RAND;
end;

function TIdRandom.RandomInt(const AMax: Integer): Integer;
begin
  if AMax = 0 then
    Exit(0);
  Result := RandomInt mod AMax;
end;

function TIdRandom.RandomFloat: Single;
begin
  Result := RandomInt / Single(ID_MAX_RAND + 1);
end;

function TIdRandom.CRandomFloat: Single;
begin
  Result := 2.0 * (RandomFloat - 0.5);
end;

{ TIdRandom2 }

class function TIdRandom2.Create(const ASeed: Cardinal): TIdRandom2;
begin
  Result.FSeed := ASeed;
end;

procedure TIdRandom2.SetSeed(const ASeed: Cardinal);
begin
  FSeed := ASeed;
end;

function TIdRandom2.GetSeed: Cardinal;
begin
  Result := FSeed;
end;

function TIdRandom2.RandomInt: Integer;
begin
  FSeed := 1664525 * FSeed + 1013904223;
  Result := Integer(FSeed) and ID_MAX_RAND;
end;

function TIdRandom2.RandomInt(const AMax: Integer): Integer;
begin
  if AMax = 0 then
    Exit(0);
  Result := TIdMath.Sar(RandomInt, 16 - TIdMath.BitsForInteger(AMax)) mod AMax;
end;

function TIdRandom2.RandomFloat: Single;
var
  LBits: Cardinal;
begin
  FSeed := 1664525 * FSeed + 1013904223;
  LBits := IEEE_ONE or (FSeed and IEEE_MASK);
  Result := PSingle(@LBits)^ - 1.0;
end;

function TIdRandom2.CRandomFloat: Single;
var
  LBits: Cardinal;
begin
  FSeed := 1664525 * FSeed + 1013904223;
  LBits := IEEE_ONE or (FSeed and IEEE_MASK);
  Result := 2.0 * PSingle(@LBits)^ - 3.0;
end;

end.
