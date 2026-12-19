{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - what the vertical doors ask of the game                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.Door.Host;

interface

uses
  DelphiDoom.Thinkers.Door.Types,
  DelphiDoom.Thinkers.Door.Intf;

type
  /// <summary>
  ///   The services of the doors for the real game: it moves the ceiling with T_MovePlane (classic
  ///   doors) or TH_MovePlane (scripted doors), plays the sounds of the game, finds the sectors
  ///   around a door and says if the compatibility mode is on. The sector is a Psector_t
  /// </summary>
  /// <remarks>
  ///   The same object gives four interfaces: keep it in a variable of one of them (never in a
  ///   variable of the class) while the others are taken with "as"
  /// </remarks>
  TEngineDoorHost = class(TInterfacedObject, IDoorPlaneMover, IDoorSounds, IDoorSectorQueries,
    IDoorOptions)
  strict private
    FFlavor: TDoorFlavor;
  public
    /// <summary>
    ///   Creates the door host for AFlavor, which selects between classic doors (T_MovePlane, fixed sounds) and
    ///   scripted UDMF doors (TH_MovePlane, sound number kept in the sector).
    /// </summary>
    constructor Create(AFlavor: TDoorFlavor);
    /// <summary>
    ///   Moves the floor or ceiling of ASector (a Psector_t) toward ADestination at ASpeed. Classic doors use
    ///   T_MovePlane, scripted doors and Hexen use TH_MovePlane; the engine result is mapped to Ok, Crushed or
    ///   PastDest.
    /// </summary>
    function MovePlane(ASector: Pointer; ASpeed, ADestination: Integer; ACrush: Boolean;
      AFloorOrCeiling, ADirection: Integer): TDoorPlaneResult;
    /// <summary>
    ///   Plays the door sound at the sound origin of the sector. Hexen starts the sector sound sequence; scripted
    ///   doors of the other games play the sound number stored in the sector; classic doors pick open, close or blaze
    ///   sounds (Strife takes them from AState; Heretic has no blaze sounds).
    /// </summary>
    procedure Play(ASector: Pointer; ASound: TDoorSound; const AState: TDoorState);
    /// <summary>
    ///   Stops the sound of the sector: the sound sequence in Hexen, otherwise the sound playing at the sector sound
    ///   origin.
    /// </summary>
    procedure Stop(ASector: Pointer);
    /// <summary>
    ///   Returns the lowest ceiling height among the sectors around ASector, using P_FindLowestCeilingSurrounding of
    ///   p_spec.
    /// </summary>
    function LowestCeilingSurrounding(ASector: Pointer): Integer;
    /// <summary>
    ///   Returns the lowest floor height among the sectors around ASector, using P_FindLowestFloorSurrounding of
    ///   p_spec.
    /// </summary>
    function LowestFloorSurrounding(ASector: Pointer): Integer;
    /// <summary>
    ///   Returns the highest floor height among the sectors around ASector, using P_FindHighestFloorSurrounding of
    ///   p_spec.
    /// </summary>
    function HighestFloorSurrounding(ASector: Pointer): Integer;
    /// <summary>
    ///   Returns the compatibility mode flag of the game session. Always False in Hexen, which has no such mode.
    /// </summary>
    function GetCompatibilityMode: Boolean;
  end;

implementation

uses
  d_delphi,
  doomdef,
  m_fixed,
  p_mobj_h,
  p_spec_h,
  p_spec,
  r_defs,
  udmf_floor,
{$IFDEF HEXEN}
  s_sndseq;
{$ELSE}
  s_sound,
  sounddata,
  g_game,
  p_floor;
{$ENDIF}

{ TEngineDoorHost }

constructor TEngineDoorHost.Create(AFlavor: TDoorFlavor);
begin
  inherited Create;
  FFlavor := AFlavor;
end;

function TEngineDoorHost.MovePlane(ASector: Pointer; ASpeed, ADestination: Integer;
  ACrush: Boolean; AFloorOrCeiling, ADirection: Integer): TDoorPlaneResult;
var
  LResult: result_e;
begin
  Result := TDoorPlaneResult.Ok;
{$IFNDEF HEXEN}
  if FFlavor = TDoorFlavor.Classic then
  begin
    LResult := TFloorRoutines.T_MovePlane(Psector_t(ASector), ASpeed, ADestination, ACrush, AFloorOrCeiling,
      ADirection);
    if LResult = crushed then
      Result := TDoorPlaneResult.Crushed
    else if LResult = pastdest then
      Result := TDoorPlaneResult.PastDest;
  end
  else
{$ENDIF}
  begin
    LResult := TUdmfFloorRoutines.TH_MovePlane(Psector_t(ASector), ASpeed, ADestination, ACrush, AFloorOrCeiling,
      ADirection);
    if LResult = RES_CRUSHED then
      Result := TDoorPlaneResult.Crushed
    else if LResult = RES_PASTDEST then
      Result := TDoorPlaneResult.PastDest;
  end;
end;

procedure TEngineDoorHost.Play(ASector: Pointer; ASound: TDoorSound; const AState: TDoorState);
var
  LSector: Psector_t;
begin
  LSector := Psector_t(ASector);
{$IFDEF HEXEN}
  // the scripted doors of Hexen start the sound sequence of the sector, open or close
  TSoundSequenceRoutines.S_StartSequence(Pmobj_t(@LSector.soundorg), Ord(SEQ_DOOR_STONE) + Ord(LSector.seqType));
{$ELSE}
  if FFlavor = TDoorFlavor.Udmf then
    // the scripted doors of the other games play the sound number kept in the sector
    TSoundRoutines.S_StartSound(@LSector.soundorg, LSector.seqType)
  else
    case ASound of
      TDoorSound.Open:
{$IFDEF STRIFE}
        TSoundRoutines.S_StartSound(@LSector.soundorg, AState.OpenSound);
{$ELSE}
        TSoundRoutines.S_StartSound(@LSector.soundorg, Ord(sfx_doropn));
{$ENDIF}
      TDoorSound.Close:
{$IFDEF STRIFE}
        TSoundRoutines.S_StartSound(@LSector.soundorg, AState.CloseSound);
{$ELSE}
        TSoundRoutines.S_StartSound(@LSector.soundorg, Ord(sfx_dorcls));
{$ENDIF}
{$IFNDEF HERETIC}
      TDoorSound.BlazeOpen:
        TSoundRoutines.S_StartSound(@LSector.soundorg, Ord(sfx_bdopn));
      TDoorSound.BlazeClose:
        TSoundRoutines.S_StartSound(@LSector.soundorg, Ord(sfx_bdcls));
{$ENDIF}
    end;
{$ENDIF}
end;

procedure TEngineDoorHost.Stop(ASector: Pointer);
var
  LSector: Psector_t;
begin
  LSector := Psector_t(ASector);
{$IFDEF HEXEN}
  TSoundSequenceRoutines.S_StopSequence(Pmobj_t(@LSector.soundorg));
{$ELSE}
  TSoundRoutines.S_StopSound(Pmobj_t(@LSector.soundorg));
{$ENDIF}
end;

function TEngineDoorHost.LowestCeilingSurrounding(ASector: Pointer): Integer;
begin
  Result := TSpecBaseRoutines.P_FindLowestCeilingSurrounding(Psector_t(ASector));
end;

function TEngineDoorHost.LowestFloorSurrounding(ASector: Pointer): Integer;
begin
  Result := TSpecBaseRoutines.P_FindLowestFloorSurrounding(Psector_t(ASector));
end;

function TEngineDoorHost.HighestFloorSurrounding(ASector: Pointer): Integer;
begin
  Result := TSpecBaseRoutines.P_FindHighestFloorSurrounding(Psector_t(ASector));
end;

function TEngineDoorHost.GetCompatibilityMode: Boolean;
begin
{$IFDEF HEXEN}
  Result := False;
{$ELSE}
  Result := TGameSession.CompatibilityMode;
{$ENDIF}
end;

end.
