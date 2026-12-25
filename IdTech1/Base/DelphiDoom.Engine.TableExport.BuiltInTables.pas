{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the tables compiled in the program, for the exports    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.TableExport.BuiltInTables;

{$I Doom32.inc}

interface

uses
  DelphiDoom.TableExport.Intf;

type
  /// <summary>
  ///   The tables that the program has in its data (the states, things and sprite names that Info_Init
  ///   copies, through the pointers that it sets, so it works after Info_Init; S_sfx and S_music up to
  ///   their built in counts), read with the same classes as the tables of the engine (issue #272,
  ///   slice 4). Since slice 5 the states, things and sprites are the generated constants, the sounds
  ///   and songs are still the ones of sounddata (slice 7); since slice 6 the actions are the names of the
  ///   handlers that Info_Init gave to the states (without thinkers there are none)
  /// </summary>
  TEngineBuiltInTables = class sealed
  public
    /// <summary>The sprites, states, things, sounds and songs that the program was compiled with</summary>
    class procedure Sources(out AThings: IExportThingSource; out AStates: IExportStateSource;
      out ASounds: IExportSoundSource); static;
  end;

implementation

uses
  deh_base,
  info_h,
  info,
  sounddata,
  DelphiDoom.Engine.TableExport.Things,
  DelphiDoom.Engine.TableExport.States,
  DelphiDoom.Engine.TableExport.Sounds;

{ TEngineBuiltInTables }

class procedure TEngineBuiltInTables.Sources(out AThings: IExportThingSource; out AStates: IExportStateSource;
  out ASounds: IExportSoundSource);
var
  LSprites: TArray<string>;
  LActions: TArray<string>;
  LIndex: Integer;
begin
  SetLength(LSprites, Ord(DO_NUMSPRITES));
  for LIndex := 0 to High(LSprites) do
    LSprites[LIndex] := string(DO_sprnames[LIndex]);
  // the built in states have no handlers: Info_Init gives them by name (slice 6), so the names are the ones of the
  // handlers that it set, back through the registry of the actions
  SetLength(LActions, Ord(DO_NUMSTATES));
  for LIndex := 0 to High(LActions) do
    if Assigned(TInfoRoutines.states[LIndex].action.acv) then
      LActions[LIndex] := TDehBaseRoutines.DEH_ActionName(TInfoRoutines.states[LIndex].action);
  AThings := TEngineExportThings.Create(Pointer(TInfoRoutines.pDO_mobjinfo), Ord(DO_NUMMOBJTYPES));
  AStates := TEngineExportStates.Create(Pointer(TInfoRoutines.pDO_states), Ord(DO_NUMSTATES), LSprites, LActions);
  ASounds := TEngineExportSounds.Create(@S_sfx[0], Ord(DO_NUMSFX), @S_music[0], Ord(DO_NUMMUSIC));
end;

end.
