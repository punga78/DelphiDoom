{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - ammo, misc values, strings, songs and sounds           }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.TableExport.Settings;

interface

uses
  DelphiDoom.CommandLine.Intf,
  DelphiDoom.TableExport.Intf;

type
  /// <summary>What a patch has besides things, states and weapons, from the globals of the game</summary>
  TEngineExportSettings = class(TInterfacedObject, IExportSettingsSource)
  strict private
    FCommandLine: ICommandLine;
  public
    /// <summary>
    ///   Receives the command line object whose arguments are written in the exported patch. Raises
    ///   EArgumentNilException when ACommandLine is nil.
    /// </summary>
    /// <param name="ACommandLine">What CommandLine writes in the patch</param>
    constructor Create(const ACommandLine: ICommandLine);
    /// <summary>
    ///   Returns the engine version and build text, used in the header of the exported patch.
    /// </summary>
    function CreatedWith: string;
    /// <summary>
    ///   Returns the program name followed by the arguments of the command line, separated by spaces; empty when
    ///   there are no arguments (as in the ddc compiler libraries).
    /// </summary>
    function CommandLine: string;
    /// <summary>
    ///   Returns the number of ammo types (NUMAMMO); 0 in Hexen, which uses mana instead.
    /// </summary>
    function AmmoCount: Integer;
    /// <summary>
    ///   Returns the maxammo entry for AIndex when AValue is 0, otherwise the clipammo entry (0 in Heretic and Hexen,
    ///   which have no clip table).
    /// </summary>
    function Ammo(AIndex, AValue: Integer): Integer;
    /// <summary>
    ///   Returns the AIndex-th miscellaneous gameplay value of the DEHACKED Misc section from the game globals (max
    ///   health, armor classes, soulsphere and so on); the list differs per game and unknown indexes give 0.
    /// </summary>
    function Misc(AIndex: Integer): Integer;
    /// <summary>
    ///   Returns the par time in seconds of map AMap of episode AEpisode from the session pars table; 0 in Hexen and
    ///   Strife.
    /// </summary>
    function Par(AEpisode, AMap: Integer): Integer;
    /// <summary>
    ///   Returns the par time of map AMap of the Doom II map set from the cpars table; 0 for the other games.
    /// </summary>
    function CommercialPar(AMap: Integer): Integer;
    /// <summary>
    ///   Returns the number of replaceable game strings in the DEHACKED strings table.
    /// </summary>
    function StringCount: Integer;
    /// <summary>
    ///   Returns the name of the AIndex-th entry of the DEHACKED strings table.
    /// </summary>
    function StringName(AIndex: Integer): string;
    /// <summary>
    ///   Returns the current text of the AIndex-th entry of the DEHACKED strings table.
    /// </summary>
    function StringValue(AIndex: Integer): string;
    /// <summary>
    ///   Returns the number of musics in the sound data (nummusic).
    /// </summary>
    function MusicCount: Integer;
    /// <summary>
    ///   Returns the name of music AIndex from the S_music table.
    /// </summary>
    function MusicName(AIndex: Integer): string;
    /// <summary>
    ///   Returns the map name associated with music AIndex in the S_music table.
    /// </summary>
    function MusicMapName(AIndex: Integer): string;
    /// <summary>
    ///   Returns the number of sound effects in the sound data (numsfx).
    /// </summary>
    function SoundCount: Integer;
    /// <summary>
    ///   Returns the name of sound effect AIndex from the S_sfx table.
    /// </summary>
    function SoundName(AIndex: Integer): string;
  end;

implementation

uses
  SysUtils,
  d_delphi,
  d_main,
  deh_main,
  doomdef,
{$IFNDEF HEXEN}
  d_player,
{$ENDIF}
  g_game,
{$IFDEF DOOM}
  p_pspr,
  DelphiDoom.Engine.World.PspriteRules,
  st_stuff,
{$ENDIF}
  p_inter,
  DelphiDoom.Engine.World.InterRules,
  sounddata;

{ TEngineExportSettings }

constructor TEngineExportSettings.Create(const ACommandLine: ICommandLine);
begin
  inherited Create;
  if not Assigned(ACommandLine) then
    raise EArgumentNilException.Create('ACommandLine');
  FCommandLine := ACommandLine;
end;

function TEngineExportSettings.CreatedWith: string;
begin
  Result := Format('%s, %s', [TMainRoutines.D_Version, TMainRoutines.D_VersionBuilt]);
end;

function TEngineExportSettings.CommandLine: string;
var
  LIndex: Integer;
begin
  // the libraries of the script compiler (ddc_<game>.dll) never read a command line: the old
  // code found an empty myargv there, asking the item 0 raised and closed DD_IDE at its start
  if FCommandLine.Count = 0 then
    Exit('');
  Result := TDelphiRoutines.fname(FCommandLine[0]);
  for LIndex := 1 to FCommandLine.Count - 1 do
    Result := Result + ' ' + FCommandLine[LIndex];
end;

function TEngineExportSettings.AmmoCount: Integer;
begin
{$IFDEF HEXEN}
  Result := 0;
{$ELSE}
  Result := Ord(NUMAMMO);
{$ENDIF}
end;

