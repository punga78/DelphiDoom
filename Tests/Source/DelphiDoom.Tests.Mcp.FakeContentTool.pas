{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - strumento finto con un'immagine           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.FakeContentTool;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Mcp.Tool.Intf,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.ContentTool.Intf;

type
  /// <summary>Strumento finto con contenuti: il testo dato e un'immagine di tre byte (1, 2, 3)</summary>
  TFakeMcpContentTool = class(TInterfacedObject, IMcpTool, IMcpContentTool)
  strict private
    FName: string;
    FText: string;
  public
    constructor Create(const AName, AText: string);
    function GetName: string;
    function GetDescription: string;
    function GetInputSchema: string;
    function Execute(const AArguments: TJSONObject): string;
    function ExecuteContent(const AArguments: TJSONObject): TMcpToolContent;
  end;

implementation

{ TFakeMcpContentTool }

constructor TFakeMcpContentTool.Create(const AName, AText: string);
begin
  inherited Create;
  FName := AName;
  FText := AText;
end;

function TFakeMcpContentTool.GetName: string;
begin
  Result := FName;
end;

function TFakeMcpContentTool.GetDescription: string;
begin
  Result := 'Strumento finto con immagine ' + FName;
end;

function TFakeMcpContentTool.GetInputSchema: string;
begin
  Result := '{"type":"object"}';
end;

function TFakeMcpContentTool.Execute(const AArguments: TJSONObject): string;
begin
  Result := 'Execute non deve essere chiamato';
end;

function TFakeMcpContentTool.ExecuteContent(const AArguments: TJSONObject): TMcpToolContent;
var
  LImage: TMcpImageContent;
begin
  Result.Text := FText;
  LImage.MimeType := 'image/png';
  LImage.Data := TBytes.Create(1, 2, 3);
  Result.Images := [LImage];
end;

end.
