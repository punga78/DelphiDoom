{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - strumento finto                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.FakeTool;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Tool.Intf;

type
  /// <summary>
  ///   Strumento finto: restituisce il testo dato (con gli argomenti ricevuti in LastArguments),
  ///   oppure solleva EMcpToolException con il testo quando Fails e' vero
  /// </summary>
  TFakeMcpTool = class(TInterfacedObject, IMcpTool)
  strict private
    FName: string;
    FText: string;
    FSchema: string;
    FFails: Boolean;
    FCalls: Integer;
    FLastArguments: string;
  public
    constructor Create(const AName, AText: string; AFails: Boolean = False;
      const ASchema: string = '{"type":"object"}');
    function GetName: string;
    function GetDescription: string;
    function GetInputSchema: string;
    function Execute(const AArguments: TJSONObject): string;
    property Calls: Integer read FCalls;
    property LastArguments: string read FLastArguments;
  end;

implementation

{ TFakeMcpTool }

constructor TFakeMcpTool.Create(const AName, AText: string; AFails: Boolean; const ASchema: string);
begin
  inherited Create;
  FName := AName;
  FText := AText;
  FFails := AFails;
  FSchema := ASchema;
end;

function TFakeMcpTool.GetName: string;
begin
  Result := FName;
end;

function TFakeMcpTool.GetDescription: string;
begin
  Result := 'Strumento finto ' + FName;
end;

function TFakeMcpTool.GetInputSchema: string;
begin
  Result := FSchema;
end;

function TFakeMcpTool.Execute(const AArguments: TJSONObject): string;
begin
  Inc(FCalls);
  if Assigned(AArguments) then
    FLastArguments := AArguments.ToJSON
  else
    FLastArguments := '';
  if FFails then
    raise EMcpToolException.Create(FText);
  Result := FText;
end;

end.