function TEngineExportSettings.Ammo(AIndex, AValue: Integer): Integer;
begin
{$IFDEF HEXEN}
  Result := 0;
{$ELSE}
  if AValue = 0 then
    Result := maxammo[AIndex]
{$IFDEF HERETIC}
  else
    Result := 0;
{$ELSE}
  else
    Result := clipammo[AIndex];
{$ENDIF}
{$ENDIF}
end;

function TEngineExportSettings.Misc(AIndex: Integer): Integer;
begin
{$IFDEF DOOM}
  case AIndex of
    0: Result := TInterRoutines.p_maxhealth;
    1: Result := TInterRoutines.p_soulspherehealth;
    2: Result := TInterRoutines.p_megaspherehealth;
    3: Result := TInterRoutines.p_medikithealth;
    4: Result := TInterRoutines.p_stimpackhealth;
    5: Result := TInterRoutines.p_bonushealth;
    6: Result := TInterRoutines.p_maxarmor;
    7: Result := TInterRoutines.p_greenarmorclass;
    8: Result := TInterRoutines.p_bluearmorclass;
    9: Result := TGameSession.p_initialbullets;
    10: Result := TDoomWeaponActions.p_bfgcells;
    11: Result := TStatusBarRoutines.p_idfaarmor;
    12: Result := TStatusBarRoutines.p_idfaarmorclass;
    13: Result := TStatusBarRoutines.p_idkfaarmor;
    14: Result := TStatusBarRoutines.p_idkfaarmorclass;
    15: Result := TInterRoutines.p_maxsoulsphere;
  else
    Result := 0;
  end;
{$ENDIF}
{$IFDEF HERETIC}
  case AIndex of
    0: Result := TInterRoutines.p_maxhealth;
    1: Result := TInterRoutines.p_soulspherehealth;
    2: Result := TInterRoutines.p_megaspherehealth;
    3: Result := TInterRoutines.p_medikithealth;
    4: Result := TInterRoutines.p_stimpackhealth;
    5: Result := TInterRoutines.p_bonushealth;
    6: Result := TInterRoutines.p_maxarmor;
    7: Result := TInterRoutines.p_greenarmorclass;
    8: Result := TInterRoutines.p_bluearmorclass;
    9: Result := TInterRoutines.p_maxchickenhealth;
    10: Result := TInterRoutines.p_maxartifacts;
  else
    Result := 0;
  end;
{$ENDIF}
{$IFDEF HEXEN}
  case AIndex of
    0: Result := TInterGameRules.p_maxmorphhealth;
    1: Result := TInterGameRules.p_maxartifacts;
    2: Result := TInterGameRules.p_quartzflaskhealth;
    3: Result := TInterGameRules.p_mysticurnhealth;
    4: Result := TGameDefState.MAX_MANA;
  else
    Result := 0;
  end;
{$ENDIF}
{$IFDEF STRIFE}
  case AIndex of
    0: Result := TInterRoutines.p_maxhealth;
    1: Result := TInterRoutines.p_soulspherehealth;
    2: Result := TInterRoutines.p_megaspherehealth;
    3: Result := TInterRoutines.p_medikithealth;
    4: Result := TInterRoutines.p_stimpackhealth;
    5: Result := TInterRoutines.p_bonushealth;
    6: Result := TInterRoutines.p_maxarmor;
    7: Result := TInterRoutines.p_greenarmorclass;
    8: Result := TInterRoutines.p_bluearmorclass;
  else
    Result := 0;
  end;
{$ENDIF}
end;

function TEngineExportSettings.Par(AEpisode, AMap: Integer): Integer;
begin
{$IFDEF HEXEN}
  Result := 0;
{$ELSE}
{$IFDEF STRIFE}
  Result := 0;
{$ELSE}
  Result := TGameSession.pars[AEpisode, AMap];
{$ENDIF}
{$ENDIF}
end;

function TEngineExportSettings.CommercialPar(AMap: Integer): Integer;
begin
{$IFDEF DOOM}
  Result := TGameSession.cpars[AMap];
{$ELSE}
  Result := 0;
{$ENDIF}
end;

function TEngineExportSettings.StringCount: Integer;
begin
  Result := TDehMainRoutines.deh_strings.numstrings;
end;

function TEngineExportSettings.StringName(AIndex: Integer): string;
begin
  Result := string(TDehMainRoutines.deh_strings._array[AIndex].name);
end;

function TEngineExportSettings.StringValue(AIndex: Integer): string;
begin
  Result := TDehMainRoutines.deh_strings._array[AIndex].pstr^;
end;

function TEngineExportSettings.MusicCount: Integer;
begin
  Result := TSoundDataState.nummusic;
end;

function TEngineExportSettings.MusicName(AIndex: Integer): string;
begin
  Result := S_music[AIndex].name;
end;

function TEngineExportSettings.MusicMapName(AIndex: Integer): string;
begin
  Result := S_music[AIndex].mapname;
end;

function TEngineExportSettings.SoundCount: Integer;
begin
  Result := TSoundDataState.numsfx;
end;

function TEngineExportSettings.SoundName(AIndex: Integer): string;
begin
  Result := S_sfx[AIndex].name;
end;

end.
