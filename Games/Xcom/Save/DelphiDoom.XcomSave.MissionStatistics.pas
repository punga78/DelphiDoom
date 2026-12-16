{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom saved game library - what happened in a mission            }
{  (MissionStatistics) Derived from OpenXcom (the OpenXcom Developers),        }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version; see Games\Xcom\Formats\README.md for the license }
{  of this unit                                                                }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSave.MissionStatistics;

interface

uses
  System.SysUtils, System.Generics.Collections, System.Generics.Defaults, DelphiDoom.Yaml.Types, DelphiDoom.Yaml.Intf, DelphiDoom.XcomMod.NodeReader,
  DelphiDoom.XcomMod.Types, DelphiDoom.XcomSave.NodeWriter, DelphiDoom.XcomSave.GameTime;

type
  /// <summary>The wounds of a mission: the number of wounds and how many soldiers had them (a pair of injuryList)</summary>
  TXcomInjury = record
    Wounds: Integer;
    Soldiers: Integer;
  end;

  /// <summary>
  ///   The record of a mission for the diaries of the soldiers (MissionStatistics). The default values are
  ///   those of the default constructor; the C++ constructor from a node leaves them uninitialized
  /// </summary>
  TXcomMissionStatistics = class
  strict private
    FId: Integer;
    FMarkerName: string;
    FMarkerId: Integer;
    FTime: TXcomGameTime;
    FRegion: string;
    FCountry: string;
    FType: string;
    FUfo: string;
    FSuccess: Boolean;
    FRating: string;
    FScore: Integer;
    FAlienRace: string;
    FDaylight: Integer;
    FInjuryList: TArray<TXcomInjury>;
    FValiantCrux: Boolean;
    FLootValue: Integer;
  public
    /// <summary>Creates a new mission statistics instance.</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>load: the injury list is a map of ints (a bad entry is EYamlBadConversion; a node of another kind keeps the list)</summary>
    procedure Load(const ANode: IYamlNode);
    /// <summary>Saves the mission statistics state to a YAML node.</summary>
    function Save: IYamlNode;
    /// <summary>Gets or sets the id.</summary>
    property Id: Integer read FId write FId;
    /// <summary>Gets or sets the marker name.</summary>
    property MarkerName: string read FMarkerName write FMarkerName;
    /// <summary>Gets or sets the marker id.</summary>
    property MarkerId: Integer read FMarkerId write FMarkerId;
    /// <summary>Gets the time.</summary>
    property Time: TXcomGameTime read FTime;
    /// <summary>Gets or sets the region.</summary>
    property Region: string read FRegion write FRegion;
    /// <summary>Gets or sets the country.</summary>
    property Country: string read FCountry write FCountry;
    /// <summary>Gets or sets the mission type.</summary>
    property MissionType: string read FType write FType;
    /// <summary>Gets or sets the ufo.</summary>
    property Ufo: string read FUfo write FUfo;
    /// <summary>Gets or sets the success flag.</summary>
    property Success: Boolean read FSuccess write FSuccess;
    /// <summary>Gets or sets the rating.</summary>
    property Rating: string read FRating write FRating;
    /// <summary>Gets or sets the score.</summary>
    property Score: Integer read FScore write FScore;
    /// <summary>Gets or sets the alien race.</summary>
    property AlienRace: string read FAlienRace write FAlienRace;
    /// <summary>Gets or sets the daylight.</summary>
    property Daylight: Integer read FDaylight write FDaylight;
    /// <summary>Gets or sets the injury list.</summary>
    property InjuryList: TArray<TXcomInjury> read FInjuryList write FInjuryList;
    /// <summary>Gets or sets the valiant crux flag.</summary>
    property ValiantCrux: Boolean read FValiantCrux write FValiantCrux;
    /// <summary>Gets or sets the loot value.</summary>
    property LootValue: Integer read FLootValue write FLootValue;
    /// <summary>isAlienBase</summary>
    function IsAlienBase: Boolean;
    /// <summary>Returns whether the mission was a base defense.</summary>
    function IsBaseDefense: Boolean;
    /// <summary>Returns whether the mission was against a UFO.</summary>
    function IsUfoMission: Boolean;
    /// <summary>isDarkness: the daylight is above TileEngine::MAX_DARKNESS_TO_SEE_UNITS (9)</summary>
    function IsDarkness: Boolean;
    /// <summary>getDaylightString: STR_NIGHT or STR_DAY</summary>
    function DaylightString: string;
    /// <summary>getLocationString: the region when the country is unknown, otherwise the country</summary>
    function LocationString: string;
  end;

implementation

{ TXcomMissionStatistics }

constructor TXcomMissionStatistics.Create;
begin
  inherited Create;
  FTime := TXcomGameTime.Create(0, 0, 0, 0, 0, 0, 0);
  FRegion := 'STR_REGION_UNKNOWN';
  FCountry := 'STR_UNKNOWN';
  FUfo := 'NO_UFO';
  FAlienRace := 'STR_UNKNOWN';
end;

destructor TXcomMissionStatistics.Destroy;
begin
  FTime.Free;
  inherited Destroy;
end;

