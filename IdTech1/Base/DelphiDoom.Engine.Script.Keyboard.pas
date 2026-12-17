{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the keyboard that the functions of scripts read        }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.Script.Keyboard;

interface

uses
  DelphiDoom.GameState.Intf,
  DelphiDoom.ScriptHost.Game.Intf,
  DelphiDoom.ScriptHost.Types;

type
  /// <summary>
  ///   The keys, mouse buttons and joystick buttons of g_game, for the keyboard functions of the
  ///   scripts. The only class that reads these globals (they were in psi_game.pas). The keys that
  ///   a game does not have are not in the table of the scripts, so they are never asked for
  /// </summary>
  TEngineScriptKeyboard = class(TInterfacedObject, IScriptKeyboardSource)
  strict private
    FContext: IGameContext;
    // the variable of every action: nil if the game does not have it
    FKeys: array[TScriptKey] of PInteger;
  public
    /// <exception cref="EArgumentNilException">If the context is nil</exception>
    constructor Create(const AContext: IGameContext);
    function IsInputBlocked: Boolean;
    function KeyValue(const AKey: TScriptKey): Integer;
    function KeyCount: Integer;
    function JoyButtonCount: Integer;
    function IsKeyDown(const AIndex: Integer): Boolean;
    function IsMouseButtonDown(const AIndex: Integer): Boolean;
    function IsJoyButtonDown(const AIndex: Integer): Boolean;
  end;

implementation

uses
  System.SysUtils,
  d_event,
  g_game;

{ TEngineScriptKeyboard }

constructor TEngineScriptKeyboard.Create(const AContext: IGameContext);
begin
  inherited Create;
  if not Assigned(AContext) then
    raise EArgumentNilException.Create('AContext');
  FContext := AContext;
  FKeys[skRight] := @TGameSession.key_right;
  FKeys[skLeft] := @TGameSession.key_left;
  FKeys[skUp] := @TGameSession.key_up;
  FKeys[skDown] := @TGameSession.key_down;
  FKeys[skLookUp] := @TGameSession.key_lookup;
  FKeys[skLookDown] := @TGameSession.key_lookdown;
  FKeys[skLookCenter] := @TGameSession.key_lookcenter;
  FKeys[skLookRight] := @TGameSession.key_lookright;
  FKeys[skLookLeft] := @TGameSession.key_lookleft;
{$IFNDEF STRIFE}
  FKeys[skLookForward] := @TGameSession.key_lookforward;
{$ENDIF}
  FKeys[skStrafeLeft] := @TGameSession.key_strafeleft;
  FKeys[skStrafeRight] := @TGameSession.key_straferight;
  FKeys[skFire] := @TGameSession.key_fire;
  FKeys[skUse] := @TGameSession.key_use;
  FKeys[skStrafe] := @TGameSession.key_strafe;
  FKeys[skSpeed] := @TGameSession.key_speed;
  FKeys[skJump] := @TGameSession.key_jump;
  FKeys[skCrouch] := @TGameSession.key_crouch;
  FKeys[skWeapon0] := @TGameSession.key_weapon0;
  FKeys[skWeapon1] := @TGameSession.key_weapon1;
  FKeys[skWeapon2] := @TGameSession.key_weapon2;
  FKeys[skWeapon3] := @TGameSession.key_weapon3;
{$IFNDEF HEXEN}
  FKeys[skWeapon4] := @TGameSession.key_weapon4;
  FKeys[skWeapon5] := @TGameSession.key_weapon5;
  FKeys[skWeapon6] := @TGameSession.key_weapon6;
  FKeys[skWeapon7] := @TGameSession.key_weapon7;
{$ENDIF}
{$IFDEF HERETIC_OR_HEXEN}
  FKeys[skFlyUp] := @TGameSession.key_flyup;
  FKeys[skFlyDown] := @TGameSession.key_flydown;
  FKeys[skFlyCenter] := @TGameSession.key_flycenter;
  FKeys[skInvLeft] := @TGameSession.key_invleft;
  FKeys[skInvRight] := @TGameSession.key_invright;
  FKeys[skUseArtifact] := @TGameSession.key_useartifact;
{$ENDIF}
{$IFDEF STRIFE}
  FKeys[skInvLeft] := @TGameSession.key_invleft;
  FKeys[skInvRight] := @TGameSession.key_invright;
