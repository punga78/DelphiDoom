{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the groups of the mobjs, for scripts                   }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.Script.Constants.Groups;

interface

uses
  DelphiDoom.ScriptHost.Constants.Intf,
  DelphiDoom.ScriptHost.ScriptConstantTable.Intf;

type
  /// <summary>The infighting, projectile and splash groups and the flags of the weapons of MBF21, as constants of the scripts</summary>
  TEngineScriptGroupConstants = class(TInterfacedObject, IScriptConstantProvider)
  public
    /// <summary>
    ///   Adds to ATable the MBF21 group constants: IG_ infighting, PG_ projectile and SG_ splash groups (INVALID, the
    ///   names read from DEHACKED lists with their index, END) and the WPF_ weapon flags.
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
  TypInfo;

{ TEngineScriptGroupConstants }

procedure TEngineScriptGroupConstants.Describe(const ATable: IScriptConstantTable);
var
  LI: Integer;
begin
  // MBF21 groups
  // infighting groups
  ATable.AddInteger('IG_INVALID', IG_INVALID);
  for LI := 0 to TDehMainRoutines.infighting_groups.Count - 1 do
    ATable.AddInteger(TDehMainRoutines.infighting_groups.Strings[LI], LI);
  ATable.AddInteger('IG_END', IG_END);

  // projectile groups
  ATable.AddInteger('PG_INVALID', PG_INVALID);
  ATable.AddInteger('PG_GROUPLESS', PG_GROUPLESS);
  for LI := 0 to TDehMainRoutines.projectile_groups.Count - 1 do
    ATable.AddInteger(TDehMainRoutines.projectile_groups.Strings[LI], LI);
  ATable.AddInteger('PG_END', PG_END);

  // Splash groups
  ATable.AddInteger('SG_INVALID', SG_INVALID);
  for LI := 0 to TDehMainRoutines.splash_groups.Count - 1 do
    ATable.AddInteger(TDehMainRoutines.splash_groups.Strings[LI], LI);
  ATable.AddInteger('SG_END', SG_END);

  // MBF21 Weapon Flags
  ATable.AddInteger('WPF_NOFLAG', WPF_NOFLAG);
  ATable.AddInteger('WPF_NOTHRUST', WPF_NOTHRUST);
  ATable.AddInteger('WPF_SILENT', WPF_SILENT);
  ATable.AddInteger('WPF_NOAUTOFIRE', WPF_NOAUTOFIRE);
  ATable.AddInteger('WPF_FLEEMELEE', WPF_FLEEMELEE);
  ATable.AddInteger('WPF_AUTOSWITCHFROM', WPF_AUTOSWITCHFROM);
  ATable.AddInteger('WPF_NOAUTOSWITCHTO', WPF_NOAUTOSWITCHTO);
end;

end.
