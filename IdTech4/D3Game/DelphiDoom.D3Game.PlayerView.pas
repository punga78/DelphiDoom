{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the first person view of idPlayer         }
{                                                                              }
{  Port of Doom 3 (id Software): game\Player.cpp (DefaultFov, CalcFov, the     }
{  zoomFov and centerView of Think, GetViewPos, CalculateFirstPersonView with  }
{  pm_modelView 0, CalculateViewWeaponPos). It puts together the view angles,  }
{  the bob, the logged accelerations and the feedback of idPlayerView, and the }
{  BFG vision of idPlayerView::SingleView. The third person view, the camera   }
{  of the model, the influences, fxFov and the multiplayer limits are not      }
{  ported.                                                                     }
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
unit DelphiDoom.D3Game.PlayerView;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Angles, DelphiDoom.IdLib.Math.Mat3,
  DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.D3Game.PlayerView.Types, DelphiDoom.D3Game.PlayerView.Angles,
  DelphiDoom.D3Game.PlayerView.Bob, DelphiDoom.D3Game.PlayerView.Accels, DelphiDoom.D3Game.PlayerView.Feedback,
  DelphiDoom.D3Game.PlayerView.Fade, DelphiDoom.D3Game.ViewScreen.Intf;

type
  /// <summary>
  ///   The view of the player in first person: the angles, the bob, the kicks, the eye, the field of view and the
  ///   place of the view weapon, in the order idPlayer::Think computes them
  /// </summary>
  TD3PlayerView = class
  strict private
    FSettings: TD3PlayerViewSettings;
    FAngles: TD3PlayerViewAngles;
    FBob: TD3PlayerViewBob;
    FAccels: TD3PlayerViewAccels;
    FFeedback: TD3PlayerViewFeedback;
    FFade: TD3PlayerViewFade;
    FZoomFov: TD3ViewInterpolate;
    FFirstPersonViewOrigin: TIdVec3;
    FFirstPersonViewAxis: TIdMat3;
    FLargestKick: Single;
    FWeaponPlacements: Integer;
    FLargestGunAngle: Single;
    FBfgVision: Boolean;
    class function LargestAngle(const AAngles: TIdAngles): Single; static;
  public
    /// <summary><c>ARandomInt</c> is gameLocal.random.RandomInt() (the blobs of the damage)</summary>
    constructor Create(const ASettings: TD3PlayerViewSettings; const ARandomInt: TFunc<Integer>);
    destructor Destroy; override;
    /// <summary>idPlayer::DefaultFov: <c>g_fov</c></summary>
    function DefaultFov: Single;
    /// <summary>
    ///   idPlayer::CalcFov: the zoom in progress, else the zoom of the weapon while the button is held (with
    ///   <c>AHonorZoom</c>), else the default, within 1 and 179
    /// </summary>
    function CalcFov(const AHonorZoom: Boolean; const AButtons: Integer; const AHasWeapon: Boolean;
      const AWeaponZoomFov, ATime: Integer): Single;
    /// <summary>
    ///   The part of idPlayer::Think before the controls: the log of the moves, centerView when the mouse look is
    ///   toggled, zoomFov when the zoom is toggled
    /// </summary>
    procedure BeginThink(const AOldCmd, ANewCmd: TD3ViewUsercmd; const AHasWeapon: Boolean;
      const AWeaponZoomFov, ATime: Integer);
    /// <summary>
    ///   The view part of idPlayer::Move: the height of the eye, then idPlayer::BobCycle
    /// </summary>
    procedure Move(const AMotion: TD3PlayerMotion; const AUsercmd: TD3ViewUsercmd; const ASpectating: Boolean;
      const AHealth, ATime, AMsec: Integer);
    /// <summary>idPlayer::GetViewPos: the eye with the bob and the kick (fixed angles and no kick when dead)</summary>
    procedure GetViewPos(const AMotion: TD3PlayerMotion; const AHealth, ATime: Integer; out AOrigin: TIdVec3;
      out AAxis: TIdMat3);
    /// <summary>idPlayer::CalculateFirstPersonView with <c>pm_modelView</c> 0</summary>
    procedure CalculateFirstPersonView(const AMotion: TD3PlayerMotion; const AHealth, ATime: Integer);
    /// <summary>
    ///   idPlayer::CalculateViewWeaponPos: the gun in the first person view, with the lag of the moves and of the
    ///   turns, the bob, the landing and the idle drift (CalculateFirstPersonView must have been called first)
    /// </summary>
    procedure CalculateViewWeaponPos(const AMotion: TD3PlayerMotion; const ATime, AFrameNum: Integer;
      const AOffsets: TD3WeaponViewOffsets; out AOrigin: TIdVec3; out AAxis: TIdMat3);
    /// <summary>The view angles</summary>
    property Angles: TD3PlayerViewAngles read FAngles;
    /// <summary>The bob and the eye</summary>
    property Bob: TD3PlayerViewBob read FBob;
    /// <summary>The logged accelerations</summary>
    property Accels: TD3PlayerViewAccels read FAccels;
    /// <summary>The kicks and the blobs (idPlayerView)</summary>
    property Feedback: TD3PlayerViewFeedback read FFeedback;
    /// <summary>The fade of the view (idPlayerView::Fade, Flash, ScreenFade)</summary>
    property Fading: TD3PlayerViewFade read FFade;
    /// <summary>firstPersonViewOrigin</summary>
    property FirstPersonViewOrigin: TIdVec3 read FFirstPersonViewOrigin;
    /// <summary>firstPersonViewAxis</summary>
    property FirstPersonViewAxis: TIdMat3 read FFirstPersonViewAxis;
    /// <summary>The largest angle of the kick added to the view so far, in degrees (a count for the summaries)</summary>
    property LargestKick: Single read FLargestKick;
    /// <summary>The calls of CalculateViewWeaponPos (a count for the summaries)</summary>
    property WeaponPlacements: Integer read FWeaponPlacements;
    /// <summary>
    ///   The largest angle of the gun against the view so far (bob, turning, idle drift), in degrees (a count for
    ///   the summaries)
    /// </summary>
    property LargestGunAngle: Single read FLargestGunAngle;
    /// <summary>idPlayerView::EnableBFGVision: a beam of a BFG reaches the player</summary>
    procedure EnableBfgVision(const AValue: Boolean);
    /// <summary>
    ///   bfgVision: the screen effect of the BFG is on (idPlayerView::SingleView draws <c>textures/decals/bfgvision</c>
    ///   over the whole screen: DrawBfgVision)
    /// </summary>
    property BfgVision: Boolean read FBfgVision;
    /// <summary>
    ///   The BFG vision of idPlayerView::SingleView, after the hud: with bfgVision on, white and the material
    ///   <c>textures/decals/bfgvision</c> over the 640 x 480 screen; nothing otherwise
    /// </summary>
    procedure DrawBfgVision(const AScreen: ID3ViewScreen);
    /// <summary>
    ///   The view part of idPlayer::Save: the angles, the bob, the logged accelerations, the kicks (idPlayerView),
    ///   zoomFov, the first person view, the three counts of the port, the fade of the view and bfgVision
    /// </summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The restore of <c>SaveTo</c></summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
  end;

