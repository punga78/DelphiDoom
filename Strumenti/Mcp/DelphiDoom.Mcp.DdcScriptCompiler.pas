{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - script_compile for the Pascal Script of DelphiDoom }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.DdcScriptCompiler;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Ddc.ScriptCompiler.Intf,
  DelphiDoom.Mcp.Resource.Types,
  DelphiDoom.Mcp.ScriptIncludes.Intf,
  DelphiDoom.Mcp.ScriptCompiler.Intf;

type
  /// <summary>
  ///   IMcpScriptCompiler for DDScript (the Pascal Script of the maps and of the actors) over the
  ///   compiler of a game (IDdcScriptCompiler: the ddc_*.dll beside the server, as ddc.exe uses
  ///   them). The game is one of a closed list, because it names the DLL that is loaded; the
  ///   include directives are refused, because the DLLs would read the files from the disk
  ///   without passing through the workspace
  /// </summary>
  TMcpDdcScriptCompiler = class(TInterfacedObject, IMcpScriptCompiler)
  strict private
    FCompiler: IDdcScriptCompiler;
    class function HasIncludeDirective(const ACode: string): Boolean; static;
  public
    /// <summary>ACompiler compiles the code with the DLL of the game</summary>
    /// <exception cref="EArgumentNilException">ACompiler is nil</exception>
    constructor Create(const ACompiler: IDdcScriptCompiler);
    /// <summary>ddscript</summary>
    function GetLanguage: string;
    /// <summary>doom, heretic, hexen, strife</summary>
    function GetGames: TArray<string>;
    /// <summary>
    ///   Compiles the script with the DLL of AGame; the messages have the row and the column of
    ///   Pascal Script. EMcpToolException for a game out of the list or an include directive
    /// </summary>
    function Compile(const ASourceName: string; const ASource: TBytes; const AGame: string;
      const AIncludes: IMcpScriptIncludes): TMcpScriptResult;
  end;

implementation

uses
  System.RegularExpressions,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.PascalScriptMessages;

const
  LANGUAGE_DDSCRIPT = 'ddscript';
  GAMES: array[0..3] of string = ('doom', 'heretic', 'hexen', 'strife');
  // {$I name}, {$INCLUDE name}, (*$I name*): not {$I+}, {$I-} or {$IFDEF}
  INCLUDE_PATTERN = '(\{|\(\*)\s*\$(I|INCLUDE)(\s|''|"|\}|\*\))';
  // the compiled code is one byte in each character (ddc_base)
  BYTE_MASK = $FF;

resourcestring
  SUnknownGame = 'DDScript compiles for doom, heretic, hexen or strife, not "%s"';
  SIncludeRefused = 'The script includes a file ({$I} or {$INCLUDE}): script_compile does not allow it, ' +
    'put the text of the file in the script';

{ TMcpDdcScriptCompiler }

constructor TMcpDdcScriptCompiler.Create(const ACompiler: IDdcScriptCompiler);
begin
  inherited Create;
  if not Assigned(ACompiler) then
    raise EArgumentNilException.Create('ACompiler');
  FCompiler := ACompiler;
end;

function TMcpDdcScriptCompiler.GetLanguage: string;
begin
  Result := LANGUAGE_DDSCRIPT;
end;

function TMcpDdcScriptCompiler.GetGames: TArray<string>;
var
  LIndex: Integer;
begin
  SetLength(Result, Length(GAMES));
  for LIndex := 0 to High(GAMES) do
    Result[LIndex] := GAMES[LIndex];
end;

class function TMcpDdcScriptCompiler.HasIncludeDirective(const ACode: string): Boolean;
begin
  Result := TRegEx.IsMatch(ACode, INCLUDE_PATTERN, [roIgnoreCase]);
end;

function TMcpDdcScriptCompiler.Compile(const ASourceName: string; const ASource: TBytes;
  const AGame: string; const AIncludes: IMcpScriptIncludes): TMcpScriptResult;
var
  LGame: string;
  LKnown: Boolean;
  LEncoding: TEncoding;
  LPreamble: Integer;
  LCode: string;
  LPCode: string;
  LMessages: string;
  LIndex: Integer;
begin
  LKnown := False;
  LGame := LowerCase(AGame);
  for LIndex := 0 to High(GAMES) do
    if LGame = GAMES[LIndex] then
      LKnown := True;
  if not LKnown then
    raise EMcpToolException.CreateFmt(SUnknownGame, [AGame]);

  // as TStringList.LoadFromFile of ddc.exe reads it: UTF-8 with a BOM, otherwise ANSI
  LEncoding := nil;
  LPreamble := TEncoding.GetBufferEncoding(ASource, LEncoding, TEncoding.ANSI);
  LCode := LEncoding.GetString(ASource, LPreamble, Length(ASource) - LPreamble);
  if HasIncludeDirective(LCode) then
    raise EMcpToolException.Create(SIncludeRefused);

  Result := Default(TMcpScriptResult);
  LPCode := '';
  LMessages := '';
  Result.Compiled := FCompiler.Compile(LGame, LCode, LPCode, LMessages);
  Result.Messages := TMcpPascalScriptMessages.Parse(LMessages);
  if Result.Compiled then
  begin
    SetLength(Result.Code, Length(LPCode));
    for LIndex := 1 to Length(LPCode) do
      Result.Code[LIndex - 1] := Byte(Ord(LPCode[LIndex]) and BYTE_MASK);
  end;
end;

end.
