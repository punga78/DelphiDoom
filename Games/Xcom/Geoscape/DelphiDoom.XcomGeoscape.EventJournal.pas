{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom geoscape library - the events kept for the summary of the  }
{  geoscape (issue 214)                                                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomGeoscape.EventJournal;

{$I DelphiDoom.XcomGeoscape.inc}

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.XcomGeoscape.Events.Types;

type
  /// <summary>
  ///   The events of the period, which starts when the summary was last read. It is not saved with the game: a loaded
  ///   game starts with an empty one. Past the capacity the oldest events are forgotten
  /// </summary>
  TXcomGeoEventJournal = class
  strict private
    FEntries: TList<TXcomGeoEventEntry>;
    FCapacity: Integer;
  public
    const
      DEFAULT_CAPACITY = 100;
    /// <summary>An empty journal that keeps ACapacity events at most (one at least)</summary>
    constructor Create(ACapacity: Integer = DEFAULT_CAPACITY);
    destructor Destroy; override;
    /// <summary>Keeps an event; a full journal forgets the oldest one</summary>
    procedure Add(const AEntry: TXcomGeoEventEntry);
    /// <summary>The events, the newest first; the journal is empty afterwards</summary>
    function TakeAll: TArray<TXcomGeoEventEntry>;
  end;

implementation

const
  SBadCapacity = 'Xcom: the event journal needs room for one event at least';

constructor TXcomGeoEventJournal.Create(ACapacity: Integer);
begin
  inherited Create;
  if ACapacity < 1 then
    raise EArgumentOutOfRangeException.Create(SBadCapacity);
  FCapacity := ACapacity;
  FEntries := TList<TXcomGeoEventEntry>.Create;
end;

destructor TXcomGeoEventJournal.Destroy;
begin
  FEntries.Free;
  inherited Destroy;
end;

procedure TXcomGeoEventJournal.Add(const AEntry: TXcomGeoEventEntry);
begin
  FEntries.Add(AEntry);
  if FEntries.Count > FCapacity then
    FEntries.Delete(0);
end;

function TXcomGeoEventJournal.TakeAll: TArray<TXcomGeoEventEntry>;
begin
  FEntries.Reverse;
  Result := FEntries.ToArray;
  FEntries.Clear;
end;

end.
