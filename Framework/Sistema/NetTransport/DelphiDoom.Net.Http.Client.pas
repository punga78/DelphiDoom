{******************************************************************************}
{                                                                              }
{  DelphiDoom: net transport library - the web through the HTTP client of the  }
{  RTL                                                                         }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Net.Http.Client;
{$I DelphiDoom.Net.Transport.inc}

interface

uses
  System.SysUtils, DelphiDoom.Net.Http.Intf;

type
  /// <summary>
  ///   INetHttp on System.Net.HttpClient: each Get is a transfer of its own, in the background. Only a program names this
  ///   class (Quake3Server.dpr); the tests use a web in memory
  /// </summary>
  TNetHttpClient = class(TInterfacedObject, INetHttp)
  public
    /// <inheritdoc/>
    function Get(const AUrl: string): INetHttpTransfer;
  end;

implementation

uses
  DelphiDoom.Net.Http.ClientTransfer;

function TNetHttpClient.Get(const AUrl: string): INetHttpTransfer;
begin
  Result := TNetHttpClientTransfer.Create(AUrl);
end;

end.
