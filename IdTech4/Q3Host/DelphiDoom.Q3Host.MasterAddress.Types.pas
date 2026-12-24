{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - how a master with an address of any    }
{  family is resolved and reached                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.MasterAddress.Types;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  DelphiDoom.Net.Q3.AddressEx.Types;

type
  /// <summary>The address of the name of a master (the resolver of the program); False when it has none</summary>
  TQ3MasterAddressResolve = reference to function(const AName: AnsiString;
    out AAddress: TQ3NetAddressEx): Boolean;

  /// <summary>
  ///   Sends AText out of band to the master at AAddress (NET_OutOfBandPrint); False when nothing left (no socket or
  ///   no route for that family)
  /// </summary>
  TQ3MasterAddressSend = reference to function(const AAddress: TQ3NetAddressEx; const AText: AnsiString): Boolean;

implementation

end.
