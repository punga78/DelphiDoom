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
//  Cheat code checking.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit m_cheat;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Console.Types,
  DelphiDoom.Console.CheatSequence;

type
  // The record keeps the keys of the cheat as the games write them; the state of the
  // recognition is a TCheatSequence of Framework\Base\Console, created at the first key
  // stile-ok: S06 historic name of the record, shared with the original project
  cheatseq_t = record
    sequence: AnsiString;
    p: AnsiString; // set to '' to start the recognition again
    state: TCheatSequence;
  end;
  Pcheatseq_t = ^cheatseq_t;

  cheatstatus_t = (cht_unknown, cht_pending, cht_acquired);

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface, so the compiler produces the code it produced before
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TEngineCheatRoutines = class sealed
  public
    /// <summary>
    ///   Feeds a key to the recognition of a cheat
    /// </summary>
    class function cht_CheckCheat(ACheat: Pcheatseq_t; AKey: char): cheatstatus_t; static;
    /// <summary>
    ///   The parameter typed after an acquired cheat
    /// </summary>
    class procedure cht_GetParam(ACheat: Pcheatseq_t; var ABuffer: string); static;
    /// <summary>
    ///   The sequence of a cheat as the games write it
    /// </summary>
    class function get_cheatseq_string(const AChars: array of AnsiChar): AnsiString; overload; static;
    /// <summary>
    ///   The sequence of a cheat as the games write it
    /// </summary>
    class function get_cheatseq_string(const ASequence: AnsiString): AnsiString; overload; static;
    /// <summary>
    ///   The sequence of a cheat as the games write it
    /// </summary>
    class function get_cheatseq_string(const AValue: integer): AnsiString; overload; static;
  end;


implementation

uses
  i_system,
  DelphiDoom.Console.CheatSequenceReader;

//==============================================================================
//
// get_cheatseq_string
//
//==============================================================================
class function TEngineCheatRoutines.get_cheatseq_string(const AChars: array of AnsiChar): AnsiString; // JVAL
begin
  try
    result := TCheatSequenceReader.FromChars(AChars);
  except
    on E: EConsoleException do
    begin
      result := '';
      I_Error('get_cheatseq_string(): %s', [E.Message]);
    end;
  end;
end;

//==============================================================================
//
// get_cheatseq_string
//
//==============================================================================
class function TEngineCheatRoutines.get_cheatseq_string(const ASequence: AnsiString): AnsiString;  // JVAL
begin
  try
    result := TCheatSequenceReader.FromString(ASequence);
  except
    on E: EConsoleException do
    begin
      result := '';
      I_Error('get_cheatseq_string(): %s', [E.Message]);
    end;
  end;
end;

//==============================================================================
//
// get_cheatseq_string
//
//==============================================================================
class function TEngineCheatRoutines.get_cheatseq_string(const AValue: integer): AnsiString; // JVAL
begin
  result := '';
  if AValue <> 0 then
    I_Error('get_cheatseq_string(): invalid parameter: %d', [AValue]);
end;

//==============================================================================
//
// cht_CheckCheat
//
//==============================================================================
class function TEngineCheatRoutines.cht_CheckCheat(ACheat: Pcheatseq_t; AKey: char): cheatstatus_t;
begin
  if not Assigned(ACheat.state) then
    ACheat.state := TCheatSequence.Create(ACheat.sequence)
  else if ACheat.p = '' then
    ACheat.state.Reset;
  ACheat.p := #1; // the recognition is running

  case ACheat.state.Check(Ord(AKey)) of
    csPending: result := cht_pending;
    csAcquired: result := cht_acquired;
  else
    result := cht_unknown;
  end;
end;

//==============================================================================
//
// cht_GetParam
//
//==============================================================================
class procedure TEngineCheatRoutines.cht_GetParam(ACheat: Pcheatseq_t; var ABuffer: string);
begin
  if not Assigned(ACheat.state) then
    ABuffer := ''
  else
    ABuffer := ACheat.state.Param;
end;

end.