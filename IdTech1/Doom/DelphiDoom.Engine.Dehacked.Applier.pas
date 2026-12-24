{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - what a DEHACKED patch does to the tables of Doom       }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Dehacked.Applier;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Dehacked.Intf,
  DelphiDoom.Scanner.ContextEvaluator.Intf,
  DelphiDoom.Engine.Dehacked.Intf;

type
  /// <summary>
  ///   Reads a patch with the parser of IdTech1\Dehacked and applies its sections, in the order of
  ///   the file, to the tables of the game (it was DEH_Parse and DEH_Apply of deh_main). The
  ///   parameters of the actions of the states are read with the evaluator of the expressions
  /// </summary>
  TEngineDehackedApplier = class(TInterfacedObject, IEngineDehackedApplier)
  strict private
    FParser: IDehackedParser;
    FEvaluator: IContextExpressionEvaluator;
    procedure ApplyPatch(const APatch: IDehackedPatch);
  public
    /// <param name="AParser">The parser of DEHACKED and BEX of the game</param>
    /// <param name="AEvaluator">The evaluator of the expressions in the parameters of the actions</param>
    /// <summary>
    ///   Creates the applier with the parser that reads the patch lines and the evaluator of the expressions used in
    ///   the patch; raises EArgumentNilException if either is nil.
    /// </summary>
    constructor Create(const AParser: IDehackedParser; const AEvaluator: IContextExpressionEvaluator);
    /// <summary>
    ///   Parses the lines of a DEHACKED or BEX patch and applies it to the tables of the engine (things, states,
    ///   weapons, sounds, text strings).
    /// </summary>
    procedure Apply(const ALines: TArray<string>);
  end;

implementation

uses
  System.SysUtils,
  d_delphi,
  d_think,
  info_h,
  deh_main,
  TypInfo,
  DelphiDoom.Dehacked.Types,
  DelphiDoom.Dehacked.Section,
  doomdef,
  deh_base,
  d_main,
  d_items,
  dstrings,
  f_finale,
  g_game,
  hu_stuff,
  i_system,
  info,
  info_common,
  m_argv,
  p_mobj_h,
  p_common,
  p_gender,
  DelphiDoom.Obituary.Genders,
  p_pspr,
  DelphiDoom.Engine.World.PspriteRules,
  DelphiDoom.Engine.World.InterRules,
  r_renderstyle,
  DelphiDoom.Palette.TranslationBlood,
  st_stuff,
  sounddata,
  sounds,
  sc_params,
  DelphiDoom.Scanner.Text,
  sc_states;

const
  SParserMissing = 'TEngineDehackedApplier: the parser is nil';
  SEvaluatorMissing = 'TEngineDehackedApplier: the evaluator is nil';

{ TEngineDehackedApplier }

constructor TEngineDehackedApplier.Create(const AParser: IDehackedParser;
  const AEvaluator: IContextExpressionEvaluator);
begin
  inherited Create;
  if not Assigned(AParser) then
    raise EArgumentNilException.Create(SParserMissing);
  if not Assigned(AEvaluator) then
    raise EArgumentNilException.Create(SEvaluatorMissing);
  FParser := AParser;
  FEvaluator := AEvaluator;
end;

procedure TEngineDehackedApplier.Apply(const ALines: TArray<string>);
begin
  ApplyPatch(FParser.ParseLines(ALines));
end;

