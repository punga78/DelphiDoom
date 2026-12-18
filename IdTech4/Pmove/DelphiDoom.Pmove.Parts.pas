{******************************************************************************}
{                                                                              }
{  DelphiDoom: pmove library - the parts of the movement, assembled            }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): bg_pmove.c and  }
{  bg_slidemove.c. Copyright (C) 1999-2005 Id Software, Inc. This unit is      }
{  derived from the Quake III Arena source code and is therefore available     }
{  under the GNU General Public License, version 2 or (at your option) any     }
{  later version.                                                              }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Pmove.Parts;

interface

uses
  System.SysUtils, DelphiDoom.Pmove.State, DelphiDoom.Pmove.Events, DelphiDoom.Pmove.Physics,
  DelphiDoom.Pmove.Slider, DelphiDoom.Pmove.Body, DelphiDoom.Pmove.Ground, DelphiDoom.Pmove.AirMover,
  DelphiDoom.Pmove.WaterMover, DelphiDoom.Pmove.FlyMover, DelphiDoom.Pmove.WalkMover, DelphiDoom.Pmove.Weapon,
  DelphiDoom.Pmove.Footsteps;

type
  /// <summary>
  ///   The classes the functions of bg_pmove.c became, built on one state and freed together (they are plain
  ///   objects, not reference counted: they share the state and refer to each other)
  /// </summary>
  TPmoveParts = class
  strict private
    FEvents: TPmoveEvents;
    FPhysics: TPmovePhysics;
    FSlider: TPmoveSlider;
    FBody: TPmoveBody;
    FGround: TPmoveGround;
    FAir: TPmoveAirMover;
    FWater: TPmoveWaterMover;
    FFly: TPmoveFlyMover;
    FWalk: TPmoveWalkMover;
    FWeapon: TPmoveWeapon;
    FFootsteps: TPmoveFootsteps;
  public
    /// <summary>
    ///   Builds every part of the movement on AState and wires them together (events, physics, slider,
    ///   mover kinds, weapon, footsteps).
    /// </summary>
    constructor Create(const AState: TPmoveState);
    destructor Destroy; override;
    /// <summary>Water level and size of the player box (PM_SetWaterLevel, PM_CheckDuck).</summary>
    property Body: TPmoveBody read FBody;
    /// <summary>Ground trace and landing (PM_GroundTrace).</summary>
    property Ground: TPmoveGround read FGround;
    /// <summary>Movement while not on the ground, and the grapple pull.</summary>
    property Air: TPmoveAirMover read FAir;
    /// <summary>Swimming and the water jump.</summary>
    property Water: TPmoveWaterMover read FWater;
    /// <summary>Flight, spectator and noclip movement.</summary>
    property Fly: TPmoveFlyMover read FFly;
    /// <summary>
    ///   Movement on the ground (jumps, walking, ducking), choosing water or air movement when needed.
    /// </summary>
    property Walk: TPmoveWalkMover read FWalk;
    /// <summary>Weapon change, firing times, ammo and holdable items.</summary>
    property Weapon: TPmoveWeapon read FWeapon;
    /// <summary>The step cycle, step sounds and water enter/leave events.</summary>
    property Footsteps: TPmoveFootsteps read FFootsteps;
  end;

implementation

uses
  DelphiDoom.Pmove.Intf;

constructor TPmoveParts.Create(const AState: TPmoveState);
begin
  inherited Create;
  FEvents := TPmoveEvents.Create(AState);
  FPhysics := TPmovePhysics.Create(AState);
  FSlider := TPmoveSlider.Create(AState, FEvents);
  FBody := TPmoveBody.Create(AState);
  FGround := TPmoveGround.Create(AState, FEvents);
  FAir := TPmoveAirMover.Create(AState, FPhysics, FSlider);
  FWater := TPmoveWaterMover.Create(AState, FPhysics, FSlider);
  FFly := TPmoveFlyMover.Create(AState, FPhysics, FSlider);
  FWalk := TPmoveWalkMover.Create(AState, FEvents, FPhysics, FSlider, FWater as IPmoveWaterMovement,
    FAir as IPmoveMovement);
  FWeapon := TPmoveWeapon.Create(AState, FEvents);
  FFootsteps := TPmoveFootsteps.Create(AState, FEvents, FGround);
end;

destructor TPmoveParts.Destroy;
begin
  FFootsteps.Free;
  FWeapon.Free;
  FWalk.Free;
  FFly.Free;
  FWater.Free;
  FAir.Free;
  FGround.Free;
  FBody.Free;
  FSlider.Free;
  FPhysics.Free;
  FEvents.Free;
  inherited Destroy;
end;

end.