implementation

uses
  DelphiDoom.MathCore.Float.Conversions;

const
  MS_TO_SEC: Single = 0.001;
  ZOOM_TIME: Single = 200.0;
  MIN_FOV: Single = 1;
  MAX_FOV: Single = 179;
  DEAD_ROLL: Single = 40;
  DEAD_PITCH: Single = -15;
  // the float literals 0.005f and 0.01f of CalculateViewWeaponPos
  GUN_BOB_SMALL: Single = 0.005;
  GUN_BOB_LARGE: Single = 0.01;
  // declManager->FindMaterial( "textures/decals/bfgvision" ) of idPlayerView, over the 640 x 480 space of the guis
  SBfgVisionMaterial: AnsiString = 'textures/decals/bfgvision';
  SCREEN_WIDTH: Single = 640.0;
  SCREEN_HEIGHT: Single = 480.0;

constructor TD3PlayerView.Create(const ASettings: TD3PlayerViewSettings; const ARandomInt: TFunc<Integer>);
begin
  inherited Create;
  FSettings := ASettings;
  FAngles := TD3PlayerViewAngles.Create(ASettings);
  FBob := TD3PlayerViewBob.Create(ASettings);
  FAccels := TD3PlayerViewAccels.Create;
  FFeedback := TD3PlayerViewFeedback.Create(ASettings, ARandomInt);
  FFade := TD3PlayerViewFade.Create;
  FZoomFov.Init(0, 0, 0, 0);
  FFirstPersonViewAxis := TIdMat3.Identity;
end;

destructor TD3PlayerView.Destroy;
begin
  FFade.Free;
  FFeedback.Free;
  FAccels.Free;
  FBob.Free;
  FAngles.Free;
  inherited Destroy;
end;

procedure TD3PlayerView.SaveTo(const ASave: ID3SaveGame);
begin
  FAngles.SaveTo(ASave);
  FBob.SaveTo(ASave);
  FAccels.SaveTo(ASave);
  FFeedback.SaveTo(ASave);
  FZoomFov.SaveTo(ASave);
  ASave.WriteVec3(FFirstPersonViewOrigin);
  ASave.WriteMat3(FFirstPersonViewAxis);
  ASave.WriteFloat(FLargestKick);
  ASave.WriteInt(FWeaponPlacements);
  ASave.WriteFloat(FLargestGunAngle);
  FFade.SaveTo(ASave);
  ASave.WriteBool(FBfgVision);
