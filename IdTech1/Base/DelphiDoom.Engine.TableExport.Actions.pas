{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the look up of the actions of the states by name       }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.TableExport.Actions;

{$I Doom32.inc}

interface

uses
  DelphiDoom.TableExport.Intf;

type
  /// <summary>
  ///   Gives the round trip name -> handler -> name of the actions of the states (issue #272): the
  ///   registry of the actions finds the action by its name and the handler found is the one that
  ///   the state runs
  /// </summary>
  TEngineExportActions = class(TInterfacedObject, IExportActionCheck)
  public
    /// <summary>The name of the action that the registry gives for AName, if it is the action of the state; else empty</summary>
    function ResolveName(AStateIndex: Integer; const AName: string): string;
  end;

implementation

uses
  deh_base,
  info,
  DelphiDoom.Actions.Intf;

{ TEngineExportActions }

function TEngineExportActions.ResolveName(AStateIndex: Integer; const AName: string): string;
var
  LIndex: Integer;
  LEntry: TActionEntry;
begin
  Result := '';
  LIndex := TDehBaseRoutines.DEH_SearchActionFromHash(AName);
  if LIndex < 0 then
    Exit;
  if not TDehBaseRoutines.DEH_ActionEntry(TInfoRoutines.states[AStateIndex].action, LEntry) then
    Exit;
  if Pointer(TDehBaseRoutines.DEH_ActionProc(LIndex)) = LEntry.Handler then
    Result := LEntry.Name;
end;

end.
