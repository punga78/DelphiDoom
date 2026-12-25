{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the generated tables, for the exports                  }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.TableExport.GeneratedTables;

{$I Doom32.inc}

interface

uses
  DelphiDoom.TableExport.Intf;

type
  /// <summary>
  ///   The constants of the generated unit DelphiDoom.Heretic.InfoData (DG_states, DG_mobjinfo, DG_sprnames,
  ///   DG_sfx and DG_music), read with the same classes as the tables of the engine (issue #272, slice 4):
  ///   written as a DDTABLES file they must be the very bytes that TEngineBuiltInTables writes. There is one
  ///   copy of this unit for each game: it is the only place that knows the name of the generated unit
  /// </summary>
  TEngineGeneratedTables = class sealed
  public
    /// <summary>The sprites, states, things, sounds and songs of the generated constants</summary>
    class procedure Sources(out AThings: IExportThingSource; out AStates: IExportStateSource;
      out ASounds: IExportSoundSource); static;
  end;

implementation

uses
  DelphiDoom.Heretic.InfoData,
  DelphiDoom.Engine.TableExport.Things,
  DelphiDoom.Engine.TableExport.States,
  DelphiDoom.Engine.TableExport.Sounds;

{ TEngineGeneratedTables }

class procedure TEngineGeneratedTables.Sources(out AThings: IExportThingSource; out AStates: IExportStateSource;
  out ASounds: IExportSoundSource);
var
  LSprites: TArray<string>;
  LActions: TArray<string>;
  LIndex: Integer;
begin
  SetLength(LSprites, DG_NUMSPRITES);
  for LIndex := 0 to High(LSprites) do
    LSprites[LIndex] := string(DG_sprnames[LIndex]);
  // the actions of the generated states are names (slice 6)
  SetLength(LActions, DG_NUMSTATES);
  for LIndex := 0 to DG_NUMSTATEACTIONS - 1 do
    LActions[DG_stateactions[LIndex].State] := DG_stateactions[LIndex].Name;
  AThings := TEngineExportThings.Create(@DG_mobjinfo[0], DG_NUMMOBJTYPES);
  AStates := TEngineExportStates.Create(@DG_states[0], DG_NUMSTATES, LSprites, LActions);
  ASounds := TEngineExportSounds.Create(@DG_sfx[0], DG_NUMSFX, @DG_music[0], DG_NUMMUSIC);
end;

end.
