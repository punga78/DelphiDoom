{******************************************************************************}
{                                                                              }
{  DelphiDoom: utils                                                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit utils;
// stub of the harness: the globals of utils.pas that SpawnSprite reads and writes
interface
uses protos_h;
var
  primaries: array[0..3] of integer;
  secondaries: array[0..13] of integer;
  gameloading, eventloading: boolean;
  startlocations: array[0..MAXSTARTLOCATIONS - 1, 0..1] of integer;
implementation
end.
