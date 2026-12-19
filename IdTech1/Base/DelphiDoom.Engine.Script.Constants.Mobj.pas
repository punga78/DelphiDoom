{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the constants of the mobjs, for scripts                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.Script.Constants.Mobj;

interface

uses
  DelphiDoom.ScriptHost.Constants.Intf,
  DelphiDoom.ScriptHost.ScriptConstantTable.Intf;

type
  /// <summary>
  ///   The alignments of the overlay, the flags of the mobjs, the names of the states and the types of the
  ///   mobjs, as constants of the scripts (they were in PS_ScriptOnUses). The flags of the second word
  ///   exist in Heretic and Hexen only
  /// </summary>
  TEngineScriptMobjConstants = class(TInterfacedObject, IScriptConstantProvider)
  public
    /// <summary>
    ///   Fills ATable with the constants scripts use for mobjs: overlay alignments alLeft, alRight, alCenter, one
    ///   constant per flag name numbered by word (flags from 0, flags2 from 32 in Heretic and Hexen, the extended
    ///   words from 64 to 224), the state names with their indexes, and one constant per mobj type.
    /// </summary>
    procedure Describe(const ATable: IScriptConstantTable);
  end;

implementation

uses
  d_delphi,
  deh_main,
  doomdef,
{$IFDEF DOOM_OR_STRIFE}
  d_items,
{$ENDIF}
  info_h,
  info_common,
  p_gender,
  p_local,
  r_renderstyle,
  sc_states,
  tables,
  m_fixed,
  p_mobj_h,
  psi_game,
  DelphiDoom.ScriptHost.Overlay.Types,
  TypInfo;

{ TEngineScriptMobjConstants }

procedure TEngineScriptMobjConstants.Describe(const ATable: IScriptConstantTable);
var
  LI: Integer;
  LM: Integer;
  LFlagCount: Cardinal;
  LStates: TDStringList;
begin
  // Overlay drawing
  ATable.AddInteger('alLeft', OVR_ALIGN_LEFT);
  ATable.AddInteger('alRight', OVR_ALIGN_RIGHT);
  ATable.AddInteger('alCenter', OVR_ALIGN_CENTER);

  // mobj flags
  LFlagCount := 0;
  for LI := 0 to TDehMainRoutines.mobj_flags.Count - 1 do
  begin
    ATable.AddLongWord(TDehMainRoutines.mobj_flags[LI], LFlagCount);
    Inc(LFlagCount);
  end;

{$IFDEF HERETIC_OR_HEXEN}
  // mobj flags2
  LFlagCount := 32;
  for LI := 0 to TDehMainRoutines.mobj_flags2.Count - 1 do
  begin
    ATable.AddLongWord(TDehMainRoutines.mobj_flags2[LI], LFlagCount);
    Inc(LFlagCount);
  end;
{$ENDIF}

  // mobj flags_ex
  LFlagCount := 64;
  for LI := 0 to TDehMainRoutines.mobj_flags_ex.Count - 1 do
  begin
    ATable.AddLongWord(TDehMainRoutines.mobj_flags_ex[LI], LFlagCount);
    Inc(LFlagCount);
  end;

  // mobj flags2_ex
  LFlagCount := 96;
  for LI := 0 to TDehMainRoutines.mobj_flags2_ex.Count - 1 do
  begin
    ATable.AddLongWord(TDehMainRoutines.mobj_flags2_ex[LI], LFlagCount);
    Inc(LFlagCount);
  end;

  // mobj flags3_ex
  LFlagCount := 128;
  for LI := 0 to TDehMainRoutines.mobj_flags3_ex.Count - 1 do
  begin
    ATable.AddLongWord(TDehMainRoutines.mobj_flags3_ex[LI], LFlagCount);
    Inc(LFlagCount);
  end;

  // mobj flags4_ex
  LFlagCount := 160;
  for LI := 0 to TDehMainRoutines.mobj_flags4_ex.Count - 1 do
  begin
    ATable.AddLongWord(TDehMainRoutines.mobj_flags4_ex[LI], LFlagCount);
    Inc(LFlagCount);
  end;

  // mobj flags5_ex
  LFlagCount := 192;
  for LI := 0 to TDehMainRoutines.mobj_flags5_ex.Count - 1 do
  begin
    ATable.AddLongWord(TDehMainRoutines.mobj_flags5_ex[LI], LFlagCount);
    Inc(LFlagCount);
  end;

  // mobj flags6_ex
  LFlagCount := 224;
  for LI := 0 to TDehMainRoutines.mobj_flags6_ex.Count - 1 do
  begin
    ATable.AddLongWord(TDehMainRoutines.mobj_flags6_ex[LI], LFlagCount);
    Inc(LFlagCount);
  end;

  // states
  LStates := TStateNamesRoutines.statenames.AllTokensWithIndex;
  for LI := 0 to LStates.Count - 1 do
  begin
    ATable.AddInteger(LStates[LI], (LStates.Objects[LI] as TInteger).intnum);
    (LStates.Objects[LI] as TInteger).Free;
  end;
  LStates.Free;

  // mobj types
  for LM := 0 to Ord(DO_NUMMOBJTYPES) - 1 do
    ATable.AddInteger(GetENumName(TypeInfo(mobjtype_t), LM), LM);
end;

end.
