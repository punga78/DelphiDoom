{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom engine library - the settings of the light of the battle   }
{  in true color: smooth light, glows, soft shadows, colors of the vapor       }
{  (issue 211)                                                                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomEngine.LightingOptions;

interface

uses
  System.SysUtils, DelphiDoom.XcomEngine.Options, DelphiDoom.XcomEngine.ExtraOptions.Intf;

type
  /// <summary>
  ///   IXcomExtraOptions with the four settings of the light of the battle. They change only how the battle is drawn
  ///   in true color, all are off by default and kept in options.cfg among the keys OpenXcom does not know. The
  ///   options are not owned
  /// </summary>
  TXcomLightingOptions = class(TInterfacedObject, IXcomExtraOptions)
  public
    const
      SMOOTH_LIGHT_ID = 'smoothLight';
      GLOWS_ID = 'battleGlows';
      SOFT_SHADOWS_ID = 'softShadows';
      VAPOR_COLORS_ID = 'vaporColors';
    /// <summary>The options the rows read and write (not owned)</summary>
    constructor Create(AOptions: TXcomOptions);
    /// <summary>True when the light changes pixel by pixel between the tiles</summary>
    class function SmoothLight(AOptions: TXcomOptions): Boolean; static;
    /// <summary>True when fire, plasma and explosions glow</summary>
    class function Glows(AOptions: TXcomOptions): Boolean; static;
    /// <summary>True when the shadows of the units are darker with soft edges</summary>
    class function SoftShadows(AOptions: TXcomOptions): Boolean; static;
    /// <summary>True when the vapor is mixed in colors and not through the palette</summary>
    class function VaporColors(AOptions: TXcomOptions): Boolean; static;
    /// <summary>The title of the section, shared with the other settings of the program</summary>
    function Heading: string;
    /// <summary>Four rows, in the order of the constants</summary>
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
  SBadRow = 'Xcom: no such lighting option';
  SHeading = 'DELPHIDOOM';
  STrue = 'true';
  SFalse = 'false';
  ROW_COUNT = 4;
  ROW_IDS: array[0..ROW_COUNT - 1] of string = (TXcomLightingOptions.SMOOTH_LIGHT_ID, TXcomLightingOptions.GLOWS_ID,
    TXcomLightingOptions.SOFT_SHADOWS_ID, TXcomLightingOptions.VAPOR_COLORS_ID);
  ROW_TITLES: array[0..ROW_COUNT - 1] of string = ('Smooth light (32-bit)', 'Glows (32-bit)',
    'Soft shadows (32-bit)', 'Vapor colors (32-bit)');
  ROW_DESCRIPTIONS: array[0..ROW_COUNT - 1] of string = (
    'With 32-bit drawing the light of the battle changes pixel by pixel between the tiles.',
    'With 32-bit drawing fire, plasma and explosions light up what is around them.',
    'With 32-bit drawing the shadows of the units are darker and have soft edges.',
    'With 32-bit drawing the vapor under water is mixed in colors, not through the palette.');

constructor TXcomLightingOptions.Create(AOptions: TXcomOptions);
begin
  inherited Create;
  if not Assigned(AOptions) then
    raise EArgumentNilException.Create(SNoOptions);
  FOptions := AOptions;
end;

class function TXcomLightingOptions.Flag(AOptions: TXcomOptions; const AId: string): Boolean;
var
  LValue: string;
begin
  if not Assigned(AOptions) then
    raise EArgumentNilException.Create(SNoOptions);
  Result := AOptions.UnknownOptions.TryGetValue(AId, LValue) and SameText(LValue, STrue);
end;

class function TXcomLightingOptions.SmoothLight(AOptions: TXcomOptions): Boolean;
begin
  Result := Flag(AOptions, SMOOTH_LIGHT_ID);
end;

class function TXcomLightingOptions.Glows(AOptions: TXcomOptions): Boolean;
begin
  Result := Flag(AOptions, GLOWS_ID);
end;

class function TXcomLightingOptions.SoftShadows(AOptions: TXcomOptions): Boolean;
begin
  Result := Flag(AOptions, SOFT_SHADOWS_ID);
end;

class function TXcomLightingOptions.VaporColors(AOptions: TXcomOptions): Boolean;
begin
  Result := Flag(AOptions, VAPOR_COLORS_ID);
end;

function TXcomLightingOptions.IdOf(AIndex: Integer): string;
begin
  if (AIndex < 0) or (AIndex >= ROW_COUNT) then
    raise EArgumentOutOfRangeException.Create(SBadRow);
  Result := ROW_IDS[AIndex];
end;

function TXcomLightingOptions.Heading: string;
begin
  Result := SHeading;
end;

function TXcomLightingOptions.Count: Integer;
begin
  Result := ROW_COUNT;
end;

function TXcomLightingOptions.Title(AIndex: Integer): string;
begin
  IdOf(AIndex);
  Result := ROW_TITLES[AIndex];
end;

function TXcomLightingOptions.Description(AIndex: Integer): string;
begin
  IdOf(AIndex);
  Result := ROW_DESCRIPTIONS[AIndex];
end;

function TXcomLightingOptions.IsOn(AIndex: Integer): Boolean;
begin
  Result := Flag(FOptions, IdOf(AIndex));
end;

procedure TXcomLightingOptions.SetOn(AIndex: Integer; AValue: Boolean);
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
