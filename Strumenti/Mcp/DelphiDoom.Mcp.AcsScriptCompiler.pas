{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - script_compile for ACS (the BEHAVIOR of Hexen)     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.AcsScriptCompiler;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Acs.Intf,
  DelphiDoom.Mcp.Resource.Types,
  DelphiDoom.Mcp.ScriptIncludes.Intf,
  DelphiDoom.Mcp.ScriptCompiler.Intf;

type
  /// <summary>Makes an ACS compiler that reads the included files from AProvider</summary>
  TMcpAcsCompilerFactory = reference to function(const AProvider: IAcsSourceProvider): IAcsCompiler;

  /// <summary>
  ///   IMcpScriptCompiler for ACS over the port of ACC of IdTech1\Acs: the result is the object
  ///   code of a BEHAVIOR lump. ACC stops at the first error and gives its line, not its column
  /// </summary>
  TMcpAcsScriptCompiler = class(TInterfacedObject, IMcpScriptCompiler)
  strict private
    FCreateCompiler: TMcpAcsCompilerFactory;
    class function MessageText(const AMessage: string): string; static;
  public
    /// <summary>ACreateCompiler makes the compiler of each call (the included files change with the call)</summary>
    /// <exception cref="EArgumentNilException">ACreateCompiler is nil</exception>
    constructor Create(const ACreateCompiler: TMcpAcsCompilerFactory);
    /// <summary>acs</summary>
    function GetLanguage: string;
    /// <summary>None: ACS is the same for every game that has BEHAVIOR lumps</summary>
    function GetGames: TArray<string>;
    /// <summary>Compiles the script; an error of ACC is a result with Compiled false and the line</summary>
    function Compile(const ASourceName: string; const ASource: TBytes; const AGame: string;
      const AIncludes: IMcpScriptIncludes): TMcpScriptResult;
  end;

implementation

uses
  DelphiDoom.Acs.Types;

const
  LANGUAGE_ACS = 'acs';
  // the first line of the messages of ACC when they have a position: "Line N in file 'X' ..."
  POSITION_LINE_START = 'Line ';

type
  /// <summary>IAcsSourceProvider over the included files of the call (none when nil)</summary>
  TMcpAcsIncludeProvider = class(TInterfacedObject, IAcsSourceProvider)
  strict private
    FIncludes: IMcpScriptIncludes;
  public
    /// <summary>AIncludes may be nil</summary>
    constructor Create(const AIncludes: IMcpScriptIncludes);
    /// <summary>The included file through the workspace</summary>
    function TryLoad(const AName: string; out AText: TBytes): Boolean;
  end;

{ TMcpAcsIncludeProvider }

constructor TMcpAcsIncludeProvider.Create(const AIncludes: IMcpScriptIncludes);
begin
  inherited Create;
  FIncludes := AIncludes;
end;

function TMcpAcsIncludeProvider.TryLoad(const AName: string; out AText: TBytes): Boolean;
begin
  AText := nil;
  Result := Assigned(FIncludes) and FIncludes.TryLoad(AName, AText);
end;

{ TMcpAcsScriptCompiler }

constructor TMcpAcsScriptCompiler.Create(const ACreateCompiler: TMcpAcsCompilerFactory);
begin
  inherited Create;
  if not Assigned(ACreateCompiler) then
    raise EArgumentNilException.Create('ACreateCompiler');
  FCreateCompiler := ACreateCompiler;
end;

function TMcpAcsScriptCompiler.GetLanguage: string;
begin
  Result := LANGUAGE_ACS;
end;

function TMcpAcsScriptCompiler.GetGames: TArray<string>;
begin
  Result := nil;
end;

class function TMcpAcsScriptCompiler.MessageText(const AMessage: string): string;
var
  LLine: string;
begin
  Result := '';
  for LLine in AMessage.Split([#13#10, #10]) do
  begin
    if (Trim(LLine) = '') or LLine.StartsWith(POSITION_LINE_START) then
      Continue;
    if Result <> '' then
      Result := Result + ' ';
    Result := Result + Trim(LLine);
  end;
end;

function TMcpAcsScriptCompiler.Compile(const ASourceName: string; const ASource: TBytes;
  const AGame: string; const AIncludes: IMcpScriptIncludes): TMcpScriptResult;
var
  LCompiler: IAcsCompiler;
  LMessage: TMcpScriptMessage;
begin
  Result := Default(TMcpScriptResult);
  LCompiler := FCreateCompiler(TMcpAcsIncludeProvider.Create(AIncludes));
  try
    Result.Code := LCompiler.Compile(ASourceName, ASource);
    Result.Compiled := True;
  except
    on E: EAcsCompileException do
    begin
      LMessage := Default(TMcpScriptMessage);
      LMessage.Kind := TMcpScriptMessageKind.Error;
      if E.HasPosition then
      begin
        LMessage.FileName := E.SourceName;
        LMessage.Line := E.Line;
      end;
      LMessage.Text := MessageText(E.Message);
      Result.Messages := [LMessage];
    end;
  end;
end;

end.
