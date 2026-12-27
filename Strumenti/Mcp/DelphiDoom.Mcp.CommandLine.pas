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
  /// <summary>Reads the options of DDMcp: --workspace DIR (required), --read-only DIR (repeatable), --help</summary>
  TMcpCommandLine = class
  public
    /// <summary>The options of the arguments (without the program name); EMcpException when wrong</summary>
    class function Parse(const AArguments: TArray<string>): TMcpOptions; static;
    /// <summary>The usage text</summary>
    class function Usage: string; static;
  end;

implementation

resourcestring
  SUsage = 'DDMcp --workspace <folder> [--read-only <folder>]...'#13#10 +
    '  MCP server (JSON-RPC 2.0 over stdin/stdout, one message per line) over the WAD library.'#13#10 +
    '  --workspace  the only folder the server writes to (it must exist)'#13#10 +
    '  --read-only  a folder the server may read but never write (IWADs); may be repeated'#13#10 +
    '  --help       this text';
  SMissingValue = 'The option %s needs a folder';
  SUnknownOption = 'Unknown option "%s"';
  SNoWorkspace = 'The option --workspace is required';
  STwoWorkspaces = 'The option --workspace can be given only once';

{ TMcpCommandLine }

class function TMcpCommandLine.Usage: string;
begin
  Result := SUsage;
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
    if (LOption <> '--workspace') and (LOption <> '--read-only') then
      raise EMcpException.CreateFmt(SUnknownOption, [AArguments[LIndex]]);
    if LIndex = High(AArguments) then
      raise EMcpException.CreateFmt(SMissingValue, [AArguments[LIndex]]);
    if LOption = '--workspace' then
    begin
      if Result.WorkspaceRoot <> '' then
        raise EMcpException.Create(STwoWorkspaces);
      Result.WorkspaceRoot := AArguments[LIndex + 1];
    end
    else
      Result.ReadOnlyRoots := Result.ReadOnlyRoots + [AArguments[LIndex + 1]];
    Inc(LIndex, 2);
  end;
  if Result.WorkspaceRoot = '' then
    raise EMcpException.Create(SNoWorkspace);
end;

end.
