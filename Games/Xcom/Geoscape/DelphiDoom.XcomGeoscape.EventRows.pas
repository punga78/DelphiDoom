{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - the settings of the events of the       }
{  geoscape as rows of the advanced options (issue 214)                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomGeoscape.EventRows;

{$I DelphiDoom.XcomGeoscape.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomEngine.Options, DelphiDoom.XcomEngine.ExtraOptions.Intf,
  DelphiDoom.XcomGeoscape.Events.Types;

type
  /// <summary>
  ///   IXcomExtraOptions with one row for every kind of event that can leave the time running, and one for the
  ///   summary. All are off by default. The options are not owned
  /// </summary>
  TXcomGeoEventRows = class(TInterfacedObject, IXcomExtraOptions)
  strict private
    FOptions: TXcomOptions;
    function IdOf(AIndex: Integer): string;
    class function IsSummaryRow(AIndex: Integer): Boolean; static;
  public
    /// <summary>The options the rows read and write (not owned)</summary>
    constructor Create(AOptions: TXcomOptions);
    /// <summary>The title of the section, shared with the other settings of the program</summary>
    function Heading: string;
    /// <summary>One row for every TXcomGeoEventKind, then the summary</summary>
    function Count: Integer;
    /// <summary>The text of the row</summary>
    function Title(AIndex: Integer): string;
    /// <summary>The text of the tooltip of the row</summary>
    function Description(AIndex: Integer): string;
    /// <summary>What the options say</summary>
    function IsOn(AIndex: Integer): Boolean;
    /// <summary>Changes the setting in the options</summary>
    procedure SetOn(AIndex: Integer; AValue: Boolean);
  end;

implementation

uses
  DelphiDoom.XcomGeoscape.EventOptions, DelphiDoom.XcomGeoscape.EventTitles;

const
  SNoOptions = 'AOptions';
  SBadRow = 'Xcom: no such geoscape event option';
  SHeading = 'DELPHIDOOM';
  SRunOnTitle = 'No pause: %s';
  SRunOnDescription = 'This event of the geoscape does not open its window and the time goes on.';
  SSummaryTitle = 'Event summary';
  SSummaryDescription = 'In the geoscape the E key lists the events since the last time it was read.';

constructor TXcomGeoEventRows.Create(AOptions: TXcomOptions);
begin
  inherited Create;
  if not Assigned(AOptions) then
    raise EArgumentNilException.Create(SNoOptions);
  FOptions := AOptions;
end;

class function TXcomGeoEventRows.IsSummaryRow(AIndex: Integer): Boolean;
begin
  Result := AIndex = Ord(High(TXcomGeoEventKind)) + 1;
end;

function TXcomGeoEventRows.IdOf(AIndex: Integer): string;
begin
  if (AIndex < 0) or (AIndex >= Count) then
    raise EArgumentOutOfRangeException.Create(SBadRow);
  if IsSummaryRow(AIndex) then
    Result := TXcomGeoEventOptions.SUMMARY_ID
  else
    Result := TXcomGeoEventOptions.RunOnId(TXcomGeoEventKind(AIndex));
end;

function TXcomGeoEventRows.Heading: string;
begin
  Result := SHeading;
end;

function TXcomGeoEventRows.Count: Integer;
begin
  Result := Ord(High(TXcomGeoEventKind)) + 2;
end;

function TXcomGeoEventRows.Title(AIndex: Integer): string;
begin
  IdOf(AIndex);
  if IsSummaryRow(AIndex) then
    Result := SSummaryTitle
  else
    Result := Format(SRunOnTitle, [TXcomGeoEventTitles.ShortName(TXcomGeoEventKind(AIndex))]);
end;

function TXcomGeoEventRows.Description(AIndex: Integer): string;
begin
  IdOf(AIndex);
  if IsSummaryRow(AIndex) then
    Result := SSummaryDescription
  else
    Result := SRunOnDescription;
end;

function TXcomGeoEventRows.IsOn(AIndex: Integer): Boolean;
begin
  Result := TXcomGeoEventOptions.Flag(FOptions, IdOf(AIndex));
end;

procedure TXcomGeoEventRows.SetOn(AIndex: Integer; AValue: Boolean);
begin
  TXcomGeoEventOptions.SetFlag(FOptions, IdOf(AIndex), AValue);
end;

end.
