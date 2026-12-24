{******************************************************************************}
{                                                                              }
{  DelphiDoom: net                                                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit net;
// stub of the harness: the net game is off (netmode is false), the two calls of sprites.pas are never made
interface
var
  playernum: integer = 1;
procedure NetDeath(const bulletid: integer);
procedure NetGetClosestPlayer(const sx, sy: integer);
implementation
uses SysUtils;

const
  SNetDeath = 'NetDeath';
  SNetGetClosestPlayer = 'NetGetClosestPlayer';

procedure NetDeath(const bulletid: integer);
begin
  raise Exception.Create(SNetDeath);
end;
procedure NetGetClosestPlayer(const sx, sy: integer);
begin
  raise Exception.Create(SNetGetClosestPlayer);
end;
end.
