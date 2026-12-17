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
//  Radix: the keys of the craft that the marine of Doom has not (the part of
//  G_BuildTiccmd and of m_defs that Rad-X changed). Rad-X had buttons2, flyup
//  and flydown in its ticcmd; here the ticcmd is the one of Doom:
//   - fly up and fly down are the jump and the crouch keys of the engine (the
//     rows key_flyup and key_flydown of the configuration file write the same
//     variables as key_jump and key_crouch);
//   - the afterburner and the plasma bomb are two free bits of jump_crouch.
//
//------------------------------------------------------------------------------

unit radix_controls;

{$I Doom32.inc}

interface

uses
  d_ticcmd;

const
  // the bits of ticcmd_t.jump_crouch (BT2_AFTERBURNER and BT2_PLASMABOMB of Rad-X)
  RXCMD_AFTERBURNER = CMD_GAMEKEY1_MASK;
  RXCMD_PLASMABOMB = CMD_GAMEKEY2_MASK;

//==============================================================================
//
// RX_TiccmdKeys
// The extension of G_BuildTiccmd (G_ConfigureTiccmdExtension): the keys of the
// afterburner and of the plasma bomb in the ticcmd of the console player
//
//==============================================================================
procedure RX_TiccmdKeys(ACmd: Pticcmd_t);

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266):
  ///   the old names stay in the interface as one line delegates
  /// </summary>
  TRadixControlsRoutines = class sealed
  public
    // writable typed constants ({$J+} of Doom32.inc): initialized data, as the former variables
    const
      key_plasmabomb: integer = Ord('b');
      key_afterburner: integer = 47;
    /// <summary>
    ///   The extension of G_BuildTiccmd (G_ConfigureTiccmdExtension): the keys of the
    ///   afterburner and of the plasma bomb in the ticcmd of the console player
    /// </summary>
    class procedure RX_TiccmdKeys(ACmd: Pticcmd_t); static;
  end;

implementation

uses
  doomdef,
  d_player,
  g_game,
  radix_playerstate,
  DelphiDoom.Engine.Configuration.Table,
  DelphiDoom.Radix.Control.Rules;

procedure RX_TiccmdKeys(ACmd: Pticcmd_t);
begin
  TRadixControlsRoutines.RX_TiccmdKeys(ACmd);
end;

//==============================================================================
//
// RX_TiccmdKeys
//
//==============================================================================
class procedure TRadixControlsRoutines.RX_TiccmdKeys(ACmd: Pticcmd_t);
var
  LKey: integer;
begin
  LKey := key_afterburner;
  if (LKey >= 0) and (LKey < NUMKEYS) then
    if TRadixControlRules.AfterburnerOn(TGameSession.gamekeydown[LKey], TRadixPlayerStateRoutines.radixplayers[TGameSession.ConsolePlayer].energy,
         ACmd.forwardmove, ACmd.sidemove) then
      ACmd.jump_crouch := ACmd.jump_crouch or RXCMD_AFTERBURNER;

  LKey := key_plasmabomb;
  if (LKey >= 0) and (LKey < NUMKEYS) then
    if TGameSession.gamekeydown[LKey] then
      ACmd.jump_crouch := ACmd.jump_crouch or RXCMD_PLASMABOMB;
end;

initialization
  // the names and the values of m_defs of Rad-X; the table of the options is built before the
  // game is composed, so the rows are registered here
  // typed addresses (issue #273): RegisterExtraKey takes the address of an integer
{$TYPEDADDRESS ON}
  TEngineConfigurationTable.RegisterExtraKey('key_flyup', @TGameSession.key_jump, 101);
  TEngineConfigurationTable.RegisterExtraKey('key_flydown', @TGameSession.key_crouch, 113);
  TEngineConfigurationTable.RegisterExtraKey('key_plasmabomb', @TRadixControlsRoutines.key_plasmabomb, Ord('b'));
  TEngineConfigurationTable.RegisterExtraKey('key_afterburner', @TRadixControlsRoutines.key_afterburner, 47);
{$TYPEDADDRESS OFF}

end.
