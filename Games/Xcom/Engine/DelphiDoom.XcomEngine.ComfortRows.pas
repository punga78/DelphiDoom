{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom engine library - the comforts that OpenXcom does not have  }
{  as rows of the advanced options (issues 209, 210 and 215)                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomEngine.ComfortRows;

{$I DelphiDoom.XcomEngine.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomEngine.Options, DelphiDoom.XcomEngine.ExtraOptions.Intf;

type
  /// <summary>
  ///   IXcomExtraOptions with the comforts that change what the game does: the older copies of the quick save and of
  ///   the autosaves, the undo of the last move in battle and the accuracy on the crosshair. The options are not owned
  /// </summary>
  TXcomComfortRows = class(TInterfacedObject, IXcomExtraOptions)
  strict private
    FOptions: TXcomOptions;
    function IdOf(AIndex: Integer): string;
  public
    /// <summary>The options the rows read and write (not owned)</summary>
    constructor Create(AOptions: TXcomOptions);
    /// <summary>The title of the section, shared with the other settings of the program</summary>
    function Heading: string;
    /// <summary>Three rows: older autosaves, undo of the last move, accuracy on the crosshair</summary>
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
  DelphiDoom.XcomEngine.ComfortOptions;

const
  SNoOptions = 'AOptions';
  SBadRow = 'Xcom: no such comfort option';
  SHeading = 'DELPHIDOOM';
  ROW_COUNT = 3;
  ROW_IDS: array[0..ROW_COUNT - 1] of string = (TXcomComfortOptions.ROTATE_SAVES_ID,
    TXcomComfortOptions.UNDO_MOVE_ID, TXcomComfortOptions.CROSSHAIR_ACCURACY_ID);
  ROW_TITLES: array[0..ROW_COUNT - 1] of string = ('Keep older autosaves', 'Undo last move',
    'Accuracy on crosshair');
  ROW_DESCRIPTIONS: array[0..ROW_COUNT - 1] of string = (
    'The quick save and the autosaves keep the two saves before the last one.',
    'In battle a key takes back the last move, if it showed nothing and nobody reacted.',
    'The aimed shot shows its accuracy for the distance, also without UFO Extender accuracy.');

constructor TXcomComfortRows.Create(AOptions: TXcomOptions);
begin
  inherited Create;
  if not Assigned(AOptions) then
    raise EArgumentNilException.Create(SNoOptions);
  FOptions := AOptions;
end;

function TXcomComfortRows.IdOf(AIndex: Integer): string;
begin
  if (AIndex < 0) or (AIndex >= ROW_COUNT) then
    raise EArgumentOutOfRangeException.Create(SBadRow);
  Result := ROW_IDS[AIndex];
end;

function TXcomComfortRows.Heading: string;
begin
  Result := SHeading;
end;

function TXcomComfortRows.Count: Integer;
begin
  Result := ROW_COUNT;
end;

function TXcomComfortRows.Title(AIndex: Integer): string;
begin
  IdOf(AIndex);
  Result := ROW_TITLES[AIndex];
end;

function TXcomComfortRows.Description(AIndex: Integer): string;
begin
  IdOf(AIndex);
  Result := ROW_DESCRIPTIONS[AIndex];
end;

function TXcomComfortRows.IsOn(AIndex: Integer): Boolean;
var
  LId: string;
begin
  LId := IdOf(AIndex);
  if LId = TXcomComfortOptions.ROTATE_SAVES_ID then
    Result := TXcomComfortOptions.RotateSaves(FOptions)
  else if LId = TXcomComfortOptions.UNDO_MOVE_ID then
    Result := TXcomComfortOptions.UndoMove(FOptions)
  else
    Result := TXcomComfortOptions.CrosshairAccuracy(FOptions);
end;

procedure TXcomComfortRows.SetOn(AIndex: Integer; AValue: Boolean);
begin
  TXcomComfortOptions.SetFlag(FOptions, IdOf(AIndex), AValue);
end;

end.
