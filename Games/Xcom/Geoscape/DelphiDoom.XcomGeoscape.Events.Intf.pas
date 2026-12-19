{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - what the popups ask about an event of   }
{  the geoscape, and where the summary comes from (issue 214)                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomGeoscape.Events.Intf;

{$I DelphiDoom.XcomGeoscape.inc}

interface

uses
  DelphiDoom.XcomEngine.State, DelphiDoom.XcomGeoscape.Events.Types;

type
  /// <summary>
  ///   What the player chose about the events. The popups without a policy stop the time for every event, as
  ///   OpenXcom does
  /// </summary>
  IXcomGeoEventPolicy = interface
    ['{3C71D9A4-5E20-4B86-9F13-214000000001}']
    /// <summary>True when the event opens its popup (and stops the time)</summary>
    function Stops(AKind: TXcomGeoEventKind): Boolean;
    /// <summary>An event happened: it is kept for the summary when the summary is on</summary>
    procedure Notice(AKind: TXcomGeoEventKind; const AStamp, ADetail: string);
    /// <summary>True when the summary is on and this is its key</summary>
    function IsSummaryKey(AKey: Integer): Boolean;
    /// <summary>The events noticed since the last call, the newest first</summary>
    function TakeSummary: TArray<TXcomGeoEventEntry>;
  end;

  /// <summary>Gives the screen of the summary to the geoscape that has a key to handle</summary>
  // stile-ok: S05 le due interfacce degli eventi stanno insieme
  IXcomGeoSummarySource = interface
    ['{3C71D9A4-5E20-4B86-9F13-214000000002}']
    /// <summary>The screen to show for this key (the caller owns it), or nil when the key is not the one of the summary</summary>
    function SummaryFor(AKey: Integer): TXcomState;
  end;

implementation

end.
