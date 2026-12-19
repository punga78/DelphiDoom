{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the game that the functions of scripts describe        }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.Script.GameInfo;

interface

uses
  DelphiDoom.ScriptHost.Game.Intf;

type
  /// <summary>
  ///   The name, skill, map and episode of the game and the earthquakes, for the scripts. The
  ///   only class that reads these globals (they were in psi_game.pas); the earthquakes are the
  ///   old PS_GlobalEarthQuake and PS_LocalEarthQuake, unchanged
  /// </summary>
  TEngineScriptGameInfo = class(TInterfacedObject, IScriptGameInfoSource)
  public
    /// <summary>
    ///   Returns the name of the game being played (the _GAME constant of the build).
    /// </summary>
    function GameName: string;
    /// <summary>
    ///   Returns the current skill level as its number (gameskill of the game session).
    /// </summary>
    function Skill: Integer;
    /// <summary>
    ///   Returns the number of the map being played (gamemap of the game session).
    /// </summary>
    function MapNumber: Integer;
    /// <summary>
    ///   Returns the current episode in Doom and Heretic; Hexen and Strife have no episodes and it always gives 0.
    /// </summary>
    function Episode: Integer;
    /// <summary>
    ///   Starts an earthquake on every player in the game: quaketics becomes ATics in tics times FRACUNIT and
    ///   quakeintensity is set to FRACUNIT.
    /// </summary>
    procedure GlobalEarthQuake(const ATics: Integer);
    /// <summary>
    ///   Shakes the players within AMaxDistance (3D approximate distance) of the point AX, AY, AZ: raises their
    ///   quaketics to ATics and their quakeintensity to AIntensity scaled by a cosine of the distance fraction, never
    ///   lowering a stronger value they already have.
    /// </summary>
    procedure LocalEarthQuake(const AX, AY, AZ: Integer; const ATics: Integer; const AIntensity: Integer;
      const AMaxDistance: Integer);
  end;

implementation

uses
  doomdef,
  g_game,
  m_base,
  m_fixed,
  p_maputl,
  tables;

{ TEngineScriptGameInfo }

function TEngineScriptGameInfo.GameName: string;
begin
  Result := _GAME;
end;

function TEngineScriptGameInfo.Skill: Integer;
begin
  Result := Ord(TGameSession.GameSkill);
end;

function TEngineScriptGameInfo.MapNumber: Integer;
begin
  Result := TGameSession.GameMap;
end;

function TEngineScriptGameInfo.Episode: Integer;
begin
{$IFDEF DOOM_OR_HERETIC}
  Result := TGameSession.GameEpisode;
{$ELSE}
  // Hexen and Strife have no episodes: scripts do not have the function
  Result := 0;
{$ENDIF}
end;

procedure TEngineScriptGameInfo.GlobalEarthQuake(const ATics: Integer);
var
  LTics: Integer;
  LPlayer: Integer;
begin
  LTics := ATics * FRACUNIT;
  for LPlayer := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[LPlayer] then
    begin
      TGameSession.Players[LPlayer].quaketics := LTics;
      TGameSession.Players[LPlayer].quakeintensity := FRACUNIT;
    end;
end;

procedure TEngineScriptGameInfo.LocalEarthQuake(const AX, AY, AZ: Integer; const ATics: Integer;
  const AIntensity: Integer; const AMaxDistance: Integer);
var
  LPlayer: Integer;
  LDistance: fixed_t;
  LFraction: fixed_t;
  LIntensity: fixed_t;
begin
  for LPlayer := 0 to MAXPLAYERS - 1 do
    if TGameSession.PlayerInGame[LPlayer] then
    begin
      LDistance := TMapUtilRoutines.P_AproxDistance(AX - TGameSession.Players[LPlayer].mo.x, AY - TGameSession.Players[LPlayer].mo.y);
      LDistance := TMapUtilRoutines.P_AproxDistance(AZ - TGameSession.Players[LPlayer].mo.z, LDistance); // 3d distance
      if LDistance <= AMaxDistance then
      begin
        if TGameSession.Players[LPlayer].quaketics < ATics then
          TGameSession.Players[LPlayer].quaketics := ATics;
        LFraction := TEngineFixedRoutines.FixedDiv(LDistance, AMaxDistance) * (FINEANGLES div 4);
        LIntensity := TEngineFixedRoutines.FixedMul(TEngineTableRoutines.finecosine[LFraction shr ANGLETOFINESHIFT], AIntensity); // JVAL: 20200508 - Curved
        if TGameSession.Players[LPlayer].quakeintensity < LIntensity then
          TGameSession.Players[LPlayer].quakeintensity := LIntensity;
      end;
    end;
end;

end.
