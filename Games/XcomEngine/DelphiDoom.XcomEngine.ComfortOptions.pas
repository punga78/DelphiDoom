{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom engine library - the settings of the comforts that         }
{  OpenXcom does not have (older autosaves, undo of the last move, the keys),  }
{  issues 210, 213 and 215                                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomEngine.ComfortOptions;

interface

uses
  System.SysUtils, DelphiDoom.XcomEngine.Options;

type
  /// <summary>
  ///   The keys of the section "options" of options.cfg that OpenXcom does not know: the options keep them among the
  ///   unknown ones and write them back, so an options file that never names them stays as OpenXcom writes it.
  ///   The yes/no settings are off by default; the keys have a default and can be changed by hand (an SDL 1.2 key code)
  /// </summary>
  TXcomComfortOptions = class
  public
    const
      ROTATE_SAVES_ID = 'rotateSaves';
      UNDO_MOVE_ID = 'undoLastMove';
      CROSSHAIR_ACCURACY_ID = 'crosshairAccuracy';
      NEXT_UNMOVED_KEY_ID = 'keyBattleNextUnmoved';
      UNDO_MOVE_KEY_ID = 'keyBattleUndoMove';
      QUEUE_PRODUCTION_KEY_ID = 'keyBasescapeQueueProduction';
      TRANSFER_FILTER_KEY_ID = 'keyBasescapeTransferFilter';
      /// <summary>"n": no action of the battlescape uses it</summary>
      DEFAULT_NEXT_UNMOVED_KEY = 110;
      /// <summary>"u": no action of the battlescape uses it</summary>
      DEFAULT_UNDO_MOVE_KEY = 117;
      /// <summary>"q": the screen of a new production has no other letter key</summary>
      DEFAULT_QUEUE_PRODUCTION_KEY = 113;
      /// <summary>"f": the screen of the transfers has no other letter key</summary>
      DEFAULT_TRANSFER_FILTER_KEY = 102;
    /// <summary>True when the older copies of the automatic saves are kept</summary>
    class function RotateSaves(AOptions: TXcomOptions): Boolean; static;
    /// <summary>True when the last move can be taken back</summary>
    class function UndoMove(AOptions: TXcomOptions): Boolean; static;
    /// <summary>True when the crosshair shows the accuracy also without the UFO extender accuracy</summary>
    class function CrosshairAccuracy(AOptions: TXcomOptions): Boolean; static;
    /// <summary>The key of the next unit not moved</summary>
    class function NextUnmovedKey(AOptions: TXcomOptions): Integer; static;
    /// <summary>The key of the undo of the last move</summary>
    class function UndoMoveKey(AOptions: TXcomOptions): Integer; static;
    /// <summary>The key that puts a production in the queue of the base</summary>
    class function QueueProductionKey(AOptions: TXcomOptions): Integer; static;
    /// <summary>The key that changes the filter of the transfers</summary>
    class function TransferFilterKey(AOptions: TXcomOptions): Integer; static;
    /// <summary>Writes one of the yes/no settings</summary>
    class procedure SetFlag(AOptions: TXcomOptions; const AId: string; AValue: Boolean); static;
  strict private
    class function Flag(AOptions: TXcomOptions; const AId: string): Boolean; static;
    class function Key(AOptions: TXcomOptions; const AId: string; ADefault: Integer): Integer; static;
  end;

implementation

const
  SNoOptions = 'AOptions';
  STrue = 'true';
  SFalse = 'false';

class function TXcomComfortOptions.Flag(AOptions: TXcomOptions; const AId: string): Boolean;
var
  LValue: string;
begin
  if not Assigned(AOptions) then
    raise EArgumentNilException.Create(SNoOptions);
  Result := AOptions.UnknownOptions.TryGetValue(AId, LValue) and SameText(LValue, STrue);
end;

class function TXcomComfortOptions.Key(AOptions: TXcomOptions; const AId: string; ADefault: Integer): Integer;
var
  LValue: string;
begin
  if not Assigned(AOptions) then
    raise EArgumentNilException.Create(SNoOptions);
  if AOptions.UnknownOptions.TryGetValue(AId, LValue) then
    Result := StrToIntDef(LValue, ADefault)
  else
    Result := ADefault;
end;

class function TXcomComfortOptions.RotateSaves(AOptions: TXcomOptions): Boolean;
begin
  Result := Flag(AOptions, ROTATE_SAVES_ID);
end;

class function TXcomComfortOptions.UndoMove(AOptions: TXcomOptions): Boolean;
begin
  Result := Flag(AOptions, UNDO_MOVE_ID);
end;

class function TXcomComfortOptions.CrosshairAccuracy(AOptions: TXcomOptions): Boolean;
begin
  Result := Flag(AOptions, CROSSHAIR_ACCURACY_ID);
end;

class function TXcomComfortOptions.NextUnmovedKey(AOptions: TXcomOptions): Integer;
begin
  Result := Key(AOptions, NEXT_UNMOVED_KEY_ID, DEFAULT_NEXT_UNMOVED_KEY);
end;

class function TXcomComfortOptions.UndoMoveKey(AOptions: TXcomOptions): Integer;
begin
  Result := Key(AOptions, UNDO_MOVE_KEY_ID, DEFAULT_UNDO_MOVE_KEY);
end;

class function TXcomComfortOptions.QueueProductionKey(AOptions: TXcomOptions): Integer;
begin
  Result := Key(AOptions, QUEUE_PRODUCTION_KEY_ID, DEFAULT_QUEUE_PRODUCTION_KEY);
end;

class function TXcomComfortOptions.TransferFilterKey(AOptions: TXcomOptions): Integer;
begin
  Result := Key(AOptions, TRANSFER_FILTER_KEY_ID, DEFAULT_TRANSFER_FILTER_KEY);
end;

class procedure TXcomComfortOptions.SetFlag(AOptions: TXcomOptions; const AId: string; AValue: Boolean);
begin
  if not Assigned(AOptions) then
    raise EArgumentNilException.Create(SNoOptions);
  if AValue then
    AOptions.UnknownOptions.AddOrSetValue(AId, STrue)
  else
    AOptions.UnknownOptions.AddOrSetValue(AId, SFalse);
end;

end.
