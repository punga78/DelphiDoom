{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom engine library - the setting of the HD pack of sprites in  }
{  true color (issue 217)                                                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomEngine.HdSpriteOptions;

interface

uses
  System.SysUtils, DelphiDoom.XcomEngine.Options, DelphiDoom.XcomEngine.ExtraOptions.Intf;

type
  /// <summary>
  ///   IXcomExtraOptions with the one setting of the HD pack: the sprites of the battle that have a picture in the
  ///   pack are drawn with it when the frame is composed in true color at a whole scale of 2 or more. Off by default,
  ///   kept in options.cfg among the keys OpenXcom does not know. The options are not owned
  /// </summary>
  TXcomHdSpriteOptions = class(TInterfacedObject, IXcomExtraOptions)
  public
    const
      HD_SPRITES_ID = 'hdSprites';
    /// <summary>The options the row reads and writes (not owned)</summary>
    constructor Create(AOptions: TXcomOptions);
    /// <summary>True when the sprites of the HD pack take the place of the original ones</summary>
    class function HdSprites(AOptions: TXcomOptions): Boolean; static;
    /// <summary>The title of the section, shared with the other settings of the program</summary>
    function Heading: string;
    /// <summary>One row</summary>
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
    class procedure CheckRow(AIndex: Integer); static;
  end;

implementation

const
  SNoOptions = 'AOptions';
  SBadRow = 'Xcom: no such HD sprite option';
  SHeading = 'DELPHIDOOM';
  STrue = 'true';
  SFalse = 'false';
  STitle = 'HD sprites (32-bit)';
  SDescription = 'With 32-bit drawing the sprites of the battle that have a picture in the hd folder are drawn with it.';

constructor TXcomHdSpriteOptions.Create(AOptions: TXcomOptions);
begin
  inherited Create;
  if not Assigned(AOptions) then
    raise EArgumentNilException.Create(SNoOptions);
  FOptions := AOptions;
end;

class function TXcomHdSpriteOptions.HdSprites(AOptions: TXcomOptions): Boolean;
var
  LValue: string;
begin
  if not Assigned(AOptions) then
    raise EArgumentNilException.Create(SNoOptions);
  Result := AOptions.UnknownOptions.TryGetValue(HD_SPRITES_ID, LValue) and SameText(LValue, STrue);
end;

class procedure TXcomHdSpriteOptions.CheckRow(AIndex: Integer);
begin
  if AIndex <> 0 then
    raise EArgumentOutOfRangeException.Create(SBadRow);
end;

function TXcomHdSpriteOptions.Heading: string;
begin
  Result := SHeading;
end;

function TXcomHdSpriteOptions.Count: Integer;
begin
  Result := 1;
end;

function TXcomHdSpriteOptions.Title(AIndex: Integer): string;
begin
  CheckRow(AIndex);
  Result := STitle;
end;

function TXcomHdSpriteOptions.Description(AIndex: Integer): string;
begin
  CheckRow(AIndex);
  Result := SDescription;
end;

function TXcomHdSpriteOptions.IsOn(AIndex: Integer): Boolean;
begin
  CheckRow(AIndex);
  Result := HdSprites(FOptions);
end;

procedure TXcomHdSpriteOptions.SetOn(AIndex: Integer; AValue: Boolean);
begin
  CheckRow(AIndex);
  if AValue then
    FOptions.UnknownOptions.AddOrSetValue(HD_SPRITES_ID, STrue)
  else
    FOptions.UnknownOptions.AddOrSetValue(HD_SPRITES_ID, SFalse);
end;

end.
