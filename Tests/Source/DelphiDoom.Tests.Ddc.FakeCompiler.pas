{******************************************************************************}
{                                                                              }
{  DelphiDoom: finto compilatore degli script di ddc (DUnitX)                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Ddc.FakeCompiler;

{$I ..\..\Framework\Scripting\PascalScript\PascalScriptCodegen.inc}

interface

uses
  DelphiDoom.Ddc.ScriptCompiler.Intf;

type
  /// <summary>IDdcScriptCompiler che registra la richiesta e restituisce cio' che il test prepara.</summary>
  TFakeCompiler = class(TInterfacedObject, IDdcScriptCompiler)
  strict private
    FCalls: Integer;
    FGame: string;
    FCode: string;
    FPCode: string;
    FMessages: string;
    FSucceeds: Boolean;
  public
    /// <summary>Prepara un compilatore che riesce.</summary>
    constructor Create;
    /// <summary>Registra la richiesta e risponde.</summary>
    function Compile(const AGame: string; const ACode: string; var APCode: string; var AMessages: string): Boolean;
    /// <summary>Quante compilazioni sono state chieste.</summary>
    property Calls: Integer read FCalls;
    /// <summary>Il gioco chiesto.</summary>
    property Game: string read FGame;
    /// <summary>Il codice ricevuto.</summary>
    property Code: string read FCode;
    /// <summary>Il compilato da restituire.</summary>
    property PCode: string read FPCode write FPCode;
    /// <summary>I messaggi restituiti.</summary>
    property Messages: string read FMessages;
    /// <summary>L'esito da restituire.</summary>
    property Succeeds: Boolean read FSucceeds write FSucceeds;
  end;

implementation

constructor TFakeCompiler.Create;
begin
  inherited Create;
  FPCode := 'PCODE';
  FMessages := 'messaggio del compilatore';
  FSucceeds := True;
end;

function TFakeCompiler.Compile(const AGame: string; const ACode: string; var APCode: string;
  var AMessages: string): Boolean;
begin
  Inc(FCalls);
  FGame := AGame;
  FCode := ACode;
  APCode := FPCode;
  AMessages := FMessages;
  Result := FSucceeds;
end;

end.
