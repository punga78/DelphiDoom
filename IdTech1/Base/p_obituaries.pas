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
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit p_obituaries;

{$I Doom32.inc}

interface

uses
  p_mobj_h;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit, no
  ///   virtual call and no interface, the callers name the class
  /// </summary>
  // stile-ok: S05 the class of the routines beside the historic declarations of the unit
  TObituaryRoutines = class sealed
  public
    // issue #277: the former unit variable, a writable typed constant ({$J+} of Doom32.inc)
    const
      show_obituaries: boolean = false;
  public
    /// <summary>Prints the obituary of the victim</summary>
    class procedure P_Obituary(const AVictim, AInflictor, AAttacker: Pmobj_t); static;
  end;

implementation

uses
  SysUtils,
  d_delphi,
  d_player,
  DelphiDoom.Obituary.Types,
  DelphiDoom.Obituary.Formatter,
  p_common,
  w_wad;

//==============================================================================
//
// P_Obituary
//
//==============================================================================
class procedure TObituaryRoutines.P_Obituary(const AVictim, AInflictor, AAttacker: Pmobj_t);
var
  LPv, LPif, LPa: Pplayer_t;
  LMessagefmt: string;
  LVname, LAname: string;
  LLst: TDStringList;
  LLump: integer;
  LI: integer;
  LS1, LS2: string;
  LCheck: string;
begin
  if not TObituaryRoutines.show_obituaries then
    exit;

  if not Assigned(AVictim) then  // Sanity check
    exit;

  if not Assigned(AAttacker) then
    exit;

  LPv := AVictim.player;
  if not Assigned(LPv) then // No obituaries for non players
    exit;

  if LPv.mo <> AVictim then // No obituaries for voodoo dolls
    exit;

  if Assigned(AInflictor) then
  begin
    LPif := AInflictor.player;
    if Assigned(LPif) then
      if LPif.mo <> AInflictor then // Treat voodoo dolls as unknown deaths
        exit;
  end;

  LMessagefmt := '';

  if (AInflictor = AAttacker) or (AAttacker.info.hitobituary = '') then
    LMessagefmt := AAttacker.info.obituary
  else
    LMessagefmt := string(AAttacker.info.hitobituary);

  if LMessagefmt = '' then
    exit;

  if TDelphiRoutines.Pos1('$OB_', TDelphiRoutines.strupper(LMessagefmt)) then
  begin
    LLst := TDStringList.Create;
    try
      LLump := TWadRoutines.W_CheckNumForName('OBITUARY');
      if LLump >= 0 then
      begin
        LLst.Text := TDelphiRoutines.strupper(TWadRoutines.W_TextLumpNum(LLump));
        LCheck := TDelphiRoutines.strtrim(TDelphiRoutines.strupper(Copy(LMessagefmt, 2, Length(LMessagefmt) - 1)));
        for LI := 0 to LLst.Count - 1 do
        begin
          TDelphiRoutines.splitstring_ch(LLst.Strings[LI], LS1, LS2, '=');
          TDelphiRoutines.trimproc(LS1);
          if LS1 = LCheck then
          begin
            LMessagefmt := LS2;
            break;
          end;
        end;
      end;
    finally
      LLst.Free
    end;
  end;

  LVname := 'Player ' + TDelphiRoutines.itoa(TCommonFriendActions.PlayerToId(LPv));

  LPa := AAttacker.player;
  if Assigned(LPa) then
    LAname := 'Player ' + TDelphiRoutines.itoa(TCommonFriendActions.PlayerToId(LPa))
  else
    LAname := string(AAttacker.info.name);

  // the placeholders and the pronouns: TObituaryFormatter of IdTech1\Obituary, without state
  LMessagefmt := TObituaryFormatter.ComposeMessage(LMessagefmt, LVname, LAname,
    TObituaryGender(AVictim.info.gender), TObituaryGender(AAttacker.info.gender));

  LPv._message := ShortString(LMessagefmt);
end;

end.
