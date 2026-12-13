//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
// DESCRIPTION:
//  Radix: the wipe between two screens (radix_wipe.pas of Rad-X). Radix does
//  not melt the screen: the old screen fades to a dark gray and the new one
//  comes out of it, in 32 tics. The wipe of the engine (f_wipe) keeps the two
//  screens and the timing; wipe_ConfigureCustom gives it this fade.
//  Software renderer only; one loop over the pixels (Rad-X used four threads).
//
//------------------------------------------------------------------------------

unit radix_wipe;

{$I Doom32.inc}

interface

uses
  d_delphi,
  m_fixed;

//==============================================================================
//
// RX_WipeFade
// wipe_custom_t of f_wipe
//
//==============================================================================
function RX_WipeFade(const AScr_start, AScr_end, ADest: PLongWordArray; const ACount, ATicks: integer;
  const AFirst: boolean): boolean;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TRadixWipeRoutines = class sealed
  strict private
    class function RX_FadeChannel(const AC: integer; const AFactor: fixed_t): LongWord; static;
    class function RX_FadeColor(const AC: LongWord; const AFactor: fixed_t): LongWord; static;

  public
    /// <summary>wipe_custom_t of f_wipe</summary>
    class function RX_WipeFade(const AScr_start, AScr_end, ADest: PLongWordArray; const ACount, ATicks: integer;
      const AFirst: boolean): boolean; static;
  end;

implementation

const
  FADESPEED = 2048;
  FADECOLOR = $16;

var
  fadefactor: fixed_t = 0;

function RX_WipeFade(
  const AScr_start, AScr_end, ADest: PLongWordArray; const ACount, ATicks: integer; const AFirst: boolean): boolean;
begin
  Result := TRadixWipeRoutines.RX_WipeFade(AScr_start, AScr_end, ADest, ACount, ATicks, AFirst);
end;

//==============================================================================
//
// RX_FadeChannel
// A channel of a color on its way to the gray (factor 0: the color, FRACUNIT: the gray)
//
//==============================================================================
class function TRadixWipeRoutines.RX_FadeChannel(const AC: integer; const AFactor: fixed_t): LongWord;
begin
  result := LongWord(AC + (FADECOLOR - AC) * AFactor div FRACUNIT) and $FF;
end;

//==============================================================================
//
// RX_FadeColor
//
//==============================================================================
class function TRadixWipeRoutines.RX_FadeColor(const AC: LongWord; const AFactor: fixed_t): LongWord;
begin
  result := RX_FadeChannel(AC and $FF, AFactor) or
    (RX_FadeChannel((AC shr 8) and $FF, AFactor) shl 8) or
    (RX_FadeChannel((AC shr 16) and $FF, AFactor) shl 16);
end;

//==============================================================================
//
// RX_WipeFade
//
//==============================================================================
class function TRadixWipeRoutines.RX_WipeFade(const AScr_start, AScr_end, ADest: PLongWordArray; const ACount, ATicks: integer;
  const AFirst: boolean): boolean;
var
  LIndex: integer;
  LFfade: fixed_t;
begin
  if AFirst then
    fadefactor := FRACUNIT;

  fadefactor := fadefactor - ATicks * FADESPEED;
  if fadefactor < 0 then
    fadefactor := 0;

  if fadefactor > FRACUNIT div 2 then
  begin
    // the first half: the old screen goes to the gray
    LFfade := (FRACUNIT - fadefactor) * 2;
    for LIndex := 0 to ACount - 1 do
      ADest[LIndex] := RX_FadeColor(AScr_start[LIndex], LFfade);
  end
  else
  begin
    // the second half: the new screen comes out of the gray
    LFfade := fadefactor * 2;
    for LIndex := 0 to ACount - 1 do
      ADest[LIndex] := RX_FadeColor(AScr_end[LIndex], LFfade);
  end;

  result := fadefactor = 0;
end;

end.
