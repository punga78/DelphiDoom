{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - the names of the events of the          }
{  geoscape, for the options and the summary (issue 214)                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomGeoscape.EventTitles;

{$I DelphiDoom.XcomGeoscape.inc}

interface

uses
  DelphiDoom.XcomGeoscape.Events.Types;

type
  /// <summary>The language files of OpenXcom do not know these settings: the names are given as they are shown</summary>
  TXcomGeoEventTitles = class
  public
    /// <summary>The short name of a kind of event</summary>
    class function ShortName(AKind: TXcomGeoEventKind): string; static;
  end;

implementation

const
  SHORT_NAMES: array[TXcomGeoEventKind] of string = ('UFO detected', 'UFO lost', 'Terror site', 'Transfer arrived',
    'Production done', 'Research done', 'Craft on patrol', 'Low fuel', 'Craft supplies', 'Alien base');

class function TXcomGeoEventTitles.ShortName(AKind: TXcomGeoEventKind): string;
begin
  Result := SHORT_NAMES[AKind];
end;

end.
