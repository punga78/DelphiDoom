{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - stream che da' un byte per volta          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.TrickleStream;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.Classes;

type
  /// <summary>Uno stream che da' al piu' un byte per lettura, come una pipe lenta</summary>
  TTrickleStream = class(TBytesStream)
  public
    function Read(var ABuffer; ACount: Longint): Longint; override;
  end;

implementation

{ TTrickleStream }

function TTrickleStream.Read(var ABuffer; ACount: Longint): Longint;
begin
  if ACount > 1 then
    ACount := 1;
  Result := inherited Read(ABuffer, ACount);
end;

end.
