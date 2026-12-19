{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - the choices of the player about the     }
{  events of the geoscape (issue 214)                                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomGeoscape.EventPolicy;

{$I DelphiDoom.XcomGeoscape.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomEngine.Options, DelphiDoom.XcomGeoscape.Events.Types,
  DelphiDoom.XcomGeoscape.Events.Intf, DelphiDoom.XcomGeoscape.EventJournal;

type
  /// <summary>IXcomGeoEventPolicy read from the options at every event, so that a change takes effect at once</summary>
  TXcomGeoEventPolicy = class(TInterfacedObject, IXcomGeoEventPolicy)
  strict private
    FOptions: TXcomOptions;
    FJournal: TXcomGeoEventJournal;
  public
    /// <summary>A policy with an empty journal</summary>
    /// <param name="AOptions">The options of the game (not owned)</param>
    constructor Create(AOptions: TXcomOptions);
    destructor Destroy; override;
    /// <summary>IXcomGeoEventPolicy.Stops: true unless the options leave the time running</summary>
    function Stops(AKind: TXcomGeoEventKind): Boolean;
    /// <summary>IXcomGeoEventPolicy.Notice: kept only with the summary on</summary>
    procedure Notice(AKind: TXcomGeoEventKind; const AStamp, ADetail: string);
    /// <summary>IXcomGeoEventPolicy.IsSummaryKey</summary>
    function IsSummaryKey(AKey: Integer): Boolean;
    /// <summary>IXcomGeoEventPolicy.TakeSummary: the journal is empty afterwards</summary>
    function TakeSummary: TArray<TXcomGeoEventEntry>;
  end;

implementation

uses
  DelphiDoom.XcomGeoscape.EventOptions;

const
  SNoOptions = 'AOptions';

constructor TXcomGeoEventPolicy.Create(AOptions: TXcomOptions);
begin
  inherited Create;
  if not Assigned(AOptions) then
    raise EArgumentNilException.Create(SNoOptions);
  FOptions := AOptions;
  FJournal := TXcomGeoEventJournal.Create;
end;

destructor TXcomGeoEventPolicy.Destroy;
begin
  FJournal.Free;
  inherited Destroy;
end;

function TXcomGeoEventPolicy.Stops(AKind: TXcomGeoEventKind): Boolean;
begin
  Result := not TXcomGeoEventOptions.RunsOn(FOptions, AKind);
end;

procedure TXcomGeoEventPolicy.Notice(AKind: TXcomGeoEventKind; const AStamp, ADetail: string);
var
  LEntry: TXcomGeoEventEntry;
begin
  if not TXcomGeoEventOptions.Summary(FOptions) then
    Exit;
  LEntry.Stamp := AStamp;
  LEntry.Kind := AKind;
  LEntry.Detail := ADetail;
  FJournal.Add(LEntry);
end;

function TXcomGeoEventPolicy.IsSummaryKey(AKey: Integer): Boolean;
begin
  Result := TXcomGeoEventOptions.Summary(FOptions) and (AKey = TXcomGeoEventOptions.SummaryKey(FOptions));
end;

function TXcomGeoEventPolicy.TakeSummary: TArray<TXcomGeoEventEntry>;
begin
  Result := FJournal.TakeAll;
end;

end.
