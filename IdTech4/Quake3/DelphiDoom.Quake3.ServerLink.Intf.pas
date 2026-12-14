{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - what the client knows of its server         }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.ServerLink.Intf;
{$I DelphiDoom.Quake3.inc}

interface

type
  /// <summary>
  ///   What differs between a client of the server of its own process and a client of a server across the
  ///   network: when it may connect, the time of its commands and who it says it is
  /// </summary>
  IQ3ServerLink = interface
    ['{D2F4A8B1-7C36-4E5A-9D08-4B61C3E72A95}']
    /// <summary>True when the client may ask to be let in</summary>
    function IsReady: Boolean;
    /// <summary>usercmd.serverTime of the command of a frame of AMilliseconds</summary>
    function CommandTime(AMilliseconds: Integer): Integer;
    /// <summary>The user info of the connect, without protocol, qport and challenge</summary>
    function Userinfo: AnsiString;
    /// <summary>net_qport: tells apart the clients that share an address</summary>
    function QPort: Integer;
  end;

implementation

end.
