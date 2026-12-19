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
    /// <summary>
    ///   Keeps the game context AContext (raises EArgumentNilException if nil) and fills the table of pointers to the
    ///   g_game key, mouse button and joystick button variables, leaving nil those a game does not have (Heretic,
    ///   Hexen and Strife differ).
    /// </summary>
    /// <exception cref="EArgumentNilException">If the context is nil</exception>
    constructor Create(const AContext: IGameContext);
    /// <summary>
    ///   Returns True while a demo is being played or recorded or a network game runs, when scripts must not read the
    ///   keyboard.
    /// </summary>
    function IsInputBlocked: Boolean;
    /// <summary>
    ///   Returns the key code currently bound to the action AKey, read from the g_game variable. Returns 0 when this
    ///   game has no such action.
    /// </summary>
    function KeyValue(const AKey: TScriptKey): Integer;
    /// <summary>
    ///   Returns NUMKEYS, the number of entries of the key state array of g_game.
    /// </summary>
    function KeyCount: Integer;
    /// <summary>
    ///   Returns NUMJOYBUTTONS, the number of joystick buttons known to the engine.
    /// </summary>
    function JoyButtonCount: Integer;
    /// <summary>
    ///   Returns the state of key AIndex from the gamekeydown array of g_game. AIndex is not range checked here.
    /// </summary>
    function IsKeyDown(const AIndex: Integer): Boolean;
    /// <summary>
    ///   Returns the state of mouse button AIndex from the mousebuttons array of g_game. AIndex is not range checked
    ///   here.
    /// </summary>
    function IsMouseButtonDown(const AIndex: Integer): Boolean;
    /// <summary>
    ///   Returns the state of joystick button AIndex from the joybuttons array of g_game. AIndex is not range checked
    ///   here.
    /// </summary>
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
