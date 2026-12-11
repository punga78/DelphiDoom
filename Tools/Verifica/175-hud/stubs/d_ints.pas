{******************************************************************************}
{                                                                              }
{  DelphiDoom: d_ints                                                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit d_ints;
// stub of the harness: the clock of the game
interface
const
  TICRATE = 70;
var
  timecount: integer;
  waitISR: boolean = false;
  newascii: boolean = false;
  lastascii: char = #0;
implementation
end.
