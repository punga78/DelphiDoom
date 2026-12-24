{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - idCameraAnim                              }
{                                                                              }
{  Port of Doom 3 (id Software): idCameraAnim (game\Camera.cpp)                }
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
unit DelphiDoom.D3Game.Camera.Anim;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.IdLib.IdLibFileData, DelphiDoom.DoomScript.EventDef, DelphiDoom.DoomScript.EventRegistry,
  DelphiDoom.D3Game.ClassBase, DelphiDoom.D3Game.ClassSystem, DelphiDoom.D3Game.Intf, DelphiDoom.D3Game.Entity,
  DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Camera, DelphiDoom.D3Game.Camera.Types,
  DelphiDoom.D3Game.SaveGame.Intf;

type
  /// <summary>
  ///   idCameraAnim (<c>func_cameraanim</c>): a camera that follows the path of a .md5camera. It starts with
  ///   <c>start</c> or <c>activate</c>, ends when the frames are over (after <c>cycle</c> times; a negative
  ///   <c>cycle</c> never ends, one of one frame stays), then activates its targets and wakes the thread that waits
  ///   for it. While the cinematic is skipped its think ends it (nobody asks for the view then).
  /// </summary>
  TD3CameraAnim = class(TD3Camera)
  strict private
    FFiles: IIdLibFileSystem;
    FThreadNum: Integer;
    FOffset: TIdVec3;
    FStartTime: Integer;
    FCycle: Integer;
    FAnim: TD3CameraAnimData;
    FActivator: TD3EntityPtr;
    procedure SpawnAnim;
    procedure LoadAnim;
    procedure CurrentFrame(const AFrameTimeOffset: Integer; out AFrame: Integer; out ALerp: Single);
    procedure AdvanceLoop;
    procedure SetFrame(var AView: TD3ViewParms; const AFrame: Integer);
    procedure Start;
    procedure EventActivate(const AActivator: TD3Entity);
    procedure EventSetCallback;
  public
    /// <summary>A camera that reads its animation from the files of the game (not owned)</summary>
    constructor Create(const AWorld: ID3EntityWorld; const AFiles: IIdLibFileSystem;
      const AEventCanceller: ID3EventCanceller = nil);
    /// <summary>idCameraAnim::~idCameraAnim: a camera that goes away gives the view back</summary>
    destructor Destroy; override;
    /// <summary>idCameraAnim::Spawn (the spawn of idEntity runs first): reads the animation</summary>
    class procedure SpawnClass(const AInstance: TD3Class); static;
    /// <summary>The <c>EVENT</c> lines: <c>&lt;script_setcallback&gt;</c>, <c>stop</c>, <c>start</c>, <c>activate</c></summary>
    class procedure DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents;
      const ARegistry: TDoomScriptEventRegistry); static;
    /// <summary>idCameraAnim::Think: ends the camera while the cinematic is skipped</summary>
    procedure Think; override;
    /// <summary>idCameraAnim::GetViewParms (the areas of the PVS are not updated)</summary>
    procedure GetViewParms(var AView: TD3ViewParms); override;
    /// <summary>idCameraAnim::Stop: nothing if the camera is not the one of the game</summary>
    procedure Stop; override;
    /// <summary>The animation read at the spawn</summary>
    property Anim: TD3CameraAnimData read FAnim;
    /// <summary>The time the animation (or its last loop) started</summary>
    property StartTime: Integer read FStartTime;
    /// <summary>The thread that waits for the camera; 0 none</summary>
    property ThreadNum: Integer read FThreadNum;
    /// <summary>
    ///   idCameraAnim::Save (T33): threadNum, offset, starttime, cycle and the activator. The animation is the one the
    ///   spawn read from the same file (the original reads it again in Restore), and its frame rate with it.
    /// </summary>
    class procedure SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame); static;
    /// <summary>idCameraAnim::Restore</summary>
    class procedure RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame); static;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Text.Str, DelphiDoom.MathCore.Float.CQuat, DelphiDoom.MathCore.Float.Quat,
  DelphiDoom.MathCore.Float.Conversions,
  DelphiDoom.DoomScript.Types, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Camera.AnimParser,
  DelphiDoom.D3Game.Player;

