{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the muzzle flash lights of idWeapon       }
{                                                                              }
{  Port of Doom 3 (id Software): game\Weapon.cpp (the muzzle flash render      }
{  lights of GetWeaponDef, UpdateFlashPosition, MuzzleFlashLight, the removal  }
{  and the update of PresentWeapon, the free of Clear, the traces of           }
{  AlertMonsters, Event_SetLightParm, the lights of Save and Restore). The     }
{  muzzle flash models, the gui light and the nozzle glow are not ported.      }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.WeaponFlashLight;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Scanner.IdDict, DelphiDoom.D3Render.Types, DelphiDoom.D3Render.Defs.Intf,
  DelphiDoom.D3Game.Missile.Intf, DelphiDoom.D3Game.WeaponFlash.Types, DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   muzzleFlash and worldMuzzleFlash of idWeapon: two render lights (the one of the view, seen only by the
  ///   player, and the one of the world model, hidden to him) that a shot turns on for <c>flashTime</c> and that
  ///   follow the gun while they are on
  /// </summary>
  TD3WeaponFlashLight = class
  strict private
    FShotWorld: ID3ShotWorld;
    FMuzzleFlash: TD3RenderLightParms;
    FWorldMuzzleFlash: TD3RenderLightParms;
    FFlashTime: Integer;
    FMuzzleFlashEnd: Integer;
    FMuzzleFlashHandle: Integer;
    FWorldMuzzleFlashHandle: Integer;
    FAdded: Integer;
    FFreed: Integer;
    procedure UpdateFlashPosition(const APlacement: TD3FlashPlacement);
  public
    /// <summary>The trace of UpdateFlashPosition goes through <c>AShotWorld</c></summary>
    constructor Create(const AShotWorld: ID3ShotWorld);
    /// <summary>
    ///   The muzzle flash of idWeapon::GetWeaponDef: <c>mtr_flashShader</c>, <c>flashPointLight</c>,
    ///   <c>flashColor</c>, <c>flashRadius</c> (0: no light), <c>flashTime</c>, <c>flashTarget</c>, <c>flashUp</c>,
    ///   <c>flashRight</c>; the ids of the lights from the entity number of the owner
    /// </summary>
    procedure ReadWeaponDef(const AWeaponDef: TIdDict; const AOwnerNumber: Integer);
    /// <summary>
    ///   The part of idWeapon::Clear: the lights go (<c>ADefs</c> nil: there is no render world) and the flash of
    ///   the weapon def is forgotten
    /// </summary>
    procedure Clear(const ADefs: ID3RenderDefs);
    /// <summary>
    ///   idWeapon::MuzzleFlashLight: nothing without a light (<c>flashRadius</c> 0, the light not on) or without the
    ///   joint <c>flash</c> on the view model; else the lights are placed, take the time and the diversity of the
    ///   shot and are added (or updated) until <c>flashTime</c> from now
    /// </summary>
    procedure MuzzleFlashLight(const ADefs: ID3RenderDefs; const AHasViewJoint, ALightOn: Boolean;
      const ATime: Integer; const ADiversity: Single; const APlacement: TD3FlashPlacement);
    /// <summary>
    ///   The lights of idWeapon::PresentWeapon: they go when the time is over (and the light is not on) or the
    ///   weapon is hidden, else they follow the gun
    /// </summary>
    procedure Present(const ADefs: ID3RenderDefs; const AHidden, ALightOn: Boolean; const ATime: Integer;
      const APlacement: TD3FlashPlacement);
    /// <summary>The <c>flashlight( 0 )</c> of idWeapon::Event_Flashlight: the light goes at the next present</summary>
    procedure EndFlash;
    /// <summary>
    ///   idWeapon::Event_SetLightParm: the shader parm of the two lights (an index out of 0..11 is the caller's
    ///   error)
    /// </summary>
    procedure SetLightParm(const AIndex: Integer; const AValue: Single);
    /// <summary>idWeapon::Event_GetLightParm: the shader parm of the light of the view</summary>
    function GetLightParm(const AIndex: Integer): Single;
    /// <summary>
    ///   One of the two traces of idWeapon::AlertMonsters from the light of the view (<c>CONTENTS_OPAQUE |
    ///   MASK_SHOT_RENDERMODEL | CONTENTS_FLASHLIGHT_TRIGGER</c>, passing the owner): 0 to the target of the light, 1
    ///   to the same point jittered along its right and up vectors by <c>idMath::Sin16</c> of the time
    /// </summary>
    function AlertTrace(const AIndex, ATime: Integer; const AOwner: TObject): TD3ShotTrace;
    /// <summary>
    ///   The part of idWeapon::Save of the flash that a shot or the flashlight changes: muzzleFlashEnd, whether the
    ///   two lights are in the render world (muzzleFlashHandle, worldMuzzleFlashHandle) and then their place, axis
    ///   and shader parms (WriteRenderLight; also a parm of Event_SetLightParm). The rest of the lights, flashTime
    ///   and the ids come from the weapon def again
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>
    ///   The restore of <c>SaveTo</c> after the weapon def was read again: the lights that were on are added to the
    ///   render world (<c>ADefs</c> nil: there is none, the handles stay off)
    /// </summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame; const ADefs: ID3RenderDefs);
    /// <summary>muzzleFlashHandle (-1: off)</summary>
    property MuzzleFlashHandle: Integer read FMuzzleFlashHandle;
    /// <summary>The definitions added to the render world (a count for the summaries, not in the original)</summary>
    property Added: Integer read FAdded;
    /// <summary>The definitions freed (a count for the summaries, not in the original)</summary>
    property Freed: Integer read FFreed;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Math, DelphiDoom.MathCore.Float.Mat3,
  DelphiDoom.Collision.Types, DelphiDoom.Geometry.Vec3,
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.ClipConvert;

const
  // SEC2MS and MS2SEC
  SEC_TO_MS: Single = 1000.0;
  MS_TO_SEC: Single = 0.001;
  // LIGHTID_WORLD_MUZZLE_FLASH and LIGHTID_VIEW_MUZZLE_FLASH of Weapon.h
  D3_LIGHTID_WORLD_MUZZLE_FLASH = 1;
  D3_LIGHTID_VIEW_MUZZLE_FLASH = 100;
  // SHADERPARM_TIMESCALE and SHADERPARM_DIVERSITY of RenderWorld.h
  D3_SHADERPARM_TIMESCALE = 3;
  D3_SHADERPARM_DIVERSITY = 5;
  MASK_SHOT_RENDERMODEL = CONTENTS_SOLID or CONTENTS_RENDERMODEL;
  FLASH_BACK: Single = 16;
  FLASH_AHEAD: Single = 8;

constructor TD3WeaponFlashLight.Create(const AShotWorld: ID3ShotWorld);
begin
  inherited Create;
  if not Assigned(AShotWorld) then
    raise EArgumentNilException.Create('AShotWorld');
  FShotWorld := AShotWorld;
  FMuzzleFlashHandle := -1;
  FWorldMuzzleFlashHandle := -1;
  FFlashTime := 250;
end;

procedure TD3WeaponFlashLight.ReadWeaponDef(const AWeaponDef: TIdDict; const AOwnerNumber: Integer);
var
  LColor: TIdVec3;
  LRadius: Single;
  LTarget: TIdVec3;
begin
  LColor := AWeaponDef.GetVector('flashColor', '0 0 0');
  // if 0, no light will spawn
  LRadius := AWeaponDef.GetInt('flashRadius');
  FFlashTime := TIdMath.FtoiFast(AWeaponDef.GetFloat('flashTime', '0.25') * SEC_TO_MS);

  FMuzzleFlash := Default(TD3RenderLightParms);
  FMuzzleFlash.LightId := D3_LIGHTID_VIEW_MUZZLE_FLASH + AOwnerNumber;
  FMuzzleFlash.AllowLightInViewId := AOwnerNumber + 1;
  FMuzzleFlash.PointLight := AWeaponDef.GetBool('flashPointLight', '1');
  // FindMaterial( shader, false ): the render world takes the default light of an empty name
  FMuzzleFlash.Shader := AWeaponDef.GetString('mtr_flashShader');
  FMuzzleFlash.ShaderParms[D3_SHADERPARM_RED] := LColor.X;
  FMuzzleFlash.ShaderParms[D3_SHADERPARM_GREEN] := LColor.Y;
  FMuzzleFlash.ShaderParms[D3_SHADERPARM_BLUE] := LColor.Z;
  FMuzzleFlash.ShaderParms[D3_SHADERPARM_TIMESCALE] := 1.0;
  FMuzzleFlash.LightRadius := TD3ClipConvert.ToGeo(TIdVec3.Create(LRadius, LRadius, LRadius));
  if not FMuzzleFlash.PointLight then
  begin
    LTarget := AWeaponDef.GetVector('flashTarget');
    FMuzzleFlash.Target := TD3ClipConvert.ToGeo(LTarget);
    FMuzzleFlash.Up := TD3ClipConvert.ToGeo(AWeaponDef.GetVector('flashUp'));
    FMuzzleFlash.Right := TD3ClipConvert.ToGeo(AWeaponDef.GetVector('flashRight'));
    FMuzzleFlash.EndPoint := TD3ClipConvert.ToGeo(LTarget);
  end;

  // the world muzzle flash is the same, just positioned differently
  FWorldMuzzleFlash := FMuzzleFlash;
  FWorldMuzzleFlash.SuppressLightInViewId := AOwnerNumber + 1;
  FWorldMuzzleFlash.AllowLightInViewId := 0;
  FWorldMuzzleFlash.LightId := D3_LIGHTID_WORLD_MUZZLE_FLASH + AOwnerNumber;
end;

procedure TD3WeaponFlashLight.Clear(const ADefs: ID3RenderDefs);
begin
  if Assigned(ADefs) then
  begin
    if FMuzzleFlashHandle <> -1 then
    begin
      ADefs.FreeLightDef(FMuzzleFlashHandle);
      Inc(FFreed);
    end;
    if FWorldMuzzleFlashHandle <> -1 then
    begin
      ADefs.FreeLightDef(FWorldMuzzleFlashHandle);
      Inc(FFreed);
    end;
  end;
  FMuzzleFlashHandle := -1;
  FWorldMuzzleFlashHandle := -1;
  FMuzzleFlash := Default(TD3RenderLightParms);
  FWorldMuzzleFlash := Default(TD3RenderLightParms);
  FFlashTime := 250;
  FMuzzleFlashEnd := 0;
end;

procedure TD3WeaponFlashLight.SaveTo(const ASave: ID3SaveGame);

  procedure SaveLight(const AParms: TD3RenderLightParms);
  var
    LParm: Integer;
  begin
    ASave.WriteVec3(TD3ClipConvert.ToId(AParms.Origin));
    ASave.WriteMat3(TD3ClipConvert.ToId(AParms.Axis));
    for LParm := Low(AParms.ShaderParms) to High(AParms.ShaderParms) do
      ASave.WriteFloat(AParms.ShaderParms[LParm]);
  end;

begin
  ASave.WriteInt(FMuzzleFlashEnd);
  ASave.WriteBool(FMuzzleFlashHandle <> -1);
  // the time offset and the diversity of the last shot, and where the lights were put
  SaveLight(FMuzzleFlash);
  SaveLight(FWorldMuzzleFlash);
end;

procedure TD3WeaponFlashLight.RestoreFrom(const ARestore: ID3RestoreGame; const ADefs: ID3RenderDefs);

  procedure RestoreLight(var AParms: TD3RenderLightParms);
  var
    LParm: Integer;
  begin
    AParms.Origin := TD3ClipConvert.ToGeo(ARestore.ReadVec3);
    AParms.Axis := TD3ClipConvert.ToGeo(ARestore.ReadMat3);
    for LParm := Low(AParms.ShaderParms) to High(AParms.ShaderParms) do
      AParms.ShaderParms[LParm] := ARestore.ReadFloat;
  end;

var
  LOn: Boolean;
begin
  FMuzzleFlashEnd := ARestore.ReadInt;
  LOn := ARestore.ReadBool;
  RestoreLight(FMuzzleFlash);
  RestoreLight(FWorldMuzzleFlash);
  // the weapon of the map populated again has no light in the render world
  if LOn and Assigned(ADefs) and (FMuzzleFlashHandle = -1) then
  begin
    FMuzzleFlashHandle := ADefs.AddLightDef(FMuzzleFlash);
    FWorldMuzzleFlashHandle := ADefs.AddLightDef(FWorldMuzzleFlash);
    Inc(FAdded, 2);
  end;
end;

procedure TD3WeaponFlashLight.UpdateFlashPosition(const APlacement: TD3FlashPlacement);
var
  LOrigin: TIdVec3;
  LStart: TIdVec3;
  LEnd: TIdVec3;
  LTrace: TD3ShotTrace;
begin
  // the flash has an explicit joint for locating it
  LOrigin := APlacement.ViewOrigin;
  FMuzzleFlash.Axis := TD3ClipConvert.ToGeo(APlacement.ViewAxis);

  // if the desired point is inside or very close to a wall, back it up until it is clear
  LStart := LOrigin - APlacement.PlayerViewAxis.Rows[0] * FLASH_BACK;
  LEnd := LOrigin + APlacement.PlayerViewAxis.Rows[0] * FLASH_AHEAD;
  LTrace := FShotWorld.Translation(LStart, LEnd, nil, TIdMat3.Identity, MASK_SHOT_RENDERMODEL, APlacement.Owner);
  // be at least 8 units away from a solid
  FMuzzleFlash.Origin := TD3ClipConvert.ToGeo(LTrace.EndPos - APlacement.PlayerViewAxis.Rows[0] * FLASH_AHEAD);

  // put the world muzzle flash on the end of the joint, no matter what
  FWorldMuzzleFlash.Origin := TD3ClipConvert.ToGeo(APlacement.WorldOrigin);
  FWorldMuzzleFlash.Axis := TD3ClipConvert.ToGeo(APlacement.WorldAxis);
end;

procedure TD3WeaponFlashLight.MuzzleFlashLight(const ADefs: ID3RenderDefs; const AHasViewJoint, ALightOn: Boolean;
  const ATime: Integer; const ADiversity: Single; const APlacement: TD3FlashPlacement);
begin
  // g_muzzleFlash is on
  if (not ALightOn) and (FMuzzleFlash.LightRadius.X = 0) then
    Exit;

  if not AHasViewJoint then
    Exit;

  UpdateFlashPosition(APlacement);

  // these will be different each fire
  FMuzzleFlash.ShaderParms[D3_SHADERPARM_TIMEOFFSET] := -(ATime * MS_TO_SEC);
  FMuzzleFlash.ShaderParms[D3_SHADERPARM_DIVERSITY] := ADiversity;

  FWorldMuzzleFlash.ShaderParms[D3_SHADERPARM_TIMEOFFSET] := -(ATime * MS_TO_SEC);
  FWorldMuzzleFlash.ShaderParms[D3_SHADERPARM_DIVERSITY] := ADiversity;

  // the light will be removed at this time
  FMuzzleFlashEnd := ATime + FFlashTime;

  if not Assigned(ADefs) then
    Exit;
  if FMuzzleFlashHandle <> -1 then
  begin
    ADefs.UpdateLightDef(FMuzzleFlashHandle, FMuzzleFlash);
    ADefs.UpdateLightDef(FWorldMuzzleFlashHandle, FWorldMuzzleFlash);
  end
  else
  begin
    FMuzzleFlashHandle := ADefs.AddLightDef(FMuzzleFlash);
    FWorldMuzzleFlashHandle := ADefs.AddLightDef(FWorldMuzzleFlash);
    Inc(FAdded, 2);
  end;
end;

procedure TD3WeaponFlashLight.Present(const ADefs: ID3RenderDefs; const AHidden, ALightOn: Boolean;
  const ATime: Integer; const APlacement: TD3FlashPlacement);
begin
  if not Assigned(ADefs) then
    Exit;

  // remove the muzzle flash light when it's done
  if ((not ALightOn) and (ATime >= FMuzzleFlashEnd)) or AHidden then
  begin
    if FMuzzleFlashHandle <> -1 then
    begin
      ADefs.FreeLightDef(FMuzzleFlashHandle);
      FMuzzleFlashHandle := -1;
      Inc(FFreed);
    end;
    if FWorldMuzzleFlashHandle <> -1 then
    begin
      ADefs.FreeLightDef(FWorldMuzzleFlashHandle);
      FWorldMuzzleFlashHandle := -1;
      Inc(FFreed);
    end;
  end;

  // update the muzzle flash light, so it moves with the gun
  if FMuzzleFlashHandle <> -1 then
  begin
    UpdateFlashPosition(APlacement);
    ADefs.UpdateLightDef(FMuzzleFlashHandle, FMuzzleFlash);
    ADefs.UpdateLightDef(FWorldMuzzleFlashHandle, FWorldMuzzleFlash);
  end;
end;

procedure TD3WeaponFlashLight.EndFlash;
begin
  FMuzzleFlashEnd := 0;
end;

procedure TD3WeaponFlashLight.SetLightParm(const AIndex: Integer; const AValue: Single);
begin
  FMuzzleFlash.ShaderParms[AIndex] := AValue;
  FWorldMuzzleFlash.ShaderParms[AIndex] := AValue;
end;

function TD3WeaponFlashLight.GetLightParm(const AIndex: Integer): Single;
begin
  Result := FMuzzleFlash.ShaderParms[AIndex];
end;

function TD3WeaponFlashLight.AlertTrace(const AIndex, ATime: Integer; const AOwner: TObject): TD3ShotTrace;
const
  MASK_FLASHLIGHT = CONTENTS_OPAQUE or MASK_SHOT_RENDERMODEL or CONTENTS_FLASHLIGHT_TRIGGER;
  JITTER_RIGHT: Single = 31.34;
  JITTER_UP: Single = 12.17;
var
  LOrigin: TIdVec3;
  LAxis: TIdMat3;
  LEnd: TIdVec3;
  LSeconds: Single;
begin
  LOrigin := TD3ClipConvert.ToId(FMuzzleFlash.Origin);
  LAxis := TD3ClipConvert.ToId(FMuzzleFlash.Axis);
  LEnd := LOrigin + LAxis * TD3ClipConvert.ToId(FMuzzleFlash.Target);
  if AIndex <> 0 then
  begin
    // jitter the trace to try to catch cases where a trace down the center doesn't hit the monster
    LSeconds := ATime * MS_TO_SEC;
    LEnd := LEnd + LAxis * TD3ClipConvert.ToId(FMuzzleFlash.Right) * TIdMath.Sin16(LSeconds * JITTER_RIGHT);
    LEnd := LEnd + LAxis * TD3ClipConvert.ToId(FMuzzleFlash.Up) * TIdMath.Sin16(LSeconds * JITTER_UP);
  end;
  Result := FShotWorld.Translation(LOrigin, LEnd, nil, TIdMat3.Identity, MASK_FLASHLIGHT, AOwner);
end;

end.
