{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the history of the console lines           }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software):                }
{  historyEditLines and the history keys of Console_Key (cl_keys.c).          }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the    }
{  Quake III Arena source code and is therefore available under the GNU       }
{  General Public License, version 2 or (at your option) any later version.   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Console.History;
{$I DelphiDoom.Quake3.inc}

interface

uses
  DelphiDoom.Quake3.Console.Intf;

type
  /// <summary>
  ///   The last 32 lines entered, in a ring, and the one being looked at. As in the C: going back with nothing
  ///   entered gives an empty line, and after 32 lines going forward past the newest gives the oldest kept
  /// </summary>
  TQ3ConsoleHistory = class
  strict private
    const
      // COMMAND_HISTORY
      CAPACITY = 32;
    var
      FLines: array[0..CAPACITY - 1] of TQ3ConsoleFieldState;
      // the lines entered so far and the one shown, never more than FNext
      FNext: Integer;
      FLine: Integer;
  public
    /// <summary>Keeps a line just run and looks past it</summary>
    procedure Add(const AState: TQ3ConsoleFieldState);
    /// <summary>One line back, staying on the oldest; the line to show</summary>
    function Older: TQ3ConsoleFieldState;
    /// <summary>One line on; False past the newest, where the typed line does not change</summary>
    function Newer(out AState: TQ3ConsoleFieldState): Boolean;
  end;

implementation

{ TQ3ConsoleHistory }

procedure TQ3ConsoleHistory.Add(const AState: TQ3ConsoleFieldState);
begin
  FLines[FNext mod CAPACITY] := AState;
  Inc(FNext);
  FLine := FNext;
end;

function TQ3ConsoleHistory.Older: TQ3ConsoleFieldState;
begin
  if (FNext - FLine < CAPACITY) and (FLine > 0) then
    Dec(FLine);
  Result := FLines[FLine mod CAPACITY];
end;

function TQ3ConsoleHistory.Newer(out AState: TQ3ConsoleFieldState): Boolean;
begin
  AState := Default(TQ3ConsoleFieldState);
  Result := FLine <> FNext;
  if not Result then
    Exit;
  Inc(FLine);
  AState := FLines[FLine mod CAPACITY];
end;

end.