<<<<<<< HEAD
  FKeys[skWeapon8] := @key_weapon8;
  FKeys[skWeapon9] := @key_weapon9;
  FKeys[skUseHealth] := @key_usehealth;
  FKeys[skInvQuery] := @key_invquery;
  FKeys[skMission] := @key_mission;
  FKeys[skInvPop] := @key_invpop;
  FKeys[skInvKey] := @key_invkey;
  FKeys[skInvHome] := @key_invhome;
  FKeys[skInvEnd] := @key_invend;
  FKeys[skInvUse] := @key_invuse;
  FKeys[skInvDrop] := @key_invdrop;
=======
  FKeys[skWeapon8] := @TGameSession.key_weapon8;
  FKeys[skWeapon9] := @TGameSession.key_weapon9;
  FKeys[skUseHealth] := @TGameSession.key_usehealth;
  FKeys[skInvQuery] := @TGameSession.key_invquery;
  FKeys[skMission] := @TGameSession.key_mission;
  FKeys[skInvPop] := @TGameSession.key_invpop;
  FKeys[skInvKey] := @TGameSession.key_invkey;
  FKeys[skInvHome] := @TGameSession.key_invhome;
  FKeys[skInvEnd] := @TGameSession.key_invend;
  FKeys[skInvUse] := @TGameSession.key_invuse;
  FKeys[skInvDrop] := @TGameSession.key_invdrop;
>>>>>>> worktree-agent-a83eda64439831011
{$ENDIF}
  FKeys[skMouseFire] := @TGameSession.mousebfire;
  FKeys[skMouseStrafe] := @TGameSession.mousebstrafe;
  FKeys[skMouseForward] := @TGameSession.mousebforward;
  FKeys[skJoyFire] := @TGameSession.joybfire;
  FKeys[skJoyStrafe] := @TGameSession.joybstrafe;
  FKeys[skJoyUse] := @TGameSession.joybuse;
  FKeys[skJoySpeed] := @TGameSession.joybspeed;
  FKeys[skJoyJump] := @TGameSession.joybjump;
  FKeys[skJoyCrouch] := @TGameSession.joybcrouch;
  FKeys[skJoyLeft] := @TGameSession.joyblleft;
  FKeys[skJoyRight] := @TGameSession.joyblright;
end;

function TEngineScriptKeyboard.IsInputBlocked: Boolean;
begin
  Result := FContext.IsDemoPlayback or FContext.IsDemoRecording or FContext.IsNetGame;
end;

function TEngineScriptKeyboard.KeyValue(const AKey: TScriptKey): Integer;
begin
  if Assigned(FKeys[AKey]) then
    Result := FKeys[AKey]^
  else
    Result := 0;
end;

function TEngineScriptKeyboard.KeyCount: Integer;
begin
  Result := NUMKEYS;
end;

function TEngineScriptKeyboard.JoyButtonCount: Integer;
begin
  Result := NUMJOYBUTTONS;
end;

function TEngineScriptKeyboard.IsKeyDown(const AIndex: Integer): Boolean;
begin
  Result := TGameSession.gamekeydown[AIndex];
end;

function TEngineScriptKeyboard.IsMouseButtonDown(const AIndex: Integer): Boolean;
begin
  Result := TGameSession.mousebuttons[AIndex];
end;

function TEngineScriptKeyboard.IsJoyButtonDown(const AIndex: Integer): Boolean;
begin
  Result := TGameSession.joybuttons[AIndex];
end;

end.
