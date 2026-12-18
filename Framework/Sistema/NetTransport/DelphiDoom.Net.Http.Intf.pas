{******************************************************************************}
{                                                                              }
{  DelphiDoom: net transport library - the contract of a file fetched over     }
{  HTTP (the download of a game file from a web server)                        }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Net.Http.Intf;
{$I DelphiDoom.Net.Transport.inc}

interface

uses
  System.SysUtils;

type
  /// <summary>Where a transfer is</summary>
  TNetHttpStatus = (
    /// <summary>Bytes may still come</summary>
    Running,
    /// <summary>The whole file came (the server answered with a code below 400)</summary>
    Done,
    /// <summary>The transfer failed or was cancelled: ResponseCode and ErrorText say why</summary>
    Failed);

  /// <summary>
  ///   A file being fetched. It is asked from the thread of the game, one call per frame, and nothing it does reaches
  ///   the caller from another thread: the bytes wait inside it until Poll takes them
  /// </summary>
  INetHttpTransfer = interface
    ['{8C1F4A27-6E93-4B05-A2D8-37E5B9C10F64}']
    /// <summary>The bytes that came since the last call (empty when none) and where the transfer is</summary>
    function Poll(out AData: TBytes): TNetHttpStatus;
    /// <summary>The HTTP status code of the answer; 0 when no answer came</summary>
    function ResponseCode: Integer;
    /// <summary>Why the transfer failed (empty when it did not)</summary>
    function ErrorText: string;
    /// <summary>The transfer stops; Poll says Failed from now on. Nothing when it is over</summary>
    procedure Cancel;
  end;

  /// <summary>
  ///   The web as a program is given it: without one nothing is ever fetched. Get never blocks and never raises for a
  ///   failure of the network: the transfer it returns fails
  /// </summary>
  // stile-ok: S05 il trasferimento e chi lo apre sono un solo contratto
  INetHttp = interface
    ['{3E9B7D51-0A24-4C6F-8B13-D2F76A4E85C9}']
    /// <summary>Starts fetching AUrl ("http://host/path")</summary>
    function Get(const AUrl: string): INetHttpTransfer;
  end;

implementation

end.
