{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom engine library - the two settings of the smoother drawing  }
{  of the battle: smooth edges of the sprites (issue 207) and smooth walking   }
{  of the units and scrolling of the camera (issue 208)                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomEngine.SmoothingOptions;

interface

uses
  System.SysUtils, DelphiDoom.XcomEngine.Options, DelphiDoom.XcomEngine.ExtraOptions.Intf;

type
  /// <summary>
  ///   IXcomExtraOptions with the two settings that change only how the battle is drawn, both off by default and
  ///   kept in options.cfg among the keys OpenXcom does not know: smooth edges of the sprites and of the tiles (only
  ///   with the 32-bit drawing) and units that walk a pixel at a time between two steps of the battle. The options
  ///   are not owned
  /// </summary>
  TXcomSmoothingOptions = class(TInterfacedObject, IXcomExtraOptions)
  public
    const
      SMOOTH_SPRITES_ID = 'smoothSprites';
      SMOOTH_MOVEMENT_ID = 'smoothMovement';
      SMOOTH_CAMERA_ID = 'smoothCamera';
    /// <summary>The options the rows read and write (not owned)</summary>
    constructor Create(AOptions: TXcomOptions);
    /// <summary>True when the sprites of the battle are enlarged with smooth edges</summary>
    class function SmoothSprites(AOptions: TXcomOptions): Boolean; static;
    /// <summary>True when the walking units are drawn between two steps</summary>
    class function SmoothMovement(AOptions: TXcomOptions): Boolean; static;
    /// <summary>True when the camera scrolls to a unit instead of jumping</summary>
    class function SmoothCamera(AOptions: TXcomOptions): Boolean; static;
    /// <summary>The title of the section, shared with the other settings of the program</summary>
    function Heading: string;
    /// <summary>Three rows: smooth sprites, smooth unit movement, smooth camera</summary>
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
  SBadRow = 'Xcom: no such smoothing option';
  SHeading = 'DELPHIDOOM';
  STrue = 'true';
  SFalse = 'false';
  ROW_COUNT = 3;
  ROW_IDS: array[0..ROW_COUNT - 1] of string = (TXcomSmoothingOptions.SMOOTH_SPRITES_ID,
    TXcomSmoothingOptions.SMOOTH_MOVEMENT_ID, TXcomSmoothingOptions.SMOOTH_CAMERA_ID);
  ROW_TITLES: array[0..ROW_COUNT - 1] of string = ('Smooth sprites (32-bit)', 'Smooth unit movement', 'Smooth camera');
  ROW_DESCRIPTIONS: array[0..ROW_COUNT - 1] of string = (
    'With 32-bit drawing at 2x to 4x the sprites and tiles of the battle are enlarged with smooth edges.',
    'Walking units move a pixel at a time between two steps of the battle. The game itself does not change.',
    'The camera scrolls to a unit it centers on instead of jumping. The game itself does not change.');

constructor TXcomSmoothingOptions.Create(AOptions: TXcomOptions);
begin
  inherited Create;
  if not Assigned(AOptions) then
    raise EArgumentNilException.Create(SNoOptions);
  FOptions := AOptions;
end;

class function TXcomSmoothingOptions.Flag(AOptions: TXcomOptions; const AId: string): Boolean;
var
  LValue: string;
begin
  if not Assigned(AOptions) then
    raise EArgumentNilException.Create(SNoOptions);
  Result := AOptions.UnknownOptions.TryGetValue(AId, LValue) and SameText(LValue, STrue);
end;

class function TXcomSmoothingOptions.SmoothSprites(AOptions: TXcomOptions): Boolean;
begin
  Result := Flag(AOptions, SMOOTH_SPRITES_ID);
end;

class function TXcomSmoothingOptions.SmoothMovement(AOptions: TXcomOptions): Boolean;
begin
  Result := Flag(AOptions, SMOOTH_MOVEMENT_ID);
end;

class function TXcomSmoothingOptions.SmoothCamera(AOptions: TXcomOptions): Boolean;
begin
  Result := Flag(AOptions, SMOOTH_CAMERA_ID);
end;

function TXcomSmoothingOptions.IdOf(AIndex: Integer): string;
begin
  if (AIndex < 0) or (AIndex >= ROW_COUNT) then
    raise EArgumentOutOfRangeException.Create(SBadRow);
  Result := ROW_IDS[AIndex];
end;

function TXcomSmoothingOptions.Heading: string;
begin
  Result := SHeading;
end;

function TXcomSmoothingOptions.Count: Integer;
begin
  Result := ROW_COUNT;
end;

function TXcomSmoothingOptions.Title(AIndex: Integer): string;
begin
  IdOf(AIndex);
  Result := ROW_TITLES[AIndex];
end;

function TXcomSmoothingOptions.Description(AIndex: Integer): string;
begin
  IdOf(AIndex);
  Result := ROW_DESCRIPTIONS[AIndex];
end;

function TXcomSmoothingOptions.IsOn(AIndex: Integer): Boolean;
begin
  Result := Flag(FOptions, IdOf(AIndex));
end;

procedure TXcomSmoothingOptions.SetOn(AIndex: Integer; AValue: Boolean);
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