end;

procedure TD3PlayerView.EnableBfgVision(const AValue: Boolean);
begin
  FBfgVision := AValue;
end;

procedure TD3PlayerView.DrawBfgVision(const AScreen: ID3ViewScreen);
begin
  if not FBfgVision or not Assigned(AScreen) then
    Exit;
  AScreen.SetColor4(1.0, 1.0, 1.0, 1.0);
  AScreen.DrawStretchPic(0.0, 0.0, SCREEN_WIDTH, SCREEN_HEIGHT, 0.0, 0.0, 1.0, 1.0, SBfgVisionMaterial);
end;

procedure TD3PlayerView.RestoreFrom(const ARestore: ID3RestoreGame);
begin
  FAngles.RestoreFrom(ARestore);
  FBob.RestoreFrom(ARestore);
  FAccels.RestoreFrom(ARestore);
  FFeedback.RestoreFrom(ARestore);
  FZoomFov.RestoreFrom(ARestore);
  FFirstPersonViewOrigin := ARestore.ReadVec3;
  FFirstPersonViewAxis := ARestore.ReadMat3;
  FLargestKick := ARestore.ReadFloat;
  FWeaponPlacements := ARestore.ReadInt;
  FLargestGunAngle := ARestore.ReadFloat;
  FFade.RestoreFrom(ARestore);
  FBfgVision := ARestore.ReadBool;
end;

function TD3PlayerView.DefaultFov: Single;
begin
  Result := FSettings.Fov;
end;

function TD3PlayerView.CalcFov(const AHonorZoom: Boolean; const AButtons: Integer; const AHasWeapon: Boolean;
  const AWeaponZoomFov, ATime: Integer): Single;
begin
  if FZoomFov.IsDone(ATime) then
  begin
    if AHonorZoom and ((AButtons and D3_BUTTON_ZOOM) <> 0) and AHasWeapon then
      Result := AWeaponZoomFov
    else
      Result := DefaultFov;
  end
  else
    Result := FZoomFov.GetCurrentValue(ATime);

  // bound normal viewsize
  if Result < MIN_FOV then
    Result := MIN_FOV
  else if Result > MAX_FOV then
    Result := MAX_FOV;
end;

procedure TD3PlayerView.BeginThink(const AOldCmd, ANewCmd: TD3ViewUsercmd; const AHasWeapon: Boolean;
  const AWeaponZoomFov, ATime: Integer);
begin
  // log movement changes for weapon bobbing effects
  FAccels.LogMovement(AOldCmd, ANewCmd, ATime);

  // freelook centering
  if ((ANewCmd.Buttons xor AOldCmd.Buttons) and D3_BUTTON_MLOOK) <> 0 then
    FAngles.StartCenterView(ATime);

  // zooming
  if ((ANewCmd.Buttons xor AOldCmd.Buttons) and D3_BUTTON_ZOOM) <> 0 then
  begin
    if ((ANewCmd.Buttons and D3_BUTTON_ZOOM) <> 0) and AHasWeapon then
      FZoomFov.Init(ATime, ZOOM_TIME, CalcFov(False, ANewCmd.Buttons, AHasWeapon, AWeaponZoomFov, ATime),
        AWeaponZoomFov)
    else
      FZoomFov.Init(ATime, ZOOM_TIME, FZoomFov.GetCurrentValue(ATime), DefaultFov);
  end;
end;

procedure TD3PlayerView.Move(const AMotion: TD3PlayerMotion; const AUsercmd: TD3ViewUsercmd;
  const ASpectating: Boolean; const AHealth, ATime, AMsec: Integer);
begin
  FBob.UpdateEyeHeight(ASpectating, AHealth, AMotion.IsCrouching);
  FBob.Cycle(AMotion, AUsercmd, FAngles.ViewAngles, ATime, AMsec);
end;

procedure TD3PlayerView.GetViewPos(const AMotion: TD3PlayerMotion; const AHealth, ATime: Integer;
  out AOrigin: TIdVec3; out AAxis: TIdMat3);
var
  LAngles: TIdAngles;
  LKick: TIdAngles;
