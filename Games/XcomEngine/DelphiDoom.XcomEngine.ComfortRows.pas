{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom engine library - the comforts that OpenXcom does not have  }
{  as rows of the advanced options (issues 210 and 215)                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomEngine.ComfortRows;

interface

uses
  System.SysUtils, DelphiDoom.XcomEngine.Options, DelphiDoom.XcomEngine.ExtraOptions.Intf;

type
  /// <summary>
  ///   IXcomExtraOptions with the two comforts that change what the game does: the older copies of the quick save
  ///   and of the autosaves, and the undo of the last move in battle. The options are not owned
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
    /// <summary>Two rows: older autosaves and undo of the last move</summary>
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
  SRotateTitle = 'Keep older autosaves';
  SRotateDescription = 'The quick save and the autosaves keep the two saves before the last one.';
  SUndoTitle = 'Undo last move';
  SUndoDescription = 'In battle a key takes back the last move, if it showed nothing and nobody reacted.';

constructor TXcomComfortRows.Create(AOptions: TXcomOptions);
begin
  inherited Create;
  if not Assigned(AOptions) then
    raise EArgumentNilException.Create(SNoOptions);
  FOptions := AOptions;
end;

function TXcomComfortRows.IdOf(AIndex: Integer): string;
begin
  case AIndex of
    0:
      Result := TXcomComfortOptions.ROTATE_SAVES_ID;
    1:
      Result := TXcomComfortOptions.UNDO_MOVE_ID;
  else
    raise EArgumentOutOfRangeException.Create(SBadRow);
  end;
end;

function TXcomComfortRows.Heading: string;
begin
  Result := SHeading;
end;

function TXcomComfortRows.Count: Integer;
begin
  Result := 2;
end;

function TXcomComfortRows.Title(AIndex: Integer): string;
begin
  if IdOf(AIndex) = TXcomComfortOptions.ROTATE_SAVES_ID then
    Result := SRotateTitle
  else
    Result := SUndoTitle;
end;

function TXcomComfortRows.Description(AIndex: Integer): string;
begin
  if IdOf(AIndex) = TXcomComfortOptions.ROTATE_SAVES_ID then
    Result := SRotateDescription
  else
    Result := SUndoDescription;
end;

function TXcomComfortRows.IsOn(AIndex: Integer): Boolean;
begin
  if IdOf(AIndex) = TXcomComfortOptions.ROTATE_SAVES_ID then
    Result := TXcomComfortOptions.RotateSaves(FOptions)
  else
    Result := TXcomComfortOptions.UndoMove(FOptions);
end;

procedure TXcomComfortRows.SetOn(AIndex: Integer; AValue: Boolean);
begin
  TXcomComfortOptions.SetFlag(FOptions, IdOf(AIndex), AValue);
end;

end.