const
  // renderer\Model.h
  SCameraExtension = 'md5camera';
  // framework\UsercmdGen.h
  D3_CAMERA_USERCMD_HZ = 60;
  SMissingAnimKey = 'Missing ''anim %s'' key on ''%s''';
  SUnableToLoad = 'Unable to load ''%s'' on ''%s''';
  // only a broken animation (as many cuts as frames) loops without moving on
  SEmptyLoop = 'Camera ''%s'' cannot loop: its animation has no time';
  SSaveFrameRate = 'idCameraAnim::Restore: the animation of ''%s'' differs from the save';

constructor TD3CameraAnim.Create(const AWorld: ID3EntityWorld; const AFiles: IIdLibFileSystem;
  const AEventCanceller: ID3EventCanceller);
begin
  inherited Create(AWorld, AEventCanceller);
  FFiles := AFiles;
  FOffset.Zero;
  FCycle := 1;
end;

destructor TD3CameraAnim.Destroy;
begin
  if Assigned(Game) and (Game.GetCamera = Self) then
    Game.SetCamera(nil);
  inherited Destroy;
end;

class procedure TD3CameraAnim.DeclareEvents(const AType: TD3TypeInfo; const AEvents: TD3EntityEvents;
  const ARegistry: TDoomScriptEventRegistry);
