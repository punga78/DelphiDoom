{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - documentazione finta                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.FakeDocsCatalog;

{$I DelphiDoom.Tests.inc}

interface

uses
  DelphiDoom.Mcp.Docs.Types,
  DelphiDoom.Mcp.Docs.Intf;

type
  /// <summary>Tre argomenti inventati</summary>
  TFakeMcpDocsCatalog = class(TInterfacedObject, IMcpDocsCatalog)
  public
    function Topics: TArray<TMcpDocTopic>;
  end;

implementation

{ TFakeMcpDocsCatalog }

function TFakeMcpDocsCatalog.Topics: TArray<TMcpDocTopic>;
begin
  SetLength(Result, 3);
  Result[0].Name := 'alpha';
  Result[0].Title := 'First';
  Result[0].Text := 'a door and a key';
  Result[1].Name := 'beta';
  Result[1].Title := 'Keys';
  Result[1].Text := 'colours';
  Result[2].Name := 'gamma';
  Result[2].Title := 'Sounds';
  Result[2].Text := 'music';
end;

end.
