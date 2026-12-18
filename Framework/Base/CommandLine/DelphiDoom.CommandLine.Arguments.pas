{******************************************************************************}
{                                                                              }
{  DelphiDoom: command line library - the arguments                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.CommandLine.Arguments;

{$I DelphiDoom.CommandLine.inc}

interface

uses
  System.SysUtils, DelphiDoom.CommandLine.Intf;

type
  /// <summary>An immutable command line: the arguments are made upper case when it is made</summary>
  TCommandLine = class(TInterfacedObject, ICommandLine)
  private
    FItems: TArray<string>;
  public
    /// <summary>
    /// Copies the arguments and converts each to upper case; item 0 is the program name.
    /// </summary>
    constructor Create(const AItems: TArray<string>);
    /// <summary>
    /// Number of arguments, program name included.
    /// </summary>
    function GetCount: Integer;
    /// <summary>
    /// The upper case argument at the given position (0 is the program name).
    /// </summary>
    /// <exception cref="ECommandLineException">The index is outside the arguments.</exception>
    function GetItem(AIndex: Integer): string;
    /// <summary>
    /// Position of a parameter, compared case-insensitively, searching from position 1; 0 if it is
    /// absent.
    /// </summary>
    function IndexOf(const AName: string): Integer;
    /// <summary>
    /// True if the parameter is present after the program name.
    /// </summary>
    function Has(const AName: string): Boolean;
    /// <summary>
    /// Arguments that follow the parameter, up to the end or to the next one starting with a minus
    /// sign.
    /// </summary>
    /// <returns>The values, or nil if the parameter is absent.</returns>
    function ValuesAfter(const AName: string): TArray<string>;
    /// <summary>
    /// Arguments after the program name joined with single spaces.
    /// </summary>
    function Text: string;
  end;

implementation

uses
  DelphiDoom.CommandLine.Types;

const
  SBadPosition = 'The argument %d does not exist (there are %d)';

{ TCommandLine }

constructor TCommandLine.Create(const AItems: TArray<string>);
var
  LIndex: Integer;
begin
  inherited Create;
  SetLength(FItems, Length(AItems));
  for LIndex := 0 to High(AItems) do
    FItems[LIndex] := UpperCase(AItems[LIndex]);
end;

function TCommandLine.GetCount: Integer;
begin
  Result := Length(FItems);
end;

function TCommandLine.GetItem(AIndex: Integer): string;
begin
  if (AIndex < 0) or (AIndex >= Length(FItems)) then
    raise ECommandLineException.CreateFmt(SBadPosition, [AIndex, Length(FItems)]);
  Result := FItems[AIndex];
end;

function TCommandLine.IndexOf(const AName: string): Integer;
var
  LName: string;
begin
  LName := UpperCase(AName);
  for Result := 1 to High(FItems) do
    if FItems[Result] = LName then
      Exit;
  Result := 0;
end;

function TCommandLine.Has(const AName: string): Boolean;
begin
  Result := IndexOf(AName) > 0;
end;

function TCommandLine.ValuesAfter(const AName: string): TArray<string>;
var
  LStart, LEnd: Integer;
begin
  Result := nil;
  LStart := IndexOf(AName);
  if LStart = 0 then
    Exit;
  LEnd := LStart + 1;
  while (LEnd < Length(FItems)) and ((FItems[LEnd] = '') or (FItems[LEnd][1] <> '-')) do
    Inc(LEnd);
  Result := Copy(FItems, LStart + 1, LEnd - LStart - 1);
end;

function TCommandLine.Text: string;
var
  LIndex: Integer;
begin
  Result := '';
  for LIndex := 1 to High(FItems) do
  begin
    if LIndex > 1 then
      Result := Result + ' ';
    Result := Result + FItems[LIndex];
  end;
end;

end.
