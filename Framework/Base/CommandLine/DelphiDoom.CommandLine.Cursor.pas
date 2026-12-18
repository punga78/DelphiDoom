{******************************************************************************}
{                                                                              }
{  DelphiDoom: command line library - reading the arguments one after another   }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.CommandLine.Cursor;

{$I DelphiDoom.CommandLine.inc}

interface

uses
  System.SysUtils, DelphiDoom.CommandLine.Intf,
  DelphiDoom.CommandLine.CommandLineCursor.Intf;

type
  /// <summary>
  ///   ICommandLineCursor over an ICommandLine: it starts after the name of the program. The name of a parameter is
  ///   given in lower case, its values as the command line has them
  /// </summary>
  TCommandLineCursor = class(TInterfacedObject, ICommandLineCursor)
  strict private
    FCommandLine: ICommandLine;
    FPosition: Integer;
    FName: string;
  public
    /// <summary>
    /// Creates a cursor that starts at the first argument after the program name.
    /// </summary>
    /// <exception cref="EArgumentNilException">The command line is nil.</exception>
    constructor Create(const ACommandLine: ICommandLine);
    /// <summary>
    /// Moves to the next argument and returns its name in lower case.
    /// </summary>
    /// <returns>False, with an empty name, when no arguments are left.</returns>
    function Next(out AName: string): Boolean;
    /// <summary>
    /// Number of arguments not yet read, never negative.
    /// </summary>
    function Remaining: Integer;
    /// <summary>
    /// Reads the next argument as the value of the last parameter, keeping its original case.
    /// </summary>
    /// <exception cref="ECommandLineException">No arguments are left.</exception>
    function Value: string;
    /// <summary>
    /// Reads the next argument as a whole number.
    /// </summary>
    /// <exception cref="ECommandLineException">The value is missing or is not a number.</exception>
    function IntegerValue: Integer;
  end;

implementation

uses
  DelphiDoom.CommandLine.Types;

const
  SNeedsValue = '%s needs a value';
  SNeedsNumber = '%s needs a whole number, not "%s"';

constructor TCommandLineCursor.Create(const ACommandLine: ICommandLine);
begin
  inherited Create;
  if not Assigned(ACommandLine) then
    raise EArgumentNilException.Create('ACommandLine');
  FCommandLine := ACommandLine;
  // position 0 is the name of the program
  FPosition := 1;
end;

function TCommandLineCursor.Next(out AName: string): Boolean;
begin
  Result := FPosition < FCommandLine.Count;
  if Result then
  begin
    FName := FCommandLine[FPosition].ToLowerInvariant;
    Inc(FPosition);
  end
  else
    FName := '';
  AName := FName;
end;

function TCommandLineCursor.Remaining: Integer;
begin
  Result := FCommandLine.Count - FPosition;
  if Result < 0 then
    Result := 0;
end;

function TCommandLineCursor.Value: string;
begin
  if Remaining = 0 then
    raise ECommandLineException.CreateFmt(SNeedsValue, [FName]);
  Result := FCommandLine[FPosition];
  Inc(FPosition);
end;

function TCommandLineCursor.IntegerValue: Integer;
var
  LText: string;
begin
  LText := Value;
  if not TryStrToInt(LText, Result) then
    raise ECommandLineException.CreateFmt(SNeedsNumber, [FName, LText]);
end;

end.
