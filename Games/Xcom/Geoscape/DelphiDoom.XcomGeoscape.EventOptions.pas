{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - the settings of the events of the       }
{  geoscape in options.cfg (issue 214)                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomGeoscape.EventOptions;

{$I DelphiDoom.XcomGeoscape.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomEngine.Options, DelphiDoom.XcomGeoscape.Events.Types;

type
  /// <summary>
  ///   Keys of the section "options" of options.cfg that OpenXcom does not know, kept among the unknown ones like
  ///   the ones of TXcomComfortOptions. All are off by default, which is what OpenXcom does: every event stops the
  ///   time and there is no summary. Reading writes nothing
  /// </summary>
  TXcomGeoEventOptions = class
  public
    const
      SUMMARY_ID = 'geoEventSummary';
      SUMMARY_KEY_ID = 'keyGeoEventSummary';
      /// <summary>"e": no key of the geoscape uses it</summary>
      DEFAULT_SUMMARY_KEY = 101;
    /// <summary>The key of options.cfg that lets the time go on for this kind of event</summary>
    class function RunOnId(AKind: TXcomGeoEventKind): string; static;
    /// <summary>True when the event does not stop the time</summary>
    class function RunsOn(AOptions: TXcomOptions; AKind: TXcomGeoEventKind): Boolean; static;
    /// <summary>True when the events are kept for the summary</summary>
    class function Summary(AOptions: TXcomOptions): Boolean; static;
    /// <summary>The key that opens the summary</summary>
    class function SummaryKey(AOptions: TXcomOptions): Integer; static;
    /// <summary>Writes one of the yes/no settings</summary>
    class procedure SetFlag(AOptions: TXcomOptions; const AId: string; AValue: Boolean); static;
    /// <summary>True when the yes/no setting is on</summary>
    class function Flag(AOptions: TXcomOptions; const AId: string): Boolean; static;
  end;

implementation

const
  SNoOptions = 'AOptions';
  STrue = 'true';
  SFalse = 'false';
  RUN_ON_IDS: array[TXcomGeoEventKind] of string = ('geoRunOnUfoDetected', 'geoRunOnUfoLost',
    'geoRunOnMissionDetected', 'geoRunOnItemsArriving', 'geoRunOnProduction', 'geoRunOnResearch',
    'geoRunOnCraftPatrol', 'geoRunOnLowFuel', 'geoRunOnCraftShortage', 'geoRunOnAlienBase');

class function TXcomGeoEventOptions.RunOnId(AKind: TXcomGeoEventKind): string;
begin
  Result := RUN_ON_IDS[AKind];
end;

class function TXcomGeoEventOptions.Flag(AOptions: TXcomOptions; const AId: string): Boolean;
var
  LValue: string;
begin
  if not Assigned(AOptions) then
    raise EArgumentNilException.Create(SNoOptions);
  Result := AOptions.UnknownOptions.TryGetValue(AId, LValue) and SameText(LValue, STrue);
end;

class procedure TXcomGeoEventOptions.SetFlag(AOptions: TXcomOptions; const AId: string; AValue: Boolean);
begin
  if not Assigned(AOptions) then
    raise EArgumentNilException.Create(SNoOptions);
  if AValue then
    AOptions.UnknownOptions.AddOrSetValue(AId, STrue)
  else
    AOptions.UnknownOptions.AddOrSetValue(AId, SFalse);
end;

class function TXcomGeoEventOptions.RunsOn(AOptions: TXcomOptions; AKind: TXcomGeoEventKind): Boolean;
begin
  Result := Flag(AOptions, RunOnId(AKind));
end;

class function TXcomGeoEventOptions.Summary(AOptions: TXcomOptions): Boolean;
begin
  Result := Flag(AOptions, SUMMARY_ID);
end;

class function TXcomGeoEventOptions.SummaryKey(AOptions: TXcomOptions): Integer;
var
  LValue: string;
begin
  if not Assigned(AOptions) then
    raise EArgumentNilException.Create(SNoOptions);
  if AOptions.UnknownOptions.TryGetValue(SUMMARY_KEY_ID, LValue) then
    Result := StrToIntDef(LValue, DEFAULT_SUMMARY_KEY)
  else
    Result := DEFAULT_SUMMARY_KEY;
end;

end.
