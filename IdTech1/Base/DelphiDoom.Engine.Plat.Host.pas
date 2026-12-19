{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - what the classic platforms ask to the game             }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.Plat.Host;

// Not for Hexen: it has no classic platforms (see DelphiDoom.Engine.Plat.UdmfHost)

interface

uses
  DelphiDoom.Thinkers.Platform.Types,
  DelphiDoom.Thinkers.Platform.Intf;

type
  /// <summary>
  ///   The game side of the platforms of Doom, Heretic and Strife (p_plats): the plane move of the
  ///   floors, the sounds of the sector, the level time, the compatibility of the engine version and
  ///   the removal of a platform from the active ones. It is separate from p_plats because p_plats
  ///   needs the machine and the machine needs this host to run
  /// </summary>
  TEnginePlatHost = class(TInterfacedObject, IPlatHost)
  public
    /// <summary>
    ///   Moves the floor of ASector (a Psector_t) toward ADestination at ASpeed using T_MovePlane with the floor
    ///   selected, and maps the engine result to Ok, Crushed or PastDestination.
    /// </summary>
    function MovePlane(ASector: Pointer; ASpeed, ADestination: Integer; ACrush: Boolean;
      ADirection: Integer): TPlatMoveResult;
    /// <summary>
    ///   Returns the current floor height of ASector (a Psector_t).
    /// </summary>
    function GetFloorHeight(ASector: Pointer): Integer;
    /// <summary>
    ///   Plays the platform sound (moving, start or stop) at the sound origin of ASector, using the stone move,
    ///   platform start or platform stop effects.
    /// </summary>
    procedure PlaySound(ASector: Pointer; ASound: TPlatSound);
    /// <summary>
    ///   Returns the level time in tics kept by p_tick.
    /// </summary>
    function GetLevelTime: Integer;
    /// <summary>
    ///   Tells whether the engine version being played is newer than 1.15. In Doom and Heretic it compares
    ///   G_PlayingEngineVersion; Strife always answers True.
    /// </summary>
    function IsModernEngine: Boolean;
    /// <summary>
    ///   Removes the platform APlat (a Pplat_t) from the list of active platforms with P_RemoveActivePlat of p_plats.
    /// </summary>
    procedure RemovePlat(APlat: Pointer);
  end;

implementation

uses
  r_defs,
  p_spec_h,
  p_spec,
  p_tick,
  p_floor,
  p_plats,
  s_sound,
  sounddata,
{$IF DEFINED(DOOM) OR DEFINED(HERETIC)}
  doomdef,
  g_game,
{$IFEND}
  m_fixed;

{ TEnginePlatHost }

function TEnginePlatHost.MovePlane(ASector: Pointer; ASpeed, ADestination: Integer;
  ACrush: Boolean; ADirection: Integer): TPlatMoveResult;
begin
  case TFloorRoutines.T_MovePlane(Psector_t(ASector), ASpeed, ADestination, ACrush, 0, ADirection) of
    crushed:
      Result := TPlatMoveResult.Crushed;
    pastdest:
      Result := TPlatMoveResult.PastDestination;
  else
    Result := TPlatMoveResult.Ok;
  end;
end;

function TEnginePlatHost.GetFloorHeight(ASector: Pointer): Integer;
begin
  Result := Psector_t(ASector).floorheight;
end;

procedure TEnginePlatHost.PlaySound(ASector: Pointer; ASound: TPlatSound);
begin
  case ASound of
    TPlatSound.Move:
      TSoundRoutines.S_StartSound(@Psector_t(ASector).soundorg, Ord(sfx_stnmov));
    TPlatSound.Start:
      TSoundRoutines.S_StartSound(@Psector_t(ASector).soundorg, Ord(sfx_pstart));
    TPlatSound.Stop:
      TSoundRoutines.S_StartSound(@Psector_t(ASector).soundorg, Ord(sfx_pstop));
  end;
end;

function TEnginePlatHost.GetLevelTime: Integer;
begin
  Result := TTickState.LevelTime;
end;

function TEnginePlatHost.IsModernEngine: Boolean;
begin
{$IF DEFINED(DOOM) OR DEFINED(HERETIC)}
  Result := TGameRoutines.G_PlayingEngineVersion > VERSION115;
{$ELSE}
  // Strife has no engine versions before the current one and its rules never ask
  Result := True;
{$IFEND}
end;

procedure TEnginePlatHost.RemovePlat(APlat: Pointer);
begin
  TPlatRoutines.P_RemoveActivePlat(Pplat_t(APlat));
end;

end.
