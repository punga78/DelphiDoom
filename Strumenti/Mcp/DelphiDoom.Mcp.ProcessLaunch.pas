{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - command line and environment of a started program }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.ProcessLaunch;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Mcp.Types;

type
  /// <summary>
  ///   Builds what CreateProcess wants from checked values: the command line and the environment
  ///   block. Nothing of a request is passed through as text: an argument that could change the
  ///   meaning of the command line is refused
  /// </summary>
  TMcpProcessLaunch = class
  strict private
    class function Quote(const AArgument: string): string; static;
    class function NameOf(const AVariable: string): string; static;
  public
    /// <summary>
    ///   The executable and the arguments as one command line. An argument with a space is in
    ///   double quotes; EMcpToolException for a double quote, a control character, an empty
    ///   argument or a quoted one that ends with a backslash (the two parsers of Windows and of
    ///   Delphi read it differently)
    /// </summary>
    class function CommandLine(const AExecutable: string;
      const AArguments: TArray<string>): string; static;
    /// <summary>
    ///   The variables NAME=VALUE of ACurrent with those of AOverrides in place of the ones with the
    ///   same name (without regard to case) and the new ones at the end
    /// </summary>
    class function MergeEnvironment(const ACurrent,
      AOverrides: TArray<string>): TArray<string>; static;
    /// <summary>The variables as a block for CreateProcess: each one ends with #0, and the block with one more</summary>
    class function EnvironmentBlock(const AVariables: TArray<string>): string; static;
  end;

implementation

resourcestring
  SBadArgument = 'An argument of the program can not hold a double quote or a control character: %s';
  SEmptyArgument = 'An argument of the program is empty';
  STrailingBackslash = 'An argument with a space can not end with a backslash: %s';
  SBadVariable = 'A variable of the environment must be NAME=VALUE: %s';

{ TMcpProcessLaunch }

class function TMcpProcessLaunch.Quote(const AArgument: string): string;
var
  LCharacter: Char;
begin
  if AArgument = '' then
    raise EMcpToolException.Create(SEmptyArgument);
  for LCharacter in AArgument do
    if (LCharacter = '"') or (LCharacter < ' ') then
      raise EMcpToolException.CreateFmt(SBadArgument, [AArgument]);
  if (Pos(' ', AArgument) = 0) then
    Exit(AArgument);
  if AArgument.EndsWith('\') then
    raise EMcpToolException.CreateFmt(STrailingBackslash, [AArgument]);
  Result := '"' + AArgument + '"';
end;

class function TMcpProcessLaunch.CommandLine(const AExecutable: string;
  const AArguments: TArray<string>): string;
var
  LArgument: string;
begin
  Result := Quote(AExecutable);
  for LArgument in AArguments do
    Result := Result + ' ' + Quote(LArgument);
end;

class function TMcpProcessLaunch.NameOf(const AVariable: string): string;
var
  LSeparator: Integer;
begin
  // the variables of the current folders of the drives start with "=" (=C:=C:\...)
  LSeparator := Pos('=', AVariable, 2);
  if LSeparator = 0 then
    Result := AVariable
  else
    Result := Copy(AVariable, 1, LSeparator - 1);
end;

class function TMcpProcessLaunch.MergeEnvironment(const ACurrent, AOverrides: TArray<string>): TArray<string>;
var
  LOverride: string;
  LIndex: Integer;
  LFound: Boolean;
begin
  Result := Copy(ACurrent);
  for LOverride in AOverrides do
  begin
    if Pos('=', LOverride, 2) = 0 then
      raise EMcpToolException.CreateFmt(SBadVariable, [LOverride]);
    LFound := False;
    for LIndex := 0 to High(Result) do
      if SameText(NameOf(Result[LIndex]), NameOf(LOverride)) then
      begin
        Result[LIndex] := LOverride;
        LFound := True;
      end;
    if not LFound then
      Result := Result + [LOverride];
  end;
end;

class function TMcpProcessLaunch.EnvironmentBlock(const AVariables: TArray<string>): string;
var
  LVariable: string;
begin
  Result := '';
  for LVariable in AVariables do
    if LVariable <> '' then
      Result := Result + LVariable + #0;
  Result := Result + #0;
end;

end.
