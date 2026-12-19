{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the specials of the sectors, for the scripts           }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.Script.SectorSpecials;

interface

uses
  DelphiDoom.ScriptHost.SectorSpecials.Intf,
  DelphiDoom.ScriptHost.SectorSpecials.Types;

type
  /// <summary>
  ///   The gateway of the script classes to the specials of the map (the EVH_* of udmf_*, the
  ///   polyobjects of po_man, the lightning of udmf_spec or p_anim). The only class of the
  ///   scripts of sector specials that knows the types of the engine; it was in psi_map.pas
  /// </summary>
  TEngineScriptSectorSpecials = class(TInterfacedObject, IScriptSectorSpecials)
  public
    /// <summary>
    ///   Starts the ceiling special of kind AKind with the special arguments AArguments by calling EVH_DoCeiling with
    ///   no line; the kind is translated to the engine ceiling type. Returns whether a ceiling was started.
    /// </summary>
    function DoCeiling(var AArguments: TScriptSpecialArguments; const AKind: TScriptCeilingKind): Boolean;
    /// <summary>
    ///   Stops the crushing ceilings selected by AArguments (EVH_CeilingCrushStop with no line). Returns the result
    ///   of the engine call.
    /// </summary>
    function CeilingCrushStop(var AArguments: TScriptSpecialArguments): Boolean;
    /// <summary>
    ///   Starts the door special of kind AKind with the arguments AArguments (tag, speed, wait) by calling EVH_DoDoor
    ///   with no line. Returns whether a door was started.
    /// </summary>
    function DoDoor(var AArguments: TScriptSpecialArguments; const AKind: TScriptDoorKind): Boolean;
    /// <summary>
    ///   Starts the floor special of kind AKind with the arguments AArguments by calling EVH_DoFloor with no line;
    ///   the kind is translated to the engine floor type. Returns whether a floor was started.
    /// </summary>
    function DoFloor(var AArguments: TScriptSpecialArguments; const AKind: TScriptFloorKind): Boolean;
    /// <summary>
    ///   Moves the floor and the ceiling of the sectors selected by AArguments together (EVH_DoFloorAndCeiling),
    ///   raising them when ARaise is True and lowering them otherwise.
    /// </summary>
    function DoFloorAndCeiling(var AArguments: TScriptSpecialArguments; const ARaise: Boolean): Boolean;
    /// <summary>
    ///   Stops the crushing floors selected by AArguments (EVH_FloorCrushStop with no line). Returns the result of
    ///   the engine call.
    /// </summary>
    function FloorCrushStop(var AArguments: TScriptSpecialArguments): Boolean;
    /// <summary>
    ///   Starts the floor waggle effect (EVH_StartFloorWaggle) on the sectors with tag ATag, with the amplitude,
    ///   frequency and offset given and for ATime tics. Returns whether it started.
    /// </summary>
    function StartFloorWaggle(const ATag, AAmplitude, AFrequency, AOffset, ATime: Integer): Boolean;
    /// <summary>
    ///   Starts the light special of kind AKind with the arguments AArguments (EVH_SpawnLight with no line); the kind
    ///   is translated to the engine light type. Returns whether a light effect was started.
    /// </summary>
    function SpawnLight(var AArguments: TScriptSpecialArguments; const AKind: TScriptLightKind): Boolean;
    /// <summary>
    ///   Forces a lightning flash that lasts ATics tics: P_ForceLightning of p_anim in Hexen, of udmf_spec in the
    ///   other games.
    /// </summary>
    procedure ForceLightning(const ATics: Integer);
    /// <summary>
    ///   Raises a pillar in the sectors selected by AArguments (EVH_BuildPillar); ACrush says whether things in the
    ///   way are crushed. Returns whether a pillar was started.
    /// </summary>
    function BuildPillar(var AArguments: TScriptSpecialArguments; const ACrush: Boolean): Boolean;
    /// <summary>
    ///   Opens the pillars of the sectors selected by AArguments (EVH_OpenPillar). Returns whether it started.
    /// </summary>
    function OpenPillar(var AArguments: TScriptSpecialArguments): Boolean;
    /// <summary>
    ///   Starts the platform special of kind AKind with the arguments AArguments (EVH_DoPlat with no line and amount
    ///   0); the kind is translated to the engine platform type. Returns whether a platform was started.
    /// </summary>
    function DoPlat(var AArguments: TScriptSpecialArguments; const AKind: TScriptPlatKind): Boolean;
    /// <summary>
    ///   Opens the polyobject door selected by AArguments, sliding or swinging according to AKind (EVH_OpenPolyDoor
    ///   of po_man). Returns whether it started.
    /// </summary>
    function OpenPolyDoor(var AArguments: TScriptSpecialArguments; const AKind: TScriptPolyDoorKind): Boolean;
    /// <summary>
    ///   Moves the polyobject selected by AArguments (EVH_MovePoly); ATimesEight multiplies the distance by eight and
    ///   AOverride lets the move override one in progress. Returns whether it started.
    /// </summary>
    function MovePoly(var AArguments: TScriptSpecialArguments; const ATimesEight, AOverride: Boolean): Boolean;
    /// <summary>
    ///   Rotates the polyobject selected by AArguments in direction ADirection (EVH_RotatePoly); AOverride lets the
    ///   rotation override one in progress. Returns whether it started.
    /// </summary>
    function RotatePoly(var AArguments: TScriptSpecialArguments; const ADirection: Integer;
      const AOverride: Boolean): Boolean;
  end;

