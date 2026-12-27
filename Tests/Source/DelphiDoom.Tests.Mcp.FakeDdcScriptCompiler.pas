{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - finto del compilatore DDScript            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.FakeDdcScriptCompiler;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Ddc.ScriptCompiler.Intf;

type
  /// <summary>
  ///   Stands for a ddc_*.dll: remembers the game and the code it got and answers with the
  ///   compiled code and the messages it was told to give
  /// </summary>
  TFakeDdcScriptCompiler = class(TInterfacedObject, IDdcScriptCompiler)
  strict private
    FCompiled: Boolean;
    FPCode: string;
    FMessages: string;
    FLastGame: string;
    FLastCode: string;
    FCalls: Integer;
  public
    /// <summary>The answer of every call</summary>
    constructor Create(ACompiled: Boolean; const APCode, AMessages: string);
    /// <summary>Gives the answer and remembers the arguments</summary>
    function Compile(const AGame: string; const ACode: string; var APCode: string; var AMessages: string): Boolean;
    /// <summary>The game of the last call</summary>
    property LastGame: string read FLastGame;
    /// <summary>The code of the last call</summary>
    property LastCode: string read FLastCode;
    /// <summary>How many times Compile was called</summary>
    property Calls: Integer read FCalls;
  end;

implementation

{ TFakeDdcScriptCompiler }

constructor TFakeDdcScriptCompiler.Create(ACompiled: Boolean; const APCode, AMessages: string);
begin
  inherited Create;
  FCompiled := ACompiled;
  FPCode := APCode;
  FMessages := AMessages;
end;

function TFakeDdcScriptCompiler.Compile(const AGame: string; const ACode: string; var APCode: string;
  var AMessages: string): Boolean;
begin
  Inc(FCalls);
  FLastGame := AGame;
  FLastCode := ACode;
  APCode := FPCode;
  AMessages := FMessages;
  Result := FCompiled;
end;

end.
