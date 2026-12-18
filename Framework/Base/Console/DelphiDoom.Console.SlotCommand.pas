{******************************************************************************}
{                                                                              }
{  DelphiDoom: console library - a command that takes the number of a slot     }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Console.SlotCommand;

{$I DelphiDoom.Console.inc}

interface

uses
  DelphiDoom.Console.Intf;

type
  /// <summary>What the command does with the number of the slot (for example the load of a saved game)</summary>
  TConsoleSlotAction = reference to procedure(ASlot: Integer);

  /// <summary>
  ///   Adapter between the console, that calls a command with two strings, and a routine that wants a
  ///   slot number (the saved games of Hexen): the text is converted and checked here, so that the
  ///   routine never receives something that is not a slot (issue #274)
  /// </summary>
  TConsoleSlotCommand = class sealed
  public
    /// <summary>
    ///   True if AText (blanks around it are ignored) is only digits and the number is below ASlotCount
    /// </summary>
    class function TryParseSlot(const AText: string; ASlotCount: Integer; out ASlot: Integer): Boolean; static;
    /// <summary>
    ///   Runs AAction with the slot written in AParam; if it is not a valid slot writes
    ///   "Invalid savegame slot (text)" to AOutput and AAction does not run
    /// </summary>
    class procedure Run(const AParam: string; ASlotCount: Integer; const AOutput: IConsoleOutput;
      const AAction: TConsoleSlotAction); static;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Console.Text;

const
  SInvalidSlot = 'Invalid savegame slot (%s)'#13#10;

{ TConsoleSlotCommand }

class function TConsoleSlotCommand.TryParseSlot(const AText: string; ASlotCount: Integer;
  out ASlot: Integer): Boolean;
var
  LText: string;
  LIndex: Integer;
begin
  ASlot := -1;
  LText := TConsoleText.Trim(AText);
  Result := LText <> '';
  // only digits: no sign, no blanks inside, nothing that StrToInt would accept as hexadecimal
  for LIndex := 1 to Length(LText) do
    if (LText[LIndex] < '0') or (LText[LIndex] > '9') then
      Result := False;
  if Result then
    Result := (Length(LText) <= 9) and TryStrToInt(LText, ASlot) and (ASlot < ASlotCount);
  if not Result then
    ASlot := -1;
end;

class procedure TConsoleSlotCommand.Run(const AParam: string; ASlotCount: Integer; const AOutput: IConsoleOutput;
  const AAction: TConsoleSlotAction);
var
  LSlot: Integer;
begin
  if not Assigned(AOutput) then
    raise EArgumentNilException.Create('AOutput');
  if not Assigned(AAction) then
    raise EArgumentNilException.Create('AAction');
  if TryParseSlot(AParam, ASlotCount, LSlot) then
    AAction(LSlot)
  else
    AOutput.Write(Format(SInvalidSlot, [AParam]));
end;

end.