procedure TXcomMissionStatistics.Load(const ANode: IYamlNode);
var
  LField: IYamlNode;
  LPairs: TArray<TYamlPair>;
  LIndex: Integer;
  LList: TArray<TXcomInjury>;
begin
  FId := TXcomNodeReader.ReadInteger(ANode, 'id', FId);
  FMarkerName := TXcomNodeReader.ReadString(ANode, 'markerName', FMarkerName);
  FMarkerId := TXcomNodeReader.ReadInteger(ANode, 'markerId', FMarkerId);
  FTime.Load(TXcomNodeReader.Field(ANode, 'time'));
  FRegion := TXcomNodeReader.ReadString(ANode, 'region', FRegion);
  FCountry := TXcomNodeReader.ReadString(ANode, 'country', FCountry);
  FType := TXcomNodeReader.ReadString(ANode, 'type', FType);
  FUfo := TXcomNodeReader.ReadString(ANode, 'ufo', FUfo);
  FSuccess := TXcomNodeReader.ReadBoolean(ANode, 'success', FSuccess);
  FScore := TXcomNodeReader.ReadInteger(ANode, 'score', FScore);
  FRating := TXcomNodeReader.ReadString(ANode, 'rating', FRating);
  FAlienRace := TXcomNodeReader.ReadString(ANode, 'alienRace', FAlienRace);
  FDaylight := TXcomNodeReader.ReadInteger(ANode, 'daylight', FDaylight);
  LField := TXcomNodeReader.Field(ANode, 'injuryList');
  if LField.IsDefined and LField.IsMap then
  begin
    LPairs := LField.Pairs;
    SetLength(LList, Length(LPairs));
    for LIndex := 0 to High(LPairs) do
    begin
      LList[LIndex].Wounds := LPairs[LIndex].Key.AsInteger;
      LList[LIndex].Soldiers := LPairs[LIndex].Value.AsInteger;
    end;
    // std::map<int, int>: ordered by key, the last value of a repeated key wins
    TArray.Sort<TXcomInjury>(LList, TComparer<TXcomInjury>.Construct(
      function(const ALeft, ARight: TXcomInjury): Integer
      begin
        Result := ALeft.Wounds - ARight.Wounds;
      end));
    FInjuryList := LList;
  end;
  FValiantCrux := TXcomNodeReader.ReadBoolean(ANode, 'valiantCrux', FValiantCrux);
  FLootValue := TXcomNodeReader.ReadInteger(ANode, 'lootValue', FLootValue);
end;

function TXcomMissionStatistics.Save: IYamlNode;
var
  LInjuries: IYamlNode;
  LInjury: TXcomInjury;
begin
  Result := TXcomNodeWriter.NewMap;
  TXcomNodeWriter.SetInteger(Result, 'id', FId);
  if FMarkerName <> '' then
  begin
    TXcomNodeWriter.SetString(Result, 'markerName', FMarkerName);
    TXcomNodeWriter.SetInteger(Result, 'markerId', FMarkerId);
  end;
  TXcomNodeWriter.SetNode(Result, 'time', FTime.Save);
  TXcomNodeWriter.SetString(Result, 'region', FRegion);
  TXcomNodeWriter.SetString(Result, 'country', FCountry);
  TXcomNodeWriter.SetString(Result, 'type', FType);
  TXcomNodeWriter.SetString(Result, 'ufo', FUfo);
  TXcomNodeWriter.SetBoolean(Result, 'success', FSuccess);
  TXcomNodeWriter.SetInteger(Result, 'score', FScore);
  TXcomNodeWriter.SetString(Result, 'rating', FRating);
  TXcomNodeWriter.SetString(Result, 'alienRace', FAlienRace);
  TXcomNodeWriter.SetInteger(Result, 'daylight', FDaylight);
  LInjuries := TXcomNodeWriter.NewEmptyMap;
  for LInjury in FInjuryList do
    TXcomNodeWriter.SetInteger(LInjuries, IntToStr(LInjury.Wounds), LInjury.Soldiers);
  TXcomNodeWriter.SetNode(Result, 'injuryList', LInjuries);
  if FValiantCrux then
    TXcomNodeWriter.SetBoolean(Result, 'valiantCrux', True);
  if FLootValue <> 0 then
    TXcomNodeWriter.SetInteger(Result, 'lootValue', FLootValue);
end;

function TXcomMissionStatistics.IsAlienBase: Boolean;
begin
  Result := (Pos('STR_ALIEN_BASE', FType) > 0) or (Pos('STR_ALIEN_COLONY', FType) > 0);
end;

function TXcomMissionStatistics.IsBaseDefense: Boolean;
begin
  Result := FType = 'STR_BASE_DEFENSE';
end;

function TXcomMissionStatistics.IsUfoMission: Boolean;
begin
  Result := FUfo <> 'NO_UFO';
end;

function TXcomMissionStatistics.IsDarkness: Boolean;
begin
  Result := FDaylight > 9;
end;

function TXcomMissionStatistics.DaylightString: string;
begin
  if IsDarkness then
    Result := 'STR_NIGHT'
  else
    Result := 'STR_DAY';
end;

function TXcomMissionStatistics.LocationString: string;
begin
  if FCountry = 'STR_UNKNOWN' then
    Result := FRegion
  else
    Result := FCountry;
end;

end.
