{******************************************************************************}
{                                                                              }
{  DelphiDoom: sprites                                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit sprites;
// stub of the harness: MoveSprites in the trace
interface
procedure MoveSprites;
implementation
uses harness_level;
procedure MoveSprites;
begin
  HarnessTrace.Call('MoveSprites', []);
end;
end.
