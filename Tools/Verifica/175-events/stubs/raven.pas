{******************************************************************************}
{                                                                              }
{  DelphiDoom: raven                                                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit raven;
// stub of the harness: the globals of raven.pas that event.pas reads and writes
interface
uses r_public_h, protos_h;
var
  player: player_t;
  player_angle64: integer;
  fallrate: fixed_t;
  netmode: boolean;
  nospawn: boolean;
  exitexists: boolean;
  midgetmode: boolean;
  exitx: integer;
  exity: integer;
implementation
end.