implementation

uses
  System.SysUtils,
  p_spec_h,
  p_spec,
{$IFDEF HEXEN}
  p_anim,
{$ELSE}
  udmf_spec,
{$ENDIF}
  po_man,
  udmf_ceilng,
  udmf_doors,
  udmf_floor,
  udmf_lights,
  udmf_plats;

const
  CEILING_KINDS: array[TScriptCeilingKind] of ceiling_e = (
    CLEV_CRUSHANDRAISE,
    CLEV_CRUSHRAISEANDSTAY,
    CLEV_LOWERANDCRUSH,
    CLEV_LOWERBYVALUE,
    CLEV_LOWERBYVALUETIMES8,
    CLEV_LOWERTOFLOOR,
    CLEV_LOWERTOMAXFLOOR,
    CLEV_LOWERTOLOWEST,
    CLEV_MOVETOVALUEANDCRUSH,
    CLEV_MOVETOVALUE,
    CLEV_MOVETOVALUETIMES8,
    CLEV_RAISEBYVALUE,
    CLEV_RAISEBYVALUETIMES8,
    CLEV_RAISETOHIGHESTFLOOR,
    CLEV_RAISETOHIGHEST
  );

  DOOR_KINDS: array[TScriptDoorKind] of vldoor_e = (
    DREV_CLOSE,
    DREV_CLOSEWAITTHENOPEN,
    DREV_OPEN,
    DREV_NORMAL
  );

  FLOOR_KINDS: array[TScriptFloorKind] of floor_e = (
    FLEV_LOWERFLOORBYVALUE,
    FLEV_LOWERBYVALUETIMES8,
    FLEV_LOWERFLOORTOHIGHEST,
    FLEV_LOWERFLOORTOLOWESTCEILING,
    FLEV_LOWERFLOORTOLOWEST,
    FLEV_LOWERFLOOR,
    FLEV_MOVETOVALUE,
    FLEV_MOVETOVALUETIMES8,
    FLEV_RAISEFLOORCRUSHDOOM,
    FLEV_RAISEFLOORCRUSH,
    FLEV_RAISETOTEXTURE,
    FLEV_RAISEFLOORBYVALUE,
    FLEV_RAISEFLOORBYVALUETIMES8,
    FLEV_RAISETIMES8INSTANT,
    FLEV_LOWERTIMES8INSTANT,
    FLEV_RAISETOCEILING,
    FLEV_RAISEFLOOR,
    FLEV_RAISETOLOWESTCEILING,
    FLEV_RAISEFLOORTONEAREST,
    FLEV_FLOORTOCEILINGINSTANT
  );

  LIGHT_KINDS: array[TScriptLightKind] of lighttype_t = (
    LITE_CHANGETOVALUE,
    LITE_FADE,
    LITE_FLICKER,
    LITE_GLOW,
    LITE_LOWERBYVALUE,
    LITE_MAXNEIGHTBOR,
    LITE_MINNEIGHTBOR,
    LITE_RAISEBYVALUE,
    LITE_STROBE,
    LITE_STROBEDOOM
  );

  PLAT_KINDS: array[TScriptPlatKind] of plattype_e = (
    PLAT_DOWNBYVALUEWAITUPSTAY,
    PLAT_DOWNWAITUPSTAY,
    PLAT_DOWNWAITUPSTAYLIP,
    PLAT_PERPETUALRAISE,
    PLAT_PERPETUALRAISELIP,
    PLAT_UPBYVALUEWAITDOWNSTAY,
    PLAT_UPNEARESTWAITDOWNSTAY,
    PLAT_UPWAITDOWNSTAY
  );

  POLYDOOR_KINDS: array[TScriptPolyDoorKind] of podoortype_t = (
    PODOOR_SLIDE,
    PODOOR_SWING
  );

