{******************************************************************************}
{                                                                              }
{  DelphiDoom: TableExport library - the tables read from a DDTABLES text      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.TableExport.DataTables;

{$I DelphiDoom.TableExport.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.TableExport.Types, DelphiDoom.TableExport.Intf;

type
  /// <summary>
  ///   The sprites, the states and the things of a DDTABLES text, as the two sources that the writers
  ///   of TableExport read: a table read from a file can be written as DEH, ACTORDEF, CSV or Pascal.
  ///   The text has no owners of the states (the engine works them out): Owners is always empty. The names
  ///   of the values of the enumerations (the sections NAMES, issue #272 slice 7) are a source of names too
  /// </summary>
  TExportDataTables = class(TInterfacedObject, IExportThingSource, IExportStateSource, IExportSoundSource,
    IExportEnumNames)
  strict private
    FThings: TList<TExportThing>;
    FStates: TList<TExportState>;
    FStateNames: TList<string>;
    FSprites: TList<string>;
    FSounds: TList<TExportSound>;
    FMusic: TList<TExportMusic>;
    FNameCount: Integer;
    FEnumNames: array[TExportEnum] of TArray<string>;
  public
    /// <summary>Empty tables</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>Adds a thing at the end of the table</summary>
    procedure AddThing(const AThing: TExportThing);
    /// <summary>Adds a state and its engine name (empty if it has none) at the end of the table</summary>
    procedure AddState(const AState: TExportState; const AName: string);
    /// <summary>Adds a sprite name at the end of the table</summary>
    procedure AddSprite(const AName: string);
    /// <summary>Adds a sound at the end of the table of the sounds</summary>
    procedure AddSound(const ASound: TExportSound);
    /// <summary>Adds a song at the end of the table of the songs</summary>
    procedure AddMusic(const AMusic: TExportMusic);
    /// <summary>The number of the sounds</summary>
    function SoundCount: Integer;
    /// <summary>A sound; EArgumentOutOfRangeException out of the table</summary>
    function Sound(AIndex: Integer): TExportSound;
    /// <summary>The number of the songs</summary>
    function MusicCount: Integer;
    /// <summary>A song; EArgumentOutOfRangeException out of the table</summary>
    function Music(AIndex: Integer): TExportMusic;
    /// <summary>Sets how many states have an engine name</summary>
    procedure SetNameCount(ACount: Integer);
    /// <summary>The number of the things</summary>
    function Count: Integer;
    /// <summary>A thing; EArgumentOutOfRangeException out of the table</summary>
    function Get(AIndex: Integer): TExportThing;
    /// <summary>The number of the states</summary>
    function StateCount: Integer;
    /// <summary>A state; EArgumentOutOfRangeException out of the table</summary>
    function GetState(AIndex: Integer): TExportState;
    /// <summary>How many states have an engine name</summary>
    function NameCount: Integer;
    /// <summary>The engine name of a state; empty past NameCount</summary>
    function StateName(AIndex: Integer): string;
    /// <summary>Always empty: the text does not keep the owners</summary>
    function Owners(AIndex: Integer): TArray<Integer>;
    /// <summary>The number of the sprites</summary>
    function SpriteCount: Integer;
    /// <summary>The four characters of a sprite</summary>
    function SpriteName(AIndex: Integer): string;
    /// <summary>The source of the states counts and gives the states, not the things</summary>
    function IExportStateSource.Count = StateCount;
    /// <summary>The state of the source of the states</summary>
    function IExportStateSource.Get = GetState;
    /// <summary>Sets the names of the values of an enumeration (a section NAMES of the text)</summary>
    procedure SetEnumNames(AKind: TExportEnum; const ANames: TArray<string>);
    /// <summary>How many names the text has for an enumeration: 0 without its section NAMES</summary>
    function EnumCount(AKind: TExportEnum): Integer;
    /// <summary>The name of a value of an enumeration; EArgumentOutOfRangeException out of the names</summary>
    function EnumName(AKind: TExportEnum; AOrdinal: Integer): string;
    /// <summary>The names count the values of an enumeration, not the things</summary>
    function IExportEnumNames.Count = EnumCount;
    /// <summary>The name of a value of an enumeration</summary>
    function IExportEnumNames.Name = EnumName;
  end;

implementation

uses
  System.SysUtils;

const
  SDataTablesEnumName = 'the enumeration has no name for the value %d';

{ TExportDataTables }

constructor TExportDataTables.Create;
begin
  inherited Create;
  FThings := TList<TExportThing>.Create;
  FStates := TList<TExportState>.Create;
  FStateNames := TList<string>.Create;
  FSprites := TList<string>.Create;
  FSounds := TList<TExportSound>.Create;
  FMusic := TList<TExportMusic>.Create;
end;

destructor TExportDataTables.Destroy;
begin
  FMusic.Free;
  FSounds.Free;
  FSprites.Free;
  FStateNames.Free;
  FStates.Free;
  FThings.Free;
  inherited Destroy;
end;

procedure TExportDataTables.AddThing(const AThing: TExportThing);
begin
  FThings.Add(AThing);
end;

procedure TExportDataTables.AddState(const AState: TExportState; const AName: string);
begin
  FStates.Add(AState);
  FStateNames.Add(AName);
end;

procedure TExportDataTables.AddSprite(const AName: string);
begin
  FSprites.Add(AName);
end;

procedure TExportDataTables.AddSound(const ASound: TExportSound);
begin
  FSounds.Add(ASound);
end;

procedure TExportDataTables.AddMusic(const AMusic: TExportMusic);
begin
  FMusic.Add(AMusic);
end;

function TExportDataTables.SoundCount: Integer;
begin
  Result := FSounds.Count;
end;

function TExportDataTables.Sound(AIndex: Integer): TExportSound;
begin
  Result := FSounds[AIndex];
end;

function TExportDataTables.MusicCount: Integer;
begin
  Result := FMusic.Count;
end;

function TExportDataTables.Music(AIndex: Integer): TExportMusic;
begin
  Result := FMusic[AIndex];
end;

procedure TExportDataTables.SetNameCount(ACount: Integer);
begin
  FNameCount := ACount;
end;

function TExportDataTables.Count: Integer;
begin
  Result := FThings.Count;
end;

function TExportDataTables.Get(AIndex: Integer): TExportThing;
begin
  Result := FThings[AIndex];
end;

function TExportDataTables.StateCount: Integer;
begin
  Result := FStates.Count;
end;

function TExportDataTables.GetState(AIndex: Integer): TExportState;
begin
  Result := FStates[AIndex];
end;

function TExportDataTables.NameCount: Integer;
begin
  Result := FNameCount;
end;

function TExportDataTables.StateName(AIndex: Integer): string;
begin
  if (AIndex < 0) or (AIndex >= FNameCount) or (AIndex >= FStateNames.Count) then
    Result := ''
  else
    Result := FStateNames[AIndex];
end;

function TExportDataTables.Owners(AIndex: Integer): TArray<Integer>;
begin
  Result := nil;
end;

function TExportDataTables.SpriteCount: Integer;
begin
  Result := FSprites.Count;
end;

function TExportDataTables.SpriteName(AIndex: Integer): string;
begin
  Result := FSprites[AIndex];
end;

procedure TExportDataTables.SetEnumNames(AKind: TExportEnum; const ANames: TArray<string>);
begin
  FEnumNames[AKind] := Copy(ANames);
end;

function TExportDataTables.EnumCount(AKind: TExportEnum): Integer;
begin
  Result := Length(FEnumNames[AKind]);
end;

function TExportDataTables.EnumName(AKind: TExportEnum; AOrdinal: Integer): string;
begin
  if (AOrdinal < 0) or (AOrdinal >= Length(FEnumNames[AKind])) then
    raise EArgumentOutOfRangeException.CreateFmt(SDataTablesEnumName, [AOrdinal]);
  Result := FEnumNames[AKind][AOrdinal];
end;

end.
