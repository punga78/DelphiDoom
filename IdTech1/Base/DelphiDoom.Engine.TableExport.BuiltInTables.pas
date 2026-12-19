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
  ///   The tables that the program has in its data (DO_states, DO_mobjinfo, DO_sprnames, S_sfx and
  ///   S_music up to their built in counts; the states and the things through the pointers that Info_Init sets, so it works after Info_Init), read with the same classes as the tables of the engine
  ///   (issue #272, slice 4). They are the source of the generated units and the reference that the
  ///   generated constants are compared with
  /// </summary>
  TEngineBuiltInTables = class sealed
  public
    /// <summary>The sprites, states, things, sounds and songs that the program was compiled with</summary>
    class procedure Sources(out AThings: IExportThingSource; out AStates: IExportStateSource;
      out ASounds: IExportSoundSource); static;
  end;

implementation

uses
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
  LIndex: Integer;
begin
  SetLength(LSprites, Ord(DO_NUMSPRITES));
  for LIndex := 0 to High(LSprites) do
    LSprites[LIndex] := string(DO_sprnames[LIndex]);
  AThings := TEngineExportThings.Create(Pointer(TInfoRoutines.pDO_mobjinfo), Ord(DO_NUMMOBJTYPES));
  AStates := TEngineExportStates.Create(Pointer(TInfoRoutines.pDO_states), Ord(DO_NUMSTATES), LSprites);
  ASounds := TEngineExportSounds.Create(@S_sfx[0], Ord(DO_NUMSFX), @S_music[0], Ord(DO_NUMMUSIC));
end;

end.
