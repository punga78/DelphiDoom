{******************************************************************************}
{                                                                              }
{  DelphiDoom: raven                                                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit raven;
// stub of the harness: the globals of raven.pas that SpawnSprite reads and writes
interface
uses protos_h;
var
  player: player_t;
  player_angle64: integer;
  nospawn: boolean;
  exitexists: boolean;
  midgetmode: boolean;
  exitx: integer;
  exity: integer;
  netmode: boolean;
implementation
end.