//==============================================================================
//
// TEngineDehackedApplier.ApplyPatch
// Applies a patch that the parser of IdTech1\Dehacked has read: the sections come
// in the order of the file and are applied in that order (the old DEH_Apply,
// in the style of the historic code)
//
//==============================================================================
procedure TEngineDehackedApplier.ApplyPatch(const APatch: IDehackedPatch);
var
  LSectionindex: integer;
  LSection: TDehackedSection;
  LEntry: TDehackedEntry;
  LEntryindex: integer;
  LI, LJ: integer;
  LStmp: string;
  LToken1: string;
  LToken2: string;

  LMobj_no: integer;
  LMobj_val: integer;
  LState_no: integer;
  LNewstate: boolean;
  LAmmo_no: integer;
  LWeapon_no: integer;
  LWeapon_val: integer;
  LSound_no: integer;
  LMusic_idx: integer;
  LSprite_idx: integer;
  LSprite_val: integer;
  LGroup: integer; // MBF21
  LFoundtext: boolean;
  LLen1, LLen2: integer;
  LSettext: string;
  LDid_max_soulsphere: boolean;
  LPar_episode: integer;
  LPar_map: integer;
  LPar_time: integer;

  LDeh_initialstates: integer;
  LCode_ptrs: Pactionf_tArray;

  function StateValue(const AEnt: TDehackedEntry): integer;
  begin
    case AEnt.StateRef.Kind of
      srNew: result := AEnt.StateRef.Number + LDeh_initialstates;
    else
      result := AEnt.StateRef.Number;
    end;
  end;

  procedure SetActionParams(const AStnum: integer; const AArgs: string);
  begin
    if Assigned(TInfoRoutines.states[AStnum].params) then
      begin
        TInfoRoutines.states[AStnum].params.Free;
        TInfoRoutines.states[AStnum].params := nil;
      end;
    if AArgs <> '' then
      TInfoRoutines.states[AStnum].params := TCustomParamList.Create(TScannerText.FixParenthesisLevel(AArgs), FEvaluator);
  end;

  function FindActionByName(const AAname: string): integer;
  begin
    result := TDehBaseRoutines.DEH_FindActionByName(AAname);
  end;

  procedure ApplyThing;
  var
    LIstransparent, LIsfriend, LIsbouncy: boolean;
    LEntryindex: integer;
  begin
    if LSection.Reference.IsNew then
    begin
      if TMainRoutines.devparm then
      begin
        TConsolePrinter.Printf('DEH_Parse(): Expanding mobjinfo table...'#13#10);
        if LSection.Reference.Name <> '' then
          TConsolePrinter.Printf('             Adding %s mobj'#13#10, [LSection.Reference.Name]);
      end;
      LMobj_no := TInfoCommonRoutines.Info_GetNewMobjInfo;
      TInfoCommonRoutines.Info_SetMobjName(LMobj_no, LSection.Reference.Name);
    end
    else
    begin
      LMobj_no := LSection.Reference.Number;
      if (LMobj_no <= 0) or (LMobj_no > TInfoRoutines.nummobjtypes) then
      begin
        I_Warning('DEH_Parse(): Wrong think number = %d'#13#10, [LMobj_no]);
        exit;
      end;
      dec(LMobj_no); // JVAL DEH patches start Think numbers from 1
    end;

    LIstransparent := LSection.ExtraFlags and 1 <> 0;
    LIsfriend := LSection.ExtraFlags and 2 <> 0;
    LIsbouncy := LSection.ExtraFlags and 4 <> 0;

    for LEntryindex := 0 to LSection.Count - 1 do
    begin
      LEntry := LSection[LEntryindex];
      LToken2 := LEntry.Text;
      LMobj_val := LEntry.Number;
      if LEntry.Mbf21 then
        TDehMainRoutines.ismbf21 := true;

      case LEntry.Field of
         0: TInfoRoutines.mobjinfo[LMobj_no].doomednum := LMobj_val;
         1: TInfoRoutines.mobjinfo[LMobj_no].spawnstate := StateValue(LEntry);
         2: TInfoRoutines.mobjinfo[LMobj_no].spawnhealth := LMobj_val;
         3: TInfoRoutines.mobjinfo[LMobj_no].seestate := StateValue(LEntry);
         4: TInfoRoutines.mobjinfo[LMobj_no].seesound := TSoundsRoutines.S_GetSoundNumForName(LToken2);
         5: TInfoRoutines.mobjinfo[LMobj_no].reactiontime := LMobj_val;
         6: TInfoRoutines.mobjinfo[LMobj_no].attacksound := TSoundsRoutines.S_GetSoundNumForName(LToken2);
         7: TInfoRoutines.mobjinfo[LMobj_no].painstate := StateValue(LEntry);
         8: TInfoRoutines.mobjinfo[LMobj_no].painchance := LMobj_val;
         9: TInfoRoutines.mobjinfo[LMobj_no].painsound := TSoundsRoutines.S_GetSoundNumForName(LToken2);
        10: TInfoRoutines.mobjinfo[LMobj_no].meleestate := StateValue(LEntry);
        11: TInfoRoutines.mobjinfo[LMobj_no].missilestate := StateValue(LEntry);
        12: TInfoRoutines.mobjinfo[LMobj_no].deathstate := StateValue(LEntry);
        13: TInfoRoutines.mobjinfo[LMobj_no].xdeathstate := StateValue(LEntry);
        14: TInfoRoutines.mobjinfo[LMobj_no].deathsound := TSoundsRoutines.S_GetSoundNumForName(LToken2);
        15: TInfoRoutines.mobjinfo[LMobj_no].speed := LMobj_val;
        16: TInfoRoutines.mobjinfo[LMobj_no].radius := LMobj_val;
        17: TInfoRoutines.mobjinfo[LMobj_no].height := LMobj_val;
        18: TInfoRoutines.mobjinfo[LMobj_no].mass := LMobj_val;
        19: TInfoRoutines.mobjinfo[LMobj_no].damage := LMobj_val;
        20: TInfoRoutines.mobjinfo[LMobj_no].activesound := TSoundsRoutines.S_GetSoundNumForName(LToken2);
        21: if LEntry.HasFlags then
              TInfoRoutines.mobjinfo[LMobj_no].flags := LEntry.Flags;
        23: TInfoRoutines.mobjinfo[LMobj_no].raisestate := StateValue(LEntry);
        24: if LEntry.HasFlags then
              TInfoRoutines.mobjinfo[LMobj_no].flags_ex := LEntry.Flags;
        25: TInfoRoutines.mobjinfo[LMobj_no].customsound1 := TSoundsRoutines.S_GetSoundNumForName(LToken2); // DelphiDoom specific
        26: TInfoRoutines.mobjinfo[LMobj_no].customsound2 := TSoundsRoutines.S_GetSoundNumForName(LToken2); // DelphiDoom specific
        27: TInfoRoutines.mobjinfo[LMobj_no].customsound3 := TSoundsRoutines.S_GetSoundNumForName(LToken2); // DelphiDoom specific
        28: TInfoRoutines.mobjinfo[LMobj_no].explosiondamage := LMobj_val;
        29: TInfoRoutines.mobjinfo[LMobj_no].explosionradius := LMobj_val;
        30: TInfoRoutines.mobjinfo[LMobj_no].meleedamage := LMobj_val;
        31:
        begin
              TInfoRoutines.mobjinfo[LMobj_no].inheritsfrom := TInfoCommonRoutines.Info_GetMobjNumForName(LToken2);
              if TInfoRoutines.mobjinfo[LMobj_no].inheritsfrom = LMobj_no then
                TInfoRoutines.mobjinfo[LMobj_no].inheritsfrom := -1;
            end;
        32: TInfoCommonRoutines.Info_SetMobjName(LMobj_no, LToken2);
        33: TInfoRoutines.mobjinfo[LMobj_no].meleesound := TSoundsRoutines.S_GetSoundNumForName(LToken2);
        34:
        begin
              if LMobj_val >= 0 then
              begin
                if LMobj_val < Ord(NUMMOBJRENDERSTYLES) then
                  TInfoRoutines.mobjinfo[LMobj_no].renderstyle := mobjrenderstyle_t(LMobj_val)
                else
                  I_Warning('DEH_Parse(): Wrong renderstyle = %s (Think number = %d).'#13#10, [LToken2, LMobj_no]);
              end
              else
              begin
                LMobj_val := Ord(TRendererRenderStyles.R_GetRenderstyleForName(LToken2));
                if LMobj_val >= 0 then
                  TInfoRoutines.mobjinfo[LMobj_no].renderstyle := mobjrenderstyle_t(LMobj_val)
                else
                  I_Warning('DEH_Parse(): Wrong renderstyle = %s (Think number = %d).'#13#10, [LToken2, LMobj_no])
              end;
            end;
        35: TInfoRoutines.mobjinfo[LMobj_no].alpha := LMobj_val;
        36: TInfoRoutines.mobjinfo[LMobj_no].dropitem := TInfoCommonRoutines.Info_GetMobjNumForName(LToken2);
        37: TInfoRoutines.mobjinfo[LMobj_no].missiletype := TInfoCommonRoutines.Info_GetMobjNumForName(LToken2);
        38: TInfoRoutines.mobjinfo[LMobj_no].healstate := StateValue(LEntry);
        39: if LEntry.HasFlags then
              TInfoRoutines.mobjinfo[LMobj_no].flags2_ex := LEntry.Flags;
        40: TInfoRoutines.mobjinfo[LMobj_no].crashstate := StateValue(LEntry);
        41: TInfoRoutines.mobjinfo[LMobj_no].interactstate := StateValue(LEntry);
        42: TInfoRoutines.mobjinfo[LMobj_no].missileheight := LMobj_val;
        43: TInfoRoutines.mobjinfo[LMobj_no].vspeed := LMobj_val;
        44: TInfoRoutines.mobjinfo[LMobj_no].pushfactor := LEntry.Fixed;
        45: TInfoRoutines.mobjinfo[LMobj_no].scale := LEntry.Fixed;
        46: TInfoRoutines.mobjinfo[LMobj_no].gravity := LEntry.Fixed;
        47: if LEntry.HasFlags then
              TInfoRoutines.mobjinfo[LMobj_no].flags3_ex := LEntry.Flags;
        48: if LEntry.HasFlags then
              TInfoRoutines.mobjinfo[LMobj_no].flags4_ex := LEntry.Flags;
        49: TInfoRoutines.mobjinfo[LMobj_no].minmissilechance := LMobj_val;
        50: TInfoRoutines.mobjinfo[LMobj_no].floatspeed := LMobj_val;
        51: TInfoRoutines.mobjinfo[LMobj_no].normalspeed := LMobj_val;
        52: TInfoRoutines.mobjinfo[LMobj_no].fastspeed := LMobj_val;
        53: TInfoRoutines.mobjinfo[LMobj_no].obituary := LToken2;
        54: TInfoRoutines.mobjinfo[LMobj_no].hitobituary := LToken2;
        55:
        begin
              if LMobj_val >= 0 then
              begin
                if LMobj_val < Ord(NUMGENDERS) then
                  TInfoRoutines.mobjinfo[LMobj_no].gender := gender_t(LMobj_val)
                else
                  I_Warning('DEH_Parse(): Wrong gender = %s (Think number = %d).'#13#10, [LToken2, LMobj_no]);
              end
              else
              begin
                LMobj_val := Ord(TObituaryGenders.FindByName(LToken2));
                if LMobj_val >= 0 then
                  TInfoRoutines.mobjinfo[LMobj_no].gender := gender_t(LMobj_val)
                else
                  I_Warning('DEH_Parse(): Wrong gender = %s (Think number = %d).'#13#10, [LToken2, LMobj_no])
              end;
            end;
        56: TInfoRoutines.mobjinfo[LMobj_no].meleerange := LMobj_val;
        57: TInfoRoutines.mobjinfo[LMobj_no].maxstepheight := LEntry.Fixed;
        58: TInfoRoutines.mobjinfo[LMobj_no].maxdropoffheight := LEntry.Fixed;
        59: TInfoRoutines.mobjinfo[LMobj_no].gibhealth := LMobj_val;
        60: TInfoRoutines.mobjinfo[LMobj_no].maxtargetrange := LMobj_val;
        61: TInfoRoutines.mobjinfo[LMobj_no].WeaveIndexXY := LMobj_val;
        62: TInfoRoutines.mobjinfo[LMobj_no].WeaveIndexZ := LMobj_val;
        63: TInfoRoutines.mobjinfo[LMobj_no].friction := LEntry.Fixed;
        64: TInfoRoutines.mobjinfo[LMobj_no].spriteDX := LEntry.Fixed;
        65: TInfoRoutines.mobjinfo[LMobj_no].spriteDY := LEntry.Fixed;
        66: if LEntry.HasFlags then
              TInfoRoutines.mobjinfo[LMobj_no].flags5_ex := LEntry.Flags;
        67: if LEntry.HasFlags then
              TInfoRoutines.mobjinfo[LMobj_no].flags6_ex := LEntry.Flags;
        68: if LEntry.HasFlags then // .mbf21flags
              TInfoRoutines.mobjinfo[LMobj_no].mbf21bits := LEntry.Flags;
        69:
        begin // .infighting_group (MBF21)
              LGroup := TInfoCommonRoutines.Info_InfightingGroupToInt(LToken2);
              if LGroup <> IG_INVALID then
                TInfoRoutines.mobjinfo[LMobj_no].infighting_group := LGroup;
            end;
        70:
        begin // .projectile_group (MBF21)
              LGroup := TInfoCommonRoutines.Info_ProjectileGroupToInt(LToken2);
              if LGroup <> PG_INVALID then
                TInfoRoutines.mobjinfo[LMobj_no].projectile_group := LGroup;
            end;
        71:
        begin // .splash_group (MBF21)
              LGroup := TInfoCommonRoutines.Info_SplashGroupToInt(LToken2);
              if LGroup <> SG_INVALID then
                TInfoRoutines.mobjinfo[LMobj_no].splash_group := LGroup;
            end;
        72: TInfoRoutines.mobjinfo[LMobj_no].ripsound := TSoundsRoutines.S_GetSoundNumForName(LToken2); // .ripsound (MBF21)
        73: TInfoRoutines.mobjinfo[LMobj_no].crushstate := StateValue(LEntry);
        76: TInfoRoutines.mobjinfo[LMobj_no].bloodcolor := TTranslationBlood.IdForName(LToken2);
        77: TInfoRoutines.mobjinfo[LMobj_no].translationname := TDelphiRoutines.strupper(LToken2);
        79: TInfoRoutines.mobjinfo[LMobj_no].meleethreshold := LMobj_val;
      end;
    end;

    if LIstransparent then
      TInfoRoutines.mobjinfo[LMobj_no].flags_ex := TInfoRoutines.mobjinfo[LMobj_no].flags_ex or MF_EX_TRANSPARENT;
    if LIsfriend then
      TInfoRoutines.mobjinfo[LMobj_no].flags2_ex := TInfoRoutines.mobjinfo[LMobj_no].flags2_ex or MF2_EX_FRIEND;
    if LIsbouncy then
      TInfoRoutines.mobjinfo[LMobj_no].flags3_ex := TInfoRoutines.mobjinfo[LMobj_no].flags3_ex or MF3_EX_BOUNCE;

    TCommonGameDependentActions.P_ResolveMBF21Flags(@TInfoRoutines.mobjinfo[LMobj_no]);
  end;

  procedure ApplyFrame;
  var
    LFidx: integer;
    LEnt: TDehackedEntry;
    LAct: integer;
  begin
    LNewstate := LSection.Reference.IsNew;
    if LNewstate then
    begin
      LState_no := LSection.Reference.Number + LDeh_initialstates;
      if TMainRoutines.devparm then
        TConsolePrinter.Printf('DEH_Parse(): Expanding states table, new state number found: %d'#13#10, [LState_no]);
    end
    else
    begin
      LState_no := LSection.Reference.Number;
      if LState_no < 0 then
        LState_no := TStateNamesRoutines.statenames.IndexOfToken(LSection.Reference.Name);
      if LState_no < 0 then
      begin
        I_Warning('DEH_Parse(): Wrong state number = %s'#13#10, [LSection.Reference.Name]);
        exit;
      end;
    end;
    while TInfoRoutines.numstates <= LState_no do
      TInfoCommonRoutines.Info_GetNewState;
    TStateNamesRoutines.SC_FillStateNames;

    for LFidx := 0 to LSection.Count - 1 do
    begin
      LEnt := LSection[LFidx];
      case LEnt.Field of
         0: TInfoRoutines.states[LState_no].sprite := TInfoCommonRoutines.Info_GetSpriteNumForName(LEnt.Text);
         1: if LEnt.Bright then
              TInfoRoutines.states[LState_no].frame := FF_FULLBRIGHT + LEnt.Number
            else
              TInfoRoutines.states[LState_no].frame := LEnt.Number;
         2: TInfoRoutines.states[LState_no].tics := LEnt.Number;
         3:
         begin
              if LEnt.StateRef.Kind = srOriginal then
                TInfoRoutines.states[LState_no].nextstate := statenum_t(LEnt.StateRef.Number)
              else if LEnt.StateRef.Kind = srNew then
                TInfoRoutines.states[LState_no].nextstate := statenum_t(LDeh_initialstates + LEnt.StateRef.Number)
              else if TStateNamesRoutines.statenames.IndexOfToken(LEnt.Text) >= 0 then
                TInfoRoutines.states[LState_no].nextstate := statenum_t(TStateNamesRoutines.statenames.IndexOfToken(LEnt.Text))
              else if LNewstate then
                TInfoRoutines.states[LState_no].nextstate := statenum_t(LDeh_initialstates + LEnt.Number)
              else
                TInfoRoutines.states[LState_no].nextstate := statenum_t(LEnt.Number);
            end;
         4:
         begin
              if LEnt.Number >= 0 then
              begin
                if LEnt.Number < TDehBaseRoutines.DEH_ActionCount then
                  TInfoRoutines.states[LState_no].action.acp1 := TDehBaseRoutines.DEH_ActionProc(LEnt.Number)
                else
                  I_Warning('DEH_Parse(): Wrong action number = %d in state %d (Must be in [0..%d])'#13#10, [LEnt.Number, LState_no, TDehBaseRoutines.DEH_ActionCount]);
              end
              else
              begin
                LAct := FindActionByName(LEnt.ActionName);
                if LAct >= 0 then
                begin
                  TInfoRoutines.states[LState_no].action.acp1 := TDehBaseRoutines.DEH_ActionProc(LAct);
                  SetActionParams(LState_no, LEnt.ActionArguments);
                end
                else
                  I_Warning('DEH_Parse(): Unknown action function = "%s" in state %d'#13#10, [LEnt.ActionName, LState_no]);
              end;
            end;
         5: TInfoRoutines.states[LState_no].misc1 := LEnt.Number;
         6: TInfoRoutines.states[LState_no].misc2 := LEnt.Number;
         7: if LEnt.HasFlags then
              TInfoRoutines.states[LState_no].flags_ex := LEnt.Flags;
         8: TInfoCommonRoutines.Info_AddStateOwner(@TInfoRoutines.states[LState_no], TInfoCommonRoutines.Info_GetMobjNumForName(LEnt.Text));
         9: TInfoRoutines.states[LState_no].tics2 := LEnt.Number;
        10:
        begin
              TInfoRoutines.states[LState_no].args[0] := LEnt.Number;  // MBF21
              TInfoRoutines.states[LState_no].argsdefined := TInfoRoutines.states[LState_no].argsdefined or ARG1_DEFINED;
            end;
        11:
        begin
              TInfoRoutines.states[LState_no].args[1] := LEnt.Number;  // MBF21
              TInfoRoutines.states[LState_no].argsdefined := TInfoRoutines.states[LState_no].argsdefined or ARG2_DEFINED;
            end;
        12:
        begin
              TInfoRoutines.states[LState_no].args[2] := LEnt.Number;  // MBF21
              TInfoRoutines.states[LState_no].argsdefined := TInfoRoutines.states[LState_no].argsdefined or ARG3_DEFINED;
            end;
        13:
        begin
              TInfoRoutines.states[LState_no].args[3] := LEnt.Number;  // MBF21
              TInfoRoutines.states[LState_no].argsdefined := TInfoRoutines.states[LState_no].argsdefined or ARG4_DEFINED;
            end;
        14:
        begin
              TInfoRoutines.states[LState_no].args[4] := LEnt.Number;  // MBF21
              TInfoRoutines.states[LState_no].argsdefined := TInfoRoutines.states[LState_no].argsdefined or ARG5_DEFINED;
            end;
        15:
        begin
              TInfoRoutines.states[LState_no].args[5] := LEnt.Number;  // MBF21
              TInfoRoutines.states[LState_no].argsdefined := TInfoRoutines.states[LState_no].argsdefined or ARG6_DEFINED;
            end;
        16:
        begin
              TInfoRoutines.states[LState_no].args[6] := LEnt.Number;  // MBF21
              TInfoRoutines.states[LState_no].argsdefined := TInfoRoutines.states[LState_no].argsdefined or ARG7_DEFINED;
            end;
        17:
        begin
              TInfoRoutines.states[LState_no].args[7] := LEnt.Number;  // MBF21
              TInfoRoutines.states[LState_no].argsdefined := TInfoRoutines.states[LState_no].argsdefined or ARG8_DEFINED;
            end;
        18: if LEnt.HasFlags then // MBF21
              TInfoRoutines.states[LState_no].mbf21bits := LEnt.Flags;
      end;
    end;

    // MBF21
    if TInfoRoutines.states[LState_no].mbf21bits <> 0 then
      TDehMainRoutines.ismbf21 := true;
  end;

  procedure ApplyText;
  var
    LJ: integer;
  begin
    LLen1 := LSection.OldLength;
    LLen2 := LSection.NewLength;
    LSettext := LSection.OldText;
    LToken1 := TDehBaseRoutines.DEH_StringValue(LSettext);
    LToken2 := LSection.NewText;

    LFoundtext := false;
    for LJ := 0 to TDehMainRoutines.deh_strings.numstrings - 1 do
      if TDehBaseRoutines.DEH_StringValue(TDehMainRoutines.deh_strings._array[LJ].pstr^) = LToken1 then
      begin
        LFoundtext := true;
        TDehMainRoutines.deh_strings._array[LJ].pstr^ := TDehBaseRoutines.DEH_CStringToString(LToken2);
        break;
      end;

    if not LFoundtext then
    begin
      for LJ := 1 to TSoundDataState.nummusic - 1 do // First music is dummy
      begin
        LStmp := TDehBaseRoutines.DEH_StringValue(S_music[LJ].name);
        if LStmp = LToken1 then
        begin
          LFoundtext := true;
          S_music[LJ].name := LToken2;
          break;
        end
        else if 'D_' + LStmp = LToken1 then // JVAL Allow D_ prefix for checking
        begin
          LFoundtext := true;
          S_music[LJ].name := LToken2;
          break;
        end
        else if TDelphiRoutines.strupper(S_music[LJ].mapname) = LToken1 then
        begin
          LFoundtext := true;
          S_music[LJ].name := LToken2;
          break;
        end
      end;

      if not LFoundtext and (LLen1 = 4) and (LLen2 = 4) then
      begin
        for LJ := 0 to TInfoRoutines.numsprites - 1 do
        begin
          LStmp := Chr(TInfoRoutines.sprnames[LJ] and $FF) +
                  Chr(TInfoRoutines.sprnames[LJ] shr 8 and $FF) +
                  Chr(TInfoRoutines.sprnames[LJ] shr 16 and $FF) +
                  Chr(TInfoRoutines.sprnames[LJ] shr 24 and $FF);
          if LStmp = LToken1 then
          begin
            TInfoRoutines.sprnames[LJ] := Ord(TDelphiRoutines.toupper(LToken2[1])) +
                           Ord(TDelphiRoutines.toupper(LToken2[2])) shl 8 +
                           Ord(TDelphiRoutines.toupper(LToken2[3])) shl 16 +
                           Ord(TDelphiRoutines.toupper(LToken2[4])) shl 24;
            LFoundtext := true;
            break;
          end;
        end;
      end;
    end;

    if not LFoundtext then
      I_Warning('DEH_Parse(): Can not find setable text "%s" - should be changed to "%s"'#13#10, [LSettext, LToken2]);
  end;

  procedure ApplyPointer;
  var
    LFrame_no: integer;
    LValue: integer;
  begin
    LFrame_no := LSection.Reference.Number;
    LValue := LSection[0].Number;
    if (LValue >= 0) and (LValue < TInfoRoutines.numstates) then
    begin
      if (LFrame_no >= TInfoRoutines.numstates) then
        exit;
      // JVAL: 20201203 - Preserve initial actions
      if LValue < LDeh_initialstates then
        TInfoRoutines.states[LFrame_no].action.acp1 := LCode_ptrs[LValue].acp1
      else
        TInfoRoutines.states[LFrame_no].action.acp1 := TInfoRoutines.states[LValue].action.acp1;
    end
    else
      I_Warning('DEH_Parse(): Invalid state number "%s" while parsing CODEP FRAME'#13#10, [LSection[0].Text]);
  end;

  procedure ApplySound;
  var
    LSidx: integer;
    LEnt: TDehackedEntry;
  begin
    LStmp := LSection.Reference.Name;
    if LStmp = '' then
      exit;
    if not (LStmp[1] in ['1'..'9', '0']) then
      LSound_no := TSoundsRoutines.S_GetSoundNumForName(LStmp)
    else
    begin
      LSound_no := LSection.Reference.Number;
      if (LSound_no < 0) or (LSound_no >= TSoundDataState.numsfx) then
      begin
        I_Warning('DEH_Parse(): Wrong sound number = %s'#13#10, [LStmp]);
        if LSound_no >= TSoundDataState.numsfx then
          I_Warning('DEH_Parse(): New sounds can only specified in things definition!'#13#10);
        exit;
      end;
    end;

    for LSidx := 0 to LSection.Count - 1 do
    begin
      LEnt := LSection[LSidx];
      case LEnt.Field of
        0: S_sfx[LSound_no].singularity := LEnt.Number <> 0;
        1: S_sfx[LSound_no].priority := LEnt.Number;
        2: S_sfx[LSound_no].name := LEnt.Text;
      end;
    end;
  end;

  procedure ApplyAmmo;
  var
    LAidx: integer;
    LEnt: TDehackedEntry;
  begin
    LAmmo_no := LSection.Reference.Number;
    if (LAmmo_no < 0) or (LAmmo_no >= Ord(NUMAMMO)) then
    begin
      I_Warning('DEH_Parse(): Wrong ammo number = %s'#13#10, [TDelphiRoutines.itoa(LAmmo_no)]);
      exit;
    end;
    for LAidx := 0 to LSection.Count - 1 do
    begin
      LEnt := LSection[LAidx];
      case LEnt.Field of
        0: maxammo[LAmmo_no] := LEnt.Number;
        1: clipammo[LAmmo_no] := LEnt.Number;
      end;
    end;
  end;

  procedure ApplyWeapon;
  var
    LWidx: integer;
    LEnt: TDehackedEntry;
  begin
    LStmp := LSection.Reference.Name;
    LWeapon_no := LSection.Reference.Number;
    if LWeapon_no < 0 then
      LWeapon_no := TDehBaseRoutines.DEH_WeaponType(LStmp);
    if (LWeapon_no < 0) or (LWeapon_no >= Ord(NUMWEAPONS)) then
    begin
      if LStmp = '' then
        LStmp := TDelphiRoutines.itoa(LSection.Reference.Number);
      I_Warning('DEH_Parse(): Wrong weapon number = %s'#13#10, [LStmp]);
      exit;
    end;

    for LWidx := 0 to LSection.Count - 1 do
    begin
      LEnt := LSection[LWidx];
      case LEnt.Field of
        0:
        begin
             LWeapon_val := LEnt.Number;
             if LWeapon_val < 0 then
               LWeapon_val := TDehBaseRoutines.DEH_AmmoType(LEnt.Text);
             if LWeapon_val < 0 then
               I_Warning('DEH_Parse(): After %s keyword found invalid ammo %s (Weapon number = %d)'#13#10, [LEnt.FieldName, LEnt.Text, LWeapon_no]);
             TItemsState.weaponinfo[LWeapon_no].ammo := ammotype_t(LWeapon_val);
           end;
        1: TItemsState.weaponinfo[LWeapon_no].upstate := StateValue(LEnt);
        2: TItemsState.weaponinfo[LWeapon_no].downstate := StateValue(LEnt);
        3: TItemsState.weaponinfo[LWeapon_no].readystate := StateValue(LEnt);
        4: TItemsState.weaponinfo[LWeapon_no].atkstate := StateValue(LEnt);
        6: TItemsState.weaponinfo[LWeapon_no].holdatkstate := StateValue(LEnt);
        5: TItemsState.weaponinfo[LWeapon_no].flashstate := StateValue(LEnt);
        7:
        begin
             TItemsState.weaponinfo[LWeapon_no].ammopershot := LEnt.Number;  // MBF21
             TItemsState.weaponinfo[LWeapon_no].intflags := TItemsState.weaponinfo[LWeapon_no].intflags or WIF_ENABLEAPS;
           end;
        8: if LEnt.HasFlags then // MBF21
             TItemsState.weaponinfo[LWeapon_no].mbf21bits := LEnt.Flags;
      end;
    end;
  end;

  procedure ApplySprites;
  var
    LJ: integer;
    LPidx: integer;
    LEnt: TDehackedEntry;
  begin
    for LPidx := 0 to LSection.Count - 1 do
    begin
      LEnt := LSection[LPidx];
      LToken1 := LEnt.Key;
      LToken2 := LEnt.Text;

      LSprite_idx := -1;
      LSprite_val := LEnt.Number;
      if TDelphiRoutines.IsIntegerInRange(LSprite_val, 0, Ord(DO_NUMSPRITES) - 1) then
      begin
        LSprite_idx := LSprite_val;
        LToken1 := string(DO_sprnames[LSprite_idx]);
      end
      else if (TInfoRoutines.numsprites >= Ord(DO_NUMSPRITES)) and TDelphiRoutines.IsIntegerInRange(LSprite_val, Ord(DO_NUMSPRITES), TInfoRoutines.numsprites) then
      begin
        LSprite_idx := LSprite_val;
        LToken1 := Chr(TInfoRoutines.sprnames[LSprite_idx] and $FF) +
                  Chr(TInfoRoutines.sprnames[LSprite_idx] shr 8 and $FF) +
                  Chr(TInfoRoutines.sprnames[LSprite_idx] shr 16 and $FF) +
                  Chr(TInfoRoutines.sprnames[LSprite_idx] shr 24 and $FF);
      end;

      if length(LToken1) <> 4 then
      begin
        I_Warning('DEH_Parse(): Sprite name with %d characters = %s'#13#10, [length(LToken1), LToken1]);
        Continue;
      end;

      TDelphiRoutines.strupperproc(LToken1);
      TDelphiRoutines.strupperproc(LToken2);

      // JVAL: Check the original sprite names (https://eternity.youfailit.net/wiki/DeHackEd_/_BEX_Reference/Eternity_Extension:_SPRITES_Block)
      if LSprite_idx < 0 then
      begin
        for LJ := 0 to Ord(DO_NUMSPRITES) - 1 do
          if DO_sprnames[LJ] = LToken1 then
          begin
            LSprite_idx := LJ;
            break;
          end;
        if LSprite_idx < 0 then
          for LJ := Ord(DO_NUMSPRITES) to TInfoRoutines.numsprites - 1 do
            if Chr(TInfoRoutines.sprnames[LJ] and $FF) + Chr(TInfoRoutines.sprnames[LJ] shr 8 and $FF) +
              Chr(TInfoRoutines.sprnames[LJ] shr 16 and $FF) + Chr(TInfoRoutines.sprnames[LJ] shr 24 and $FF) = LToken1 then
            begin
              LSprite_idx := LJ;
              break;
            end;
      end;

      if LSprite_idx < 0 then
      begin
        I_Warning('DEH_Parse(): Can not find sprite = %s'#13#10, [LToken1]);
        Continue;
      end;

      TInfoRoutines.sprnames[LSprite_idx] :=
        Ord(LToken2[1]) +
        Ord(LToken2[2]) shl 8 +
        Ord(LToken2[3]) shl 16 +
        Ord(LToken2[4]) shl 24;
    end;
  end;

  procedure ApplyMisc;
  var
    LMidx: integer;
    LEnt: TDehackedEntry;
  begin
    LDid_max_soulsphere := False;
    for LMidx := 0 to LSection.Count - 1 do
    begin
      LEnt := LSection[LMidx];
      case LEnt.Field of
        0:
          begin
            TInterRoutines.p_maxhealth := LEnt.Number;
            if not LDid_max_soulsphere then
              TInterRoutines.p_maxsoulsphere := LEnt.Number;
          end;
        1: TInterRoutines.p_soulspherehealth := LEnt.Number;
        2: TInterRoutines.p_megaspherehealth := LEnt.Number;
        3: TInterRoutines.p_medikithealth := LEnt.Number;
        4: TInterRoutines.p_stimpackhealth := LEnt.Number;
        5: TInterRoutines.p_bonushealth := LEnt.Number;
        6: TInterRoutines.p_maxarmor := LEnt.Number;
        7: TInterRoutines.p_greenarmorclass := LEnt.Number;
        8: TInterRoutines.p_bluearmorclass := LEnt.Number;
        9: TGameSession.p_initialbullets := LEnt.Number;
       10: TDoomWeaponActions.p_bfgcells := LEnt.Number;
       11: TStatusBarRoutines.p_idfaarmor := LEnt.Number;
       12: TStatusBarRoutines.p_idfaarmorclass := LEnt.Number;
       13: TStatusBarRoutines.p_idkfaarmor := LEnt.Number;
       14: TStatusBarRoutines.p_idkfaarmorclass := LEnt.Number;
       15:
        begin
          TInterRoutines.p_maxsoulsphere := LEnt.Number;
          LDid_max_soulsphere := True;
        end;
      end;
    end;
  end;

  procedure ApplyPars;
  var
    LPidx: integer;
    LEnt: TDehackedEntry;
  begin
    for LPidx := 0 to LSection.Count - 1 do
    begin
      LEnt := LSection[LPidx];
      if Length(LEnt.Numbers) >= 3 then
      begin // Doom1, Ultimate Doom
        LPar_episode := LEnt.Numbers[0];
        LPar_map := LEnt.Numbers[1];
        LPar_time := LEnt.Numbers[2];
        if LPar_episode in [1, 2, 3] then
          if LPar_map in [1..9] then
            if LPar_time >= 0 then // JVAL =0 ????
              TGameSession.pars[LPar_episode, LPar_map] := LPar_time;
      end
      else if Length(LEnt.Numbers) = 2 then
      begin // Doom2, Plutonia, TNT
        LPar_map := LEnt.Numbers[0];
        LPar_time := LEnt.Numbers[1];
        if LPar_map in [1..32] then
          if LPar_time >= 0 then // JVAL =0 ????
            TGameSession.cpars[LPar_map - 1] := LPar_time;
      end;
    end;
  end;

  procedure ApplyStrings;
  var
    LJ: integer;
    LSidx: integer;
    LEnt: TDehackedEntry;
  begin
    for LSidx := 0 to LSection.Count - 1 do
    begin
      LEnt := LSection[LSidx];
      for LJ := 0 to TDehMainRoutines.deh_strings.numstrings - 1 do
        if TDehMainRoutines.deh_strings._array[LJ].name = LEnt.Key then
        begin
          TDehMainRoutines.deh_strings._array[LJ].pstr^ := TDehBaseRoutines.DEH_CStringToString(LEnt.Text);
          break;
        end;
    end;
  end;

  procedure ApplyCodePointers;
  var
    LCidx: integer;
    LEnt: TDehackedEntry;
    LAct: integer;
  begin
    for LCidx := 0 to LSection.Count - 1 do
    begin
      LEnt := LSection[LCidx];
      LState_no := LEnt.Numbers[0];
      if LState_no >= TInfoRoutines.numstates then
        continue;

      if LEnt.Number >= 0 then
      begin
        if LEnt.Number < TDehBaseRoutines.DEH_ActionCount then
          TInfoRoutines.states[LState_no].action.acp1 := TDehBaseRoutines.DEH_ActionProc(LEnt.Number);
      end
      else
      begin
        LAct := TDehBaseRoutines.DEH_SearchActionFromHash(LEnt.Text);
        if LAct < 0 then
          LAct := FindActionByName(LEnt.ActionName);
        if LAct >= 0 then
          TInfoRoutines.states[LState_no].action.acp1 := TDehBaseRoutines.DEH_ActionProc(LAct);
        SetActionParams(LState_no, LEnt.ActionArguments);
      end;
    end;
  end;

  procedure ApplyMusic;
  var
    LJ: integer;
    LMidx: integer;
    LEnt: TDehackedEntry;
  begin
    for LMidx := 0 to LSection.Count - 1 do
    begin
      LEnt := LSection[LMidx];
      LToken1 := LEnt.Key;
      LToken2 := LEnt.Text;
      LMusic_idx := LEnt.Number;
      if (LMusic_idx >= 1) and (LMusic_idx < TSoundDataState.nummusic) then
        S_music[LMusic_idx].name := LToken2
      else
      begin
        for LJ := 1 to TSoundDataState.nummusic - 1 do // First music is dummy
        begin
          LStmp := TDelphiRoutines.strupper(S_music[LJ].name);
          if LStmp = LToken1 then
          begin
            S_music[LJ].name := LToken2;
            break;
          end
          else if 'D_' + LStmp = LToken1 then // JVAL Allow D_ prefix for checking
          begin
            S_music[LJ].name := LToken2;
            break;
          end
          else if TDelphiRoutines.strupper(S_music[LJ].mapname) = LToken1 then
          begin
            S_music[LJ].name := LToken2;
            break;
          end
        end;
      end;
    end;
  end;

  procedure ApplySounds;
  var
    LJ: integer;
    LSidx: integer;
    LEnt: TDehackedEntry;
  begin
    for LSidx := 0 to LSection.Count - 1 do
    begin
      LEnt := LSection[LSidx];
      LToken1 := LEnt.Key;
      LToken2 := LEnt.Text;
      LSound_no := LEnt.Number;
      if (LSound_no >= 1) and (LSound_no < TSoundDataState.numsfx) then
        S_sfx[LSound_no].name := LToken2
      else
      begin
        for LJ := 1 to TSoundDataState.numsfx - 1 do // First sfx is dummy
        begin
          LStmp := TDelphiRoutines.strupper(S_sfx[LJ].name);
          if LStmp = LToken1 then
          begin
            S_sfx[LJ].name := LToken2;
            break;
          end
          else if 'DS' + LStmp = LToken1 then // JVAL, check the 'DS' prefix
          begin
            S_sfx[LJ].name := LToken2;
            break;
          end;
        end;
      end;
    end;
  end;

begin
  // DEH_Init does nothing after the first call
  TDehMainRoutines.DEH_Init;

  LDeh_initialstates := TInfoRoutines.numstates;

  // JVAL: 20201203 - Preserve initial actions
  LCode_ptrs := TDelphiRoutines.mallocz(LDeh_initialstates * SizeOf(actionf_t));
  for LI := 0 to TInfoRoutines.numstates - 1 do
    LCode_ptrs[LI] := TInfoRoutines.states[LI].action;

  for LSectionindex := 0 to APatch.SectionCount - 1 do
  begin
    LSection := APatch.Section(LSectionindex);
    case LSection.Kind of
      dskThing: ApplyThing;
      dskFrame: ApplyFrame;
      dskText: ApplyText;
      dskPointer: ApplyPointer;
      dskSound: ApplySound;
      dskAmmo: ApplyAmmo;
      dskWeapon: ApplyWeapon;
      dskSprites: ApplySprites;
      dskCheat: ;
      dskMisc: ApplyMisc;
      dskPars: ApplyPars;
      dskStrings: ApplyStrings;
      dskCodePointers: ApplyCodePointers;
      dskMusic: ApplyMusic;
      dskSounds: ApplySounds;
      dskSubmitNewStates:
        begin
          // JVAL: 20201203 - Preserve initial actions
          TDelphiRoutines.realloc(pointer(LCode_ptrs), LDeh_initialstates * SizeOf(actionf_t), TInfoRoutines.numstates * SizeOf(actionf_t));
          for LJ := 0 to TInfoRoutines.numstates - 1 do
            LCode_ptrs[LJ] := TInfoRoutines.states[LJ].action;

          // Resetting internal states counter
          LDeh_initialstates := TInfoRoutines.numstates;
        end;
    end;
  end;

  // JVAL: 20201203 - Preserve initial actions
  TDelphiRoutines.memfree(pointer(LCode_ptrs), TInfoRoutines.numstates * SizeOf(actionf_t));
end;

end.