begin
  // if dead, fix the angle and don't add any kick
  if AHealth <= 0 then
  begin
    LAngles.Yaw := FAngles.ViewAngles.Yaw;
    LAngles.Roll := DEAD_ROLL;
    LAngles.Pitch := DEAD_PITCH;
    AAxis := TIdRotationConversions.AnglesToMat(LAngles);
    AOrigin := FBob.EyePosition(AMotion);
  end
  else
  begin
    AOrigin := FBob.EyePosition(AMotion) + FBob.ViewBob;
    LKick := FFeedback.AngleOffset(ATime);
    if LargestAngle(LKick) > FLargestKick then
      FLargestKick := LargestAngle(LKick);
    LAngles := FAngles.ViewAngles + FBob.ViewBobAngles + LKick;

    AAxis := TIdRotationConversions.AnglesToMat(LAngles) * AMotion.GravityAxis;

    // adjust the origin based on the camera nodal distance (eye distance from neck)
    AOrigin := AOrigin + AMotion.GravityNormal * FSettings.ViewNodalZ;
    AOrigin := AOrigin + (AAxis.Rows[0] * FSettings.ViewNodalX + AAxis.Rows[2] * FSettings.ViewNodalZ);
  end;
end;

procedure TD3PlayerView.CalculateFirstPersonView(const AMotion: TD3PlayerMotion; const AHealth, ATime: Integer);
begin
  // offset for local bobbing and kicks (pm_modelView 0)
  GetViewPos(AMotion, AHealth, ATime, FFirstPersonViewOrigin, FFirstPersonViewAxis);
end;

procedure TD3PlayerView.CalculateViewWeaponPos(const AMotion: TD3PlayerMotion; const ATime, AFrameNum: Integer;
  const AOffsets: TD3WeaponViewOffsets; out AOrigin: TIdVec3; out AAxis: TIdMat3);
var
  LScale: Single;
  LFracSin: Single;
  LAngles: TIdAngles;
  LDelta: Integer;
  LGunPos: TIdVec3;
  LGunOffset: TIdVec3;
  LGravity: TIdVec3;
  LSeconds: Single;
  LSine: Single;
begin
  // these cvars are just for hand tweaking before moving a value to the weapon def
  LGunPos := TIdVec3.Create(FSettings.GunX, FSettings.GunY, FSettings.GunZ);

  // as the player changes direction, the gun will take a small lag
  LGunOffset := FAccels.GunAcceleratingOffset(ATime, AOffsets);
  AOrigin := FFirstPersonViewOrigin + (LGunPos + LGunOffset) * FFirstPersonViewAxis;

  // on odd legs, invert some angles
  if (FBob.BobCycle and 128) <> 0 then
    LScale := -FBob.XySpeed
  else
    LScale := FBob.XySpeed;

  // gun angles from bobbing
  LAngles.Roll := LScale * FBob.BobFracSin * GUN_BOB_SMALL;
  LAngles.Yaw := LScale * FBob.BobFracSin * GUN_BOB_LARGE;
  LAngles.Pitch := FBob.XySpeed * FBob.BobFracSin * GUN_BOB_SMALL;

  // gun angles from turning
  LAngles := LAngles + FAngles.GunTurningOffset(AFrameNum, AOffsets);

  LGravity := AMotion.GravityNormal;

  // drop the weapon when landing after a jump / fall
  LDelta := ATime - FBob.LandTime;
  if LDelta < D3_LAND_DEFLECT_TIME then
    AOrigin := AOrigin - LGravity * (FBob.LandChange * 0.25 * LDelta / D3_LAND_DEFLECT_TIME)
  else if LDelta < D3_LAND_DEFLECT_TIME + D3_LAND_RETURN_TIME then
    AOrigin := AOrigin - LGravity * (FBob.LandChange * 0.25 * (D3_LAND_DEFLECT_TIME + D3_LAND_RETURN_TIME - LDelta) /
      D3_LAND_RETURN_TIME);

  // speed sensitive idle drift
  LScale := FBob.XySpeed + 40.0;
  // sin( float ): the x87 fsin of a float, rounded to a float
  LSeconds := ATime * MS_TO_SEC;
  LSine := System.Sin(Double(LSeconds));
  LFracSin := LScale * LSine * GUN_BOB_LARGE;
  LAngles.Roll := LAngles.Roll + LFracSin;
  LAngles.Yaw := LAngles.Yaw + LFracSin;
  LAngles.Pitch := LAngles.Pitch + LFracSin;

  Inc(FWeaponPlacements);
  if LargestAngle(LAngles) > FLargestGunAngle then
    FLargestGunAngle := LargestAngle(LAngles);

  AAxis := TIdRotationConversions.AnglesToMat(LAngles) * FFirstPersonViewAxis;
end;

class function TD3PlayerView.LargestAngle(const AAngles: TIdAngles): Single;
var
  LIndex: Integer;
begin
  Result := 0;
  for LIndex := 0 to 2 do
    if Abs(AAngles[LIndex]) > Result then
      Result := Abs(AAngles[LIndex]);
end;

end.
