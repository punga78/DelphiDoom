{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the renderer rules of Hexen                            }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Renderer.HexenRules;

{$I Doom32.inc}

interface

uses
  d_player,
  DelphiDoom.Engine.Renderer.PlainColormapRules;

type
  /// <summary>Hexen: the animated flats of p_anim, the second sky, the earthquake and the fog map</summary>
  THexenRendererRules = class(TRendererPlainColormapRules)
  strict private
    class procedure CmdUseClassicFuzzEffect(const AParm: string = ''); static;
  public
    /// <summary>FOGMAP, kept in fogmaplump</summary>
    function FindFogMapLump: Integer; override;
    /// <summary>Kept in colormaplump</summary>
    procedure ColormapLoaded(const ALump: Integer); override;
    /// <summary>The animated flats</summary>
    function AnimatedFlats: TArray<Integer>; override;
    /// <summary>The animated textures and the two skies</summary>
    function ExtraTextures: TArray<Integer>; override;
    /// <summary>TRendererColFzDrawers.R_InitFuzzTable</summary>
    procedure InitFuzzTable; override;
    /// <summary>useclassicfuzzeffect</summary>
    procedure AddFuzzCommand; override;
    /// <summary>Shakes the view of the player hit by a quake</summary>
    procedure ApplyQuake(const APlayer: Pplayer_t); override;
    /// <summary>Sets skytopy from the look direction</summary>
    procedure SetupSkyTop(const APlayer: Pplayer_t); override;
  end;

implementation

uses
  d_delphi,
  m_fixed,
  DelphiDoom.Console.Numbers,
  DelphiDoom.Engine.World.PlayerArtifacts,
  a_action,
  c_cmds,
  g_game,
  m_misc,
  m_rnd,
  p_anim,
  w_wad,
{$IFNDEF OPENGL}
  r_col_fz,
{$ENDIF}
  r_data,
  r_main,
  r_sky;

{ THexenRendererRules }

class procedure THexenRendererRules.CmdUseClassicFuzzEffect(const AParm: string = '');
var
  LUse: Boolean;
begin
  if AParm = '' then
  begin
    TDelphiRoutines.printf('Current setting: useclassicfuzzeffect = %s.'#13#10, [TMiscState.truefalseStrings[TRendererMain.useclassicfuzzeffect]]);
    exit;
  end;

  LUse := TConsoleNumbers.EvaluateBoolean(AParm, TRendererMain.useclassicfuzzeffect);
  if LUse <> TRendererMain.useclassicfuzzeffect then
  begin
    TRendererMain.useclassicfuzzeffect := LUse;
{$IFNDEF OPENGL}
    TRendererMain.R_SetRenderingFunctions;
{$ENDIF}
  end;
  CmdUseClassicFuzzEffect;
end;

function THexenRendererRules.FindFogMapLump: Integer;
begin
  TRendererData.fogmaplump := TWadRoutines.W_GetNumForName('FOGMAP');
  Result := TRendererData.fogmaplump;
end;

procedure THexenRendererRules.ColormapLoaded(const ALump: Integer);
begin
  TRendererData.colormaplump := ALump;
end;

function THexenRendererRules.AnimatedFlats: TArray<Integer>;
var
  LIndex: Integer;
begin
  SetLength(Result, THexenAnimationRoutines.animatedflatslist.Count);
  for LIndex := 0 to THexenAnimationRoutines.animatedflatslist.Count - 1 do
    Result[LIndex] := THexenAnimationRoutines.animatedflatslist[LIndex];
end;

function THexenRendererRules.ExtraTextures: TArray<Integer>;
var
  LIndex: Integer;
  LCount: Integer;
begin
  LCount := THexenAnimationRoutines.animatedtextureslist.Count;
  SetLength(Result, LCount + 2);
  for LIndex := 0 to LCount - 1 do
    Result[LIndex] := THexenAnimationRoutines.animatedtextureslist[LIndex];
  Result[LCount] := TRendererSky.skytexture;
  Result[LCount + 1] := TRendererSky.Sky2Texture;
end;

procedure THexenRendererRules.InitFuzzTable;
begin
{$IFNDEF OPENGL}
  TRendererColFzDrawers.R_InitFuzzTable;
{$ENDIF}
end;

procedure THexenRendererRules.AddFuzzCommand;
begin
  TConsoleCommandRoutines.C_AddCmd('useclassicfuzzeffect', @THexenRendererRules.CmdUseClassicFuzzEffect);
end;

procedure THexenRendererRules.ApplyQuake(const APlayer: Pplayer_t);
var
  LIntensity: Integer;
begin
  if (THexenActionState.localQuakeHappening[TPlayerArtifactRoutines.P_GetPlayerNum(APlayer)] <> 0) and not TGameSession.Paused then
  begin
    LIntensity := THexenActionState.localQuakeHappening[TGameSession.displayplayer];
    TRendererMain.viewx := TRendererMain.viewx + ((TEngineRandomRoutines.P_RandomFromSeed(TGameSession.GameTic) mod (LIntensity * 4)) - LIntensity * 2) * FRACUNIT;
    TRendererMain.viewy := TRendererMain.viewy + ((TEngineRandomRoutines.P_RandomFromSeed(TGameSession.GameTic + 1) mod (LIntensity * 4)) - LIntensity * 2) * FRACUNIT;
  end;
end;

procedure THexenRendererRules.SetupSkyTop(const APlayer: Pplayer_t);
begin
  TRendererMain.skytopy := MAXLOOKDIR - APlayer.lookdir;
end;

end.
