{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - finto dei file inclusi                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.FakeScriptIncludes;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  System.Generics.Collections,
  DelphiDoom.Mcp.ScriptIncludes.Intf;

type
  /// <summary>Included files held in memory</summary>
  TFakeScriptIncludes = class(TInterfacedObject, IMcpScriptIncludes)
  strict private
    FFiles: TDictionary<string, TBytes>;
  public
    /// <summary>No file</summary>
    constructor Create;
    /// <summary>Frees the files</summary>
    destructor Destroy; override;
    /// <summary>Adds the file AName with the text AText (8 bit)</summary>
    procedure Add(const AName: string; const AText: AnsiString);
    /// <summary>The file, when it was added (the case of the name does not matter)</summary>
    function TryLoad(const AName: string; out AText: TBytes): Boolean;
  end;

implementation

{ TFakeScriptIncludes }

constructor TFakeScriptIncludes.Create;
begin
  inherited Create;
  FFiles := TDictionary<string, TBytes>.Create;
end;

destructor TFakeScriptIncludes.Destroy;
begin
  FFiles.Free;
  inherited;
end;

procedure TFakeScriptIncludes.Add(const AName: string; const AText: AnsiString);
var
  LBytes: TBytes;
begin
  SetLength(LBytes, Length(AText));
  if Length(AText) > 0 then
    Move(AText[1], LBytes[0], Length(AText));
  FFiles.AddOrSetValue(LowerCase(AName), LBytes);
end;

function TFakeScriptIncludes.TryLoad(const AName: string; out AText: TBytes): Boolean;
begin
  Result := FFiles.TryGetValue(LowerCase(AName), AText);
end;

end.
