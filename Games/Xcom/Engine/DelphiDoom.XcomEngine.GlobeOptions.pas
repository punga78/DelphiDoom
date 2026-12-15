{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom engine library - the settings of the finish of the globe   }
{  of the geoscape in true color: atmosphere, clouds, lights of the cities     }
{  (issue 212)                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomEngine.GlobeOptions;

interface

uses
  System.SysUtils, DelphiDoom.XcomEngine.Options, DelphiDoom.XcomEngine.ExtraOptions.Intf;

type
  /// <summary>
  ///   IXcomExtraOptions with the three settings of the finish of the globe. They change only how the globe is drawn
  ///   in true color (the game picture, the time, the random numbers and the saved games do not change), all are off
  ///   by default and kept in options.cfg among the keys OpenXcom does not know. The options are not owned
  /// </summary>
  TXcomGlobeOptions = class(TInterfacedObject, IXcomExtraOptions)
  public
    const
      ATMOSPHERE_ID = 'globeAtmosphere';
      CLOUDS_ID = 'globeClouds';
      CITY_LIGHTS_ID = 'globeCityLights';
    /// <summary>The options the rows read and write (not owned)</summary>
    constructor Create(AOptions: TXcomOptions);
    /// <summary>True when a glow of air lies around the globe and on its edge</summary>
    class function Atmosphere(AOptions: TXcomOptions): Boolean; static;
    /// <summary>True when clouds drift over the globe</summary>
    class function Clouds(AOptions: TXcomOptions): Boolean; static;
    /// <summary>True when the cities shine on the night side</summary>
    class function CityLights(AOptions: TXcomOptions): Boolean; static;
    /// <summary>True when at least one of the three is on</summary>
    class function Any(AOptions: TXcomOptions): Boolean; static;
    /// <summary>The title of the section, shared with the other settings of the program</summary>
    function Heading: string;
    /// <summary>Three rows, in the order of the constants</summary>
    function Count: Integer;
    /// <summary>The text of the row</summary>
    function Title(AIndex: Integer): string;
    /// <summary>The text of the tooltip of the row</summary>
    function Description(AIndex: Integer): string;
    /// <summary>What the options say</summary>
    function IsOn(AIndex: Integer): Boolean;
    /// <summary>Changes the setting in the options</summary>
    procedure SetOn(AIndex: Integer; AValue: Boolean);
  strict private
    FOptions: TXcomOptions;
    class function Flag(AOptions: TXcomOptions; const AId: string): Boolean; static;
    function IdOf(AIndex: Integer): string;
  end;

implementation

const
  SNoOptions = 'AOptions';
  SBadRow = 'Xcom: no such globe option';
  SHeading = 'DELPHIDOOM';
  STrue = 'true';
  SFalse = 'false';
  ROW_COUNT = 3;
  ROW_IDS: array[0..ROW_COUNT - 1] of string = (TXcomGlobeOptions.ATMOSPHERE_ID, TXcomGlobeOptions.CLOUDS_ID,
    TXcomGlobeOptions.CITY_LIGHTS_ID);
  ROW_TITLES: array[0..ROW_COUNT - 1] of string = ('Globe atmosphere (32-bit)', 'Globe clouds (32-bit)',
    'City lights (32-bit)');
  ROW_DESCRIPTIONS: array[0..ROW_COUNT - 1] of string = (
    'With 32-bit drawing a blue glow of air lies around the globe of the geoscape and on its edge.',
    'With 32-bit drawing clouds drift over the globe of the geoscape.',
    'With 32-bit drawing the cities of the geoscape shine on the night side of the globe.');

constructor TXcomGlobeOptions.Create(AOptions: TXcomOptions);
begin
  inherited Create;
  if not Assigned(AOptions) then
    raise EArgumentNilException.Create(SNoOptions);
  FOptions := AOptions;
end;

class function TXcomGlobeOptions.Flag(AOptions: TXcomOptions; const AId: string): Boolean;
var
  LValue: string;
begin
  if not Assigned(AOptions) then
    raise EArgumentNilException.Create(SNoOptions);
  Result := AOptions.UnknownOptions.TryGetValue(AId, LValue) and SameText(LValue, STrue);
end;

class function TXcomGlobeOptions.Atmosphere(AOptions: TXcomOptions): Boolean;
begin
  Result := Flag(AOptions, ATMOSPHERE_ID);
end;

class function TXcomGlobeOptions.Clouds(AOptions: TXcomOptions): Boolean;
begin
  Result := Flag(AOptions, CLOUDS_ID);
end;

class function TXcomGlobeOptions.CityLights(AOptions: TXcomOptions): Boolean;
begin
  Result := Flag(AOptions, CITY_LIGHTS_ID);
end;

class function TXcomGlobeOptions.Any(AOptions: TXcomOptions): Boolean;
begin
  Result := Atmosphere(AOptions) or Clouds(AOptions) or CityLights(AOptions);
end;

function TXcomGlobeOptions.IdOf(AIndex: Integer): string;
begin
  if (AIndex < 0) or (AIndex >= ROW_COUNT) then
    raise EArgumentOutOfRangeException.Create(SBadRow);
  Result := ROW_IDS[AIndex];
end;

function TXcomGlobeOptions.Heading: string;
begin
  Result := SHeading;
end;

function TXcomGlobeOptions.Count: Integer;
begin
  Result := ROW_COUNT;
end;

function TXcomGlobeOptions.Title(AIndex: Integer): string;
begin
  IdOf(AIndex);
  Result := ROW_TITLES[AIndex];
end;

function TXcomGlobeOptions.Description(AIndex: Integer): string;
begin
  IdOf(AIndex);
  Result := ROW_DESCRIPTIONS[AIndex];
end;

function TXcomGlobeOptions.IsOn(AIndex: Integer): Boolean;
begin
  Result := Flag(FOptions, IdOf(AIndex));
end;

procedure TXcomGlobeOptions.SetOn(AIndex: Integer; AValue: Boolean);
var
  LId: string;
begin
  LId := IdOf(AIndex);
  if AValue then
    FOptions.UnknownOptions.AddOrSetValue(LId, STrue)
  else
    FOptions.UnknownOptions.AddOrSetValue(LId, SFalse);
end;

end.
