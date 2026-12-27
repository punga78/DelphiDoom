{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - options of the command line                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.CommandLine;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Mcp.Types;

type
  /// <summary>
  ///   Reads the options of DDMcp: --workspace DIR (required), --read-only DIR (repeatable),
  ///   --game NAME=EXE (repeatable, once for each game), --help
  /// </summary>
  TMcpCommandLine = class
  strict private
    class function ParseGame(const AValue: string;
      const AGames: TArray<TMcpGameExecutable>): TMcpGameExecutable; static;
  public
    /// <summary>The options of the arguments (without the program name); EMcpException when wrong</summary>
    class function Parse(const AArguments: TArray<string>): TMcpOptions; static;
    /// <summary>The usage text</summary>
    class function Usage: string; static;
    /// <summary>True for the games game_run knows: doom, heretic, hexen, strife</summary>
    class function IsGame(const AGame: string): Boolean; static;
  end;

implementation

const
  GAME_NAMES: array[0..3] of string = ('doom', 'heretic', 'hexen', 'strife');

resourcestring
  SUsage = 'DDMcp --workspace <folder> [--read-only <folder>]... [--game <game>=<executable>]...'#13#10 +
    '  MCP server (JSON-RPC 2.0 over stdin/stdout, one message per line) over the WAD library.'#13#10 +
    '  --workspace  the only folder the server writes to (it must exist)'#13#10 +
    '  --read-only  a folder the server may read but never write (IWADs); may be repeated'#13#10 +
    '  --game       the executable game_run starts for a game (doom, heretic, hexen, strife),'#13#10 +
    '               e.g. --game doom=C:\DelphiDoom\Doom32.exe; may be repeated, once for each game'#13#10 +
    '  --help       this text';
  SMissingValue = 'The option %s needs a value';
  SUnknownOption = 'Unknown option "%s"';
  SNoWorkspace = 'The option --workspace is required';
  STwoWorkspaces = 'The option --workspace can be given only once';
  SBadGame = 'The option --game wants <game>=<executable>, with the game one of doom, heretic, hexen, strife: "%s"';
  STwoGames = 'The option --game names the game %s twice';

{ TMcpCommandLine }

class function TMcpCommandLine.Usage: string;
begin
  Result := SUsage;
end;

class function TMcpCommandLine.IsGame(const AGame: string): Boolean;
var
  LName: string;
begin
  for LName in GAME_NAMES do
    if LName = AGame then
      Exit(True);
  Result := False;
end;

class function TMcpCommandLine.ParseGame(const AValue: string;
  const AGames: TArray<TMcpGameExecutable>): TMcpGameExecutable;
var
  LSeparator: Integer;
  LGame: TMcpGameExecutable;
begin
  LSeparator := Pos('=', AValue);
  if LSeparator < 2 then
    raise EMcpException.CreateFmt(SBadGame, [AValue]);
  Result.Game := LowerCase(Trim(Copy(AValue, 1, LSeparator - 1)));
  Result.Path := Trim(Copy(AValue, LSeparator + 1, MaxInt));
  if not IsGame(Result.Game) or (Result.Path = '') then
    raise EMcpException.CreateFmt(SBadGame, [AValue]);
  for LGame in AGames do
    if LGame.Game = Result.Game then
      raise EMcpException.CreateFmt(STwoGames, [Result.Game]);
end;

class function TMcpCommandLine.Parse(const AArguments: TArray<string>): TMcpOptions;
var
  LIndex: Integer;
  LOption: string;
begin
  Result := Default(TMcpOptions);
  LIndex := 0;
  while LIndex <= High(AArguments) do
  begin
    LOption := LowerCase(AArguments[LIndex]);
    if (LOption = '--help') or (LOption = '-h') or (LOption = '/?') then
    begin
      Result.ShowHelp := True;
      Exit;
    end;
    if (LOption <> '--workspace') and (LOption <> '--read-only') and (LOption <> '--game') then
      raise EMcpException.CreateFmt(SUnknownOption, [AArguments[LIndex]]);
    if LIndex = High(AArguments) then
      raise EMcpException.CreateFmt(SMissingValue, [AArguments[LIndex]]);
    if LOption = '--workspace' then
    begin
      if Result.WorkspaceRoot <> '' then
        raise EMcpException.Create(STwoWorkspaces);
      Result.WorkspaceRoot := AArguments[LIndex + 1];
    end
    else if LOption = '--game' then
      Result.Games := Result.Games + [ParseGame(AArguments[LIndex + 1], Result.Games)]
    else
      Result.ReadOnlyRoots := Result.ReadOnlyRoots + [AArguments[LIndex + 1]];
    Inc(LIndex, 2);
  end;
  if Result.WorkspaceRoot = '' then
    raise EMcpException.Create(SNoWorkspace);
end;

end.