begin
  AType.AddEvent(AEvents.SetCallback,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3CameraAnim(ATarget).EventSetCallback;
    end);
  AType.AddEvent(ARegistry.Define('stop'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3CameraAnim(ATarget).Stop;
    end);
  AType.AddEvent(ARegistry.Define('start'),
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3CameraAnim(ATarget).Start;
    end);
  AType.AddEvent(AEvents.Activate,
    procedure(const ATarget: TD3Class; const AEvent: TDoomScriptEventDef; const AArgs: TDoomScriptEventArgs)
    begin
      TD3CameraAnim(ATarget).EventActivate(TD3CameraAnim(ATarget).EntityFromArg(AArgs[0]));
    end);
end;

class procedure TD3CameraAnim.SpawnClass(const AInstance: TD3Class);
begin
  TD3CameraAnim(AInstance).SpawnAnim;
end;

procedure TD3CameraAnim.SpawnAnim;
var
  LOldOrigin: TIdVec3;
begin
  if SpawnArgs.GetVector('old_origin', '0 0 0', LOldOrigin) then
    FOffset := GetPhysics.GetOrigin - LOldOrigin
  else
    FOffset.Zero;

  // always think during cinematics
  MakeCinematic;

  LoadAnim;
end;

procedure TD3CameraAnim.LoadAnim;
var
  LKey: AnsiString;
  LName: AnsiString;
  LFileName: TIdStr;
  LFile: TIdLibFileData;
  LText: AnsiString;
begin
  LKey := SpawnArgs.GetString('anim');
  LName := SpawnArgs.GetString('anim ' + LKey);
  if Length(LName) = 0 then
    World.Error(AnsiString(Format(SMissingAnimKey, [string(LKey), string(GetName)])));

  LFileName := LName;
  LFileName.SetFileExtension(SCameraExtension);
  LName := LFileName;
  if not (Assigned(FFiles) and FFiles.TryReadFile(LName, False, LFile)) then
    World.Error(AnsiString(Format(SUnableToLoad, [string(LName), string(GetName)])));

  SetString(LText, PAnsiChar(Pointer(LFile.Data)), Length(LFile.Data));
  FAnim := TD3CameraAnimParser.Parse(LText, LName);
end;

procedure TD3CameraAnim.Start;
var
  LPlayer: TD3Entity;
begin
  if not Assigned(Game) then
    Exit;
  FCycle := SpawnArgs.GetInt('cycle');
  if FCycle = 0 then
    FCycle := 1;

  FStartTime := Game.GetTime;
  Game.SetCamera(Self);
  BecomeActive(D3_TH_THINK);

  // if the player has already made the view of this frame, make it again so that the camera starts this frame
  // (the original dereferences a missing player)
  LPlayer := Game.GetLocalPlayer;
  if Assigned(LPlayer) and TD3Player(LPlayer).HasRenderViewAt(Game.GetTime) then
    TD3Player(LPlayer).CalculateRenderView;
end;

procedure TD3CameraAnim.Stop;
var
  LThreads: ID3ScriptThreads;
begin
  if (not Assigned(Game)) or (Game.GetCamera <> Self) then
    Exit;
  BecomeInactive(D3_TH_THINK);
  Game.SetCamera(nil);
  if FThreadNum <> 0 then
  begin
    LThreads := Game.GetScriptThreads;
    if Assigned(LThreads) then
      LThreads.ObjectMoveDone(FThreadNum, EntityNumber);
    FThreadNum := 0;
  end;
  ActivateTargets(FActivator.GetEntity(Game));
end;

// the frame of the animation at the time of the game (cuts not yet skipped) and the fraction to the next one
procedure TD3CameraAnim.CurrentFrame(const AFrameTimeOffset: Integer; out AFrame: Integer; out ALerp: Single);
var
  LFrameTime: Integer;
begin
  if FAnim.FrameRate = D3_CAMERA_USERCMD_HZ then
  begin
    LFrameTime := Game.GetTime - FStartTime - AFrameTimeOffset;
    AFrame := LFrameTime div Game.GetMsec;
    ALerp := 0;
  end
  else
  begin
    LFrameTime := (Game.GetTime - FStartTime - AFrameTimeOffset) * FAnim.FrameRate;
    AFrame := LFrameTime div 1000;
    ALerp := (LFrameTime mod 1000) * Single(0.001);
  end;
end;

// advance the start time so that the animation loops
procedure TD3CameraAnim.AdvanceLoop;
var
  LAdvance: Integer;
begin
  LAdvance := ((Length(FAnim.Frames) - Length(FAnim.Cuts)) * 1000) div FAnim.FrameRate;
  if LAdvance <= 0 then
    World.Error(AnsiString(Format(SEmptyLoop, [string(GetName)])));
  Inc(FStartTime, LAdvance);
end;

procedure TD3CameraAnim.Think;
var
  LFrame: Integer;
  LLerp: Single;
begin
  if ((ThinkFlags and D3_TH_THINK) = 0) or (not Assigned(Game)) then
    Exit;
  // check if we're done here when the cinematic is being skipped (nobody asks for the view then)
  if not Game.IsSkippingCinematic then
    Exit;

  // 1 frame anims never end
  if Length(FAnim.Frames) < 2 then
    Exit;

  CurrentFrame(0, LFrame, LLerp);
  if LFrame > Length(FAnim.Frames) + Length(FAnim.Cuts) - 2 then
  begin
    if FCycle > 0 then
      Dec(FCycle);
    if FCycle <> 0 then
      AdvanceLoop
    else
      Stop;
  end;
end;

procedure TD3CameraAnim.SetFrame(var AView: TD3ViewParms; const AFrame: Integer);
begin
  AView.Axis := TIdRotationConversions.CQuatToMat(FAnim.Frames[AFrame].Q);
  AView.Origin := FAnim.Frames[AFrame].T + FOffset;
  AView.FovX := FAnim.Frames[AFrame].Fov;
end;

procedure TD3CameraAnim.GetViewParms(var AView: TD3ViewParms);
var
  LFrame: Integer;
  LLerp: Single;
  LInvLerp: Single;
  LIndex: Integer;
  LQuat: TIdQuat;
  LCamera: TD3Entity;
begin
  // we most likely are in the middle of a restore
  if (Length(FAnim.Frames) = 0) or (not Assigned(Game)) then
    Exit;

  CurrentFrame(0, LFrame, LLerp);

  // skip any frames where camera cuts occur
  for LIndex := 0 to Length(FAnim.Cuts) - 1 do
  begin
    if LFrame < FAnim.Cuts[LIndex] then
      Break;
    Inc(LFrame);
  end;

  // clamp to the first frame; a one frame anim is mainly used for static cams: stay on it
  if (LFrame < 0) or (Length(FAnim.Frames) < 2) then
    SetFrame(AView, 0)
  else if LFrame > Length(FAnim.Frames) - 2 then
  begin
    if FCycle > 0 then
      Dec(FCycle);
    if FCycle <> 0 then
    begin
      AdvanceLoop;
      GetViewParms(AView);
      Exit;
    end;

    Stop;
    LCamera := Game.GetCamera;
    // a camera that could not be left (the player is dead) stays on its last frame: the original recurses forever
    if Assigned(LCamera) and (LCamera <> Self) then
    begin
      // we activated another camera when we stopped, so get its view instead
      TD3Camera(LCamera).GetViewParms(AView);
      Exit;
    end;
    SetFrame(AView, Length(FAnim.Frames) - 1);
  end
  else if LLerp = 0 then
    SetFrame(AView, LFrame)
  else
  begin
    LInvLerp := 1 - LLerp;
    LQuat.Slerp(FAnim.Frames[LFrame].Q.ToQuat, FAnim.Frames[LFrame + 1].Q.ToQuat, LLerp);
    AView.Axis := TIdRotationConversions.QuatToMat(LQuat);
    AView.Origin := FAnim.Frames[LFrame].T * LInvLerp + FAnim.Frames[LFrame + 1].T * LLerp + FOffset;
    AView.FovX := FAnim.Frames[LFrame].Fov * LInvLerp + FAnim.Frames[LFrame + 1].Fov * LLerp;
  end;

  Game.CalcViewFov(AView.FovX, AView.FovX, AView.FovY);
end;

procedure TD3CameraAnim.EventActivate(const AActivator: TD3Entity);
begin
  if Assigned(Game) then
    FActivator := TD3EntityPtr.Make(Game, AActivator);
  if (ThinkFlags and D3_TH_THINK) <> 0 then
    Stop
  else
    Start;
end;

procedure TD3CameraAnim.EventSetCallback;
var
  LThreads: ID3ScriptThreads;
begin
  if not Assigned(Game) then
    Exit;
  LThreads := Game.GetScriptThreads;
  if not Assigned(LThreads) then
    Exit;
  if (Game.GetCamera = Self) and (FThreadNum = 0) then
  begin
    FThreadNum := LThreads.CurrentThreadNum;
    LThreads.ReturnInteger(1);
  end
  else
    LThreads.ReturnInteger(0);
end;

class procedure TD3CameraAnim.SaveClass(const AInstance: TD3Class; const ASave: ID3SaveGame);
var
  LCamera: TD3CameraAnim;
begin
  LCamera := TD3CameraAnim(AInstance);
  ASave.WriteInt(LCamera.FThreadNum);
  ASave.WriteVec3(LCamera.FOffset);
  ASave.WriteInt(LCamera.FAnim.FrameRate);
  ASave.WriteInt(LCamera.FStartTime);
  ASave.WriteInt(LCamera.FCycle);
  ASave.WriteInt(LCamera.FActivator.Value);
end;

class procedure TD3CameraAnim.RestoreClass(const AInstance: TD3Class; const ARestore: ID3RestoreGame);
var
  LCamera: TD3CameraAnim;
begin
  LCamera := TD3CameraAnim(AInstance);
  LCamera.FThreadNum := ARestore.ReadInt;
  LCamera.FOffset := ARestore.ReadVec3;
  // the animation is the one of the spawn: the rate of the save must be its rate
  if ARestore.ReadInt <> LCamera.FAnim.FrameRate then
    ARestore.Error(AnsiString(Format(SSaveFrameRate, [string(LCamera.GetName)])));
  LCamera.FStartTime := ARestore.ReadInt;
  LCamera.FCycle := ARestore.ReadInt;
  LCamera.FActivator := TD3EntityPtr.FromValue(ARestore.ReadInt);
end;

end.