{ TEngineScriptSectorSpecials }

function TEngineScriptSectorSpecials.DoCeiling(var AArguments: TScriptSpecialArguments;
  const AKind: TScriptCeilingKind): Boolean;
begin
  Result := TUdmfCeilingRoutines.EVH_DoCeiling(nil, @AArguments, CEILING_KINDS[AKind]);
end;

function TEngineScriptSectorSpecials.CeilingCrushStop(var AArguments: TScriptSpecialArguments): Boolean;
begin
  Result := TUdmfCeilingRoutines.EVH_CeilingCrushStop(nil, @AArguments);
end;

function TEngineScriptSectorSpecials.DoDoor(var AArguments: TScriptSpecialArguments;
  const AKind: TScriptDoorKind): Boolean;
begin
  Result := TUdmfDoorRoutines.EVH_DoDoor(nil, @AArguments, DOOR_KINDS[AKind]);
end;

function TEngineScriptSectorSpecials.DoFloor(var AArguments: TScriptSpecialArguments;
  const AKind: TScriptFloorKind): Boolean;
begin
  Result := TUdmfFloorRoutines.EVH_DoFloor(nil, @AArguments, FLOOR_KINDS[AKind]);
end;

function TEngineScriptSectorSpecials.DoFloorAndCeiling(var AArguments: TScriptSpecialArguments;
  const ARaise: Boolean): Boolean;
begin
  Result := TUdmfFloorRoutines.EVH_DoFloorAndCeiling(nil, @AArguments, ARaise);
end;

function TEngineScriptSectorSpecials.FloorCrushStop(var AArguments: TScriptSpecialArguments): Boolean;
begin
  Result := TUdmfFloorRoutines.EVH_FloorCrushStop(nil, @AArguments);
end;

function TEngineScriptSectorSpecials.StartFloorWaggle(const ATag, AAmplitude, AFrequency, AOffset,
  ATime: Integer): Boolean;
begin
  Result := TUdmfFloorRoutines.EVH_StartFloorWaggle(ATag, AAmplitude, AFrequency, AOffset, ATime);
end;

function TEngineScriptSectorSpecials.SpawnLight(var AArguments: TScriptSpecialArguments;
  const AKind: TScriptLightKind): Boolean;
begin
  Result := TUdmfLightRoutines.EVH_SpawnLight(nil, @AArguments, LIGHT_KINDS[AKind]);
end;

procedure TEngineScriptSectorSpecials.ForceLightning(const ATics: Integer);
begin
{$IFDEF HEXEN}
  THexenAnimationRoutines.P_ForceLightning(ATics);
{$ELSE}
  TUdmfSpecRoutines.P_ForceLightning(ATics);
{$ENDIF}
end;

function TEngineScriptSectorSpecials.BuildPillar(var AArguments: TScriptSpecialArguments;
  const ACrush: Boolean): Boolean;
begin
  Result := TUdmfFloorRoutines.EVH_BuildPillar(nil, @AArguments, ACrush);
end;

function TEngineScriptSectorSpecials.OpenPillar(var AArguments: TScriptSpecialArguments): Boolean;
begin
  Result := TUdmfFloorRoutines.EVH_OpenPillar(nil, @AArguments);
end;

function TEngineScriptSectorSpecials.DoPlat(var AArguments: TScriptSpecialArguments;
  const AKind: TScriptPlatKind): Boolean;
begin
  Result := TUdmfPlatRoutines.EVH_DoPlat(nil, @AArguments, PLAT_KINDS[AKind], 0);
end;

function TEngineScriptSectorSpecials.OpenPolyDoor(var AArguments: TScriptSpecialArguments;
  const AKind: TScriptPolyDoorKind): Boolean;
begin
  Result := TPolyobjRoutines.EVH_OpenPolyDoor(nil, @AArguments, POLYDOOR_KINDS[AKind]);
end;

function TEngineScriptSectorSpecials.MovePoly(var AArguments: TScriptSpecialArguments;
  const ATimesEight, AOverride: Boolean): Boolean;
begin
  Result := TPolyobjRoutines.EVH_MovePoly(nil, @AArguments, ATimesEight, AOverride);
end;

function TEngineScriptSectorSpecials.RotatePoly(var AArguments: TScriptSpecialArguments;
  const ADirection: Integer; const AOverride: Boolean): Boolean;
begin
  Result := TPolyobjRoutines.EVH_RotatePoly(nil, @AArguments, ADirection, AOverride);
end;

end.
