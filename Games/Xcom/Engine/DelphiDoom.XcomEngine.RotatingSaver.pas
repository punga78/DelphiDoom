{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom engine library - a saver that keeps the older copies of    }
{  the quick save and of the autosaves (issue 215)                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomEngine.RotatingSaver;

{$I DelphiDoom.XcomEngine.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomEngine.Session.Intf, DelphiDoom.XcomEngine.SaveCatalog.Intf,
  DelphiDoom.XcomEngine.Types;

type
  /// <summary>
  ///   Decorates the saver of the game: before it writes the quick save or an autosave, the copies already there
  ///   become one step older and the oldest is lost. Only the reserved names are touched: a save of the user, the
  ///   ironman one included, is written as the inner saver writes it. When the setting is off nothing is touched
  /// </summary>
  TXcomRotatingSavedGameSaver = class(TInterfacedObject, IXcomSavedGameSaver)
  strict private
    FInner: IXcomSavedGameSaver;
    FCatalog: IXcomSaveCatalog;
    FEnabled: TFunc<Boolean>;
    function Rotate(const AFileName: string): Boolean;
    procedure Move(const AOldName, ANewName: string);
  public
    /// <summary>The saver to decorate, the folder of the saves and the setting</summary>
    /// <param name="AEnabled">Asked at every save: the setting can change while the game runs</param>
    constructor Create(const AInner: IXcomSavedGameSaver; const ACatalog: IXcomSaveCatalog;
      const AEnabled: TFunc<Boolean>);
    /// <summary>As the inner saver</summary>
    function IsIronman: Boolean;
    /// <summary>As the inner saver</summary>
    procedure SetName(const AName: string);
    /// <summary>As the inner saver</summary>
    function GetName: string;
    /// <summary>Rotates the copies of a reserved name, then writes with the inner saver</summary>
    procedure SaveGame(const AFileName: string);
    /// <summary>As the inner saver</summary>
    procedure AbandonGame;
  end;

implementation

uses
  DelphiDoom.XcomEngine.ReservedSaveNames;

const
  SNoInner = 'AInner';
  SNoCatalog = 'ACatalog';
  SNoEnabled = 'AEnabled';
  SCannotRotate = 'Failed to keep the older save %s';

constructor TXcomRotatingSavedGameSaver.Create(const AInner: IXcomSavedGameSaver; const ACatalog: IXcomSaveCatalog;
  const AEnabled: TFunc<Boolean>);
begin
  inherited Create;
  if not Assigned(AInner) then
    raise EArgumentNilException.Create(SNoInner);
  if not Assigned(ACatalog) then
    raise EArgumentNilException.Create(SNoCatalog);
  if not Assigned(AEnabled) then
    raise EArgumentNilException.Create(SNoEnabled);
  FInner := AInner;
  FCatalog := ACatalog;
  FEnabled := AEnabled;
end;

function TXcomRotatingSavedGameSaver.IsIronman: Boolean;
begin
  Result := FInner.IsIronman;
end;

procedure TXcomRotatingSavedGameSaver.SetName(const AName: string);
begin
  FInner.SetName(AName);
end;

function TXcomRotatingSavedGameSaver.GetName: string;
begin
  Result := FInner.GetName;
end;

procedure TXcomRotatingSavedGameSaver.AbandonGame;
begin
  FInner.AbandonGame;
end;

procedure TXcomRotatingSavedGameSaver.Move(const AOldName, ANewName: string);
begin
  // stopping here leaves the last save where it is: the new one is not written over it
  if not FCatalog.RenameSave(AOldName, ANewName) then
    raise EXcomEngineException.CreateFmt(SCannotRotate, [AOldName]);
end;

function TXcomRotatingSavedGameSaver.Rotate(const AFileName: string): Boolean;
var
  LIndex: Integer;
  LName: string;
begin
  Result := False;
  for LIndex := TXcomReservedSaveNames.GENERATIONS - 1 downto 1 do
  begin
    LName := TXcomReservedSaveNames.Slot(AFileName, LIndex - 1);
    if FCatalog.SaveExists(LName) then
    begin
      Move(LName, TXcomReservedSaveNames.Slot(AFileName, LIndex));
      if LIndex = 1 then
        Result := True;
    end;
  end;
end;

procedure TXcomRotatingSavedGameSaver.SaveGame(const AFileName: string);
var
  LMoved: Boolean;
begin
  LMoved := False;
  if TXcomReservedSaveNames.IsCurrent(AFileName) and FEnabled() then
    LMoved := Rotate(AFileName);
  try
    FInner.SaveGame(AFileName);
  except
    // the new save is not there: the one before goes back under its name, so that quick load still finds it
    if LMoved and not FCatalog.SaveExists(AFileName) then
      Move(TXcomReservedSaveNames.Slot(AFileName, 1), AFileName);
    raise;
  end;
end;

end.
