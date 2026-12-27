{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - trasporto finto                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.FakeTransport;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  System.Classes,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Transport.Intf;

type
  /// <summary>
  ///   Trasporto finto: da' i messaggi della lista Input uno alla volta (un messaggio uguale a
  ///   TOO_LARGE solleva l'eccezione del messaggio troppo lungo) e tiene le risposte in Output
  /// </summary>
  TFakeMcpTransport = class(TInterfacedObject, IMcpTransport)
  public
    const
      TOO_LARGE = '<too large>';
  strict private
    FInput: TStringList;
    FOutput: TStringList;
    FPosition: Integer;
  public
    constructor Create(const AMessages: array of string);
    destructor Destroy; override;
    function ReadMessage(out AMessage: string): Boolean;
    procedure WriteMessage(const AMessage: string);
    property Output: TStringList read FOutput;
  end;

implementation

{ TFakeMcpTransport }

constructor TFakeMcpTransport.Create(const AMessages: array of string);
var
  LMessage: string;
begin
  inherited Create;
  FInput := TStringList.Create;
  FOutput := TStringList.Create;
  for LMessage in AMessages do
    FInput.Add(LMessage);
end;

destructor TFakeMcpTransport.Destroy;
begin
  FOutput.Free;
  FInput.Free;
  inherited Destroy;
end;

function TFakeMcpTransport.ReadMessage(out AMessage: string): Boolean;
begin
  AMessage := '';
  if FPosition >= FInput.Count then
    Exit(False);
  AMessage := FInput[FPosition];
  Inc(FPosition);
  if AMessage = TOO_LARGE then
    raise EMcpMessageTooLargeException.Create(TOO_LARGE);
  Result := True;
end;

procedure TFakeMcpTransport.WriteMessage(const AMessage: string);
begin
  FOutput.Add(AMessage);
end;

end.
