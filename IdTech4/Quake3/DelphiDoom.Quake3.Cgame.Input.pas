{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the keys and mouse of cgame                 }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): CL_KeyEvent     }
{  (cl_keys.c), CL_MouseEvent (cl_input.c).                                    }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Cgame.Input;
{$I DelphiDoom.Quake3.inc}

interface

uses
  System.SysUtils, DelphiDoom.GameHost.Types, DelphiDoom.GameHost.Events.Intf, DelphiDoom.Q3Host.Client.Intf,
  DelphiDoom.Q3Host.ClientGame.Intf, DelphiDoom.Quake3.Input.Intf, DelphiDoom.Quake3.Menu.Intf;

type
  /// <summary>
  ///   Stands between the menus and the input of the game. While cgame has KEYCATCH_CGAME (and ui does not catch) the
  ///   presses of keys, buttons and wheel go to CG_KEY_EVENT and not to the game, Esc takes the keys back from
  ///   cgame, and the releases go to both, so that a key held before is let go
  /// </summary>
  TQ3CgameInput = class(TInterfacedObject, IGameHostEventSink, IQ3CgameCatcher)
  strict private
    const
      // WHEEL_DELTA
      WHEEL_NOTCH = 120;
    var
      FNext: IGameHostEventSink;
      FCgame: TFunc<IQ3ClientGameInput>;
      FKeys: IQ3HostKeys;
    function CatchingCgame: IQ3ClientGameInput;
    procedure KeyDown(const AEvent: TGameHostEvent);
    procedure Press(const AEvent: TGameHostEvent; AKey: Integer);
    procedure Release(AKey: Integer);
    procedure Wheel(const AEvent: TGameHostEvent);
    class function IsKey(AKey: Integer): Boolean; static;
  public
    /// <summary>
    ///   ANext takes what cgame does not; ACgame gives the cgame that runs (nil while there is none); AKeys has
    ///   cls.keyCatchers. EArgumentNilException if one of them is missing
    /// </summary>
    constructor Create(const ANext: IGameHostEventSink; const ACgame: TFunc<IQ3ClientGameInput>;
      const AKeys: IQ3HostKeys);
    /// <inheritdoc/>
    procedure Post(const AEvent: TGameHostEvent);
    /// <inheritdoc/>
    function IsCatching: Boolean;
    /// <inheritdoc/>
    procedure MoveMouse(const AMouse: IQ3MouseLook);
  end;

implementation

uses
  Winapi.Windows, DelphiDoom.Q3Host.Client.Types, DelphiDoom.Quake3.Input.KeyNumbers;

{ TQ3CgameInput }

constructor TQ3CgameInput.Create(const ANext: IGameHostEventSink; const ACgame: TFunc<IQ3ClientGameInput>;
  const AKeys: IQ3HostKeys);
begin
  inherited Create;
  if not Assigned(ANext) then
    raise EArgumentNilException.Create('ANext');
  if not Assigned(ACgame) then
    raise EArgumentNilException.Create('ACgame');
  if not Assigned(AKeys) then
    raise EArgumentNilException.Create('AKeys');
  FNext := ANext;
  FCgame := ACgame;
  FKeys := AKeys;
end;

function TQ3CgameInput.CatchingCgame: IQ3ClientGameInput;
var
  LCatcher: Integer;
begin
  Result := nil;
  LCatcher := FKeys.GetCatcher;
  // "if ( cls.keyCatchers & KEYCATCH_UI ) ... else if (cls.keyCatchers & KEYCATCH_CGAME)"
  if (LCatcher and Q3_KEYCATCH_CGAME <> 0) and (LCatcher and Q3_KEYCATCH_UI = 0) then
    Result := FCgame();
end;

function TQ3CgameInput.IsCatching: Boolean;
var
  LCgame: IQ3ClientGameInput;
begin
  LCgame := CatchingCgame;
  Result := Assigned(LCgame);
end;

procedure TQ3CgameInput.MoveMouse(const AMouse: IQ3MouseLook);
var
  LCgame: IQ3ClientGameInput;
  LDeltaX: Integer;
  LDeltaY: Integer;
begin
  LCgame := CatchingCgame;
  if not Assigned(LCgame) or not Assigned(AMouse) then
    Exit;
  AMouse.Read(LDeltaX, LDeltaY);
  // IN_MouseMove: no motion, no event
  if (LDeltaX <> 0) or (LDeltaY <> 0) then
    LCgame.MouseEvent(LDeltaX, LDeltaY);
end;

class function TQ3CgameInput.IsKey(AKey: Integer): Boolean;
begin
  Result := (AKey > 0) and (AKey <= High(Byte));
end;

procedure TQ3CgameInput.Press(const AEvent: TGameHostEvent; AKey: Integer);
var
  LCgame: IQ3ClientGameInput;
begin
  LCgame := CatchingCgame;
  if not Assigned(LCgame) then
    FNext.Post(AEvent)
  else if IsKey(AKey) then
    LCgame.KeyEvent(AKey, True);
end;

procedure TQ3CgameInput.KeyDown(const AEvent: TGameHostEvent);
var
  LCatcher: Integer;
  LCgame: IQ3ClientGameInput;
begin
  // "escape always gets out of CGAME stuff", whatever else catches; the bit goes before cgame is told
  LCatcher := FKeys.GetCatcher;
  LCgame := nil;
  if (AEvent.VirtualKey = VK_ESCAPE) and (LCatcher and Q3_KEYCATCH_CGAME <> 0) then
    LCgame := FCgame();
  if Assigned(LCgame) then
  begin
    FKeys.SetCatcher(LCatcher and not Q3_KEYCATCH_CGAME);
    LCgame.StopEventHandling;
  end
  else
    Press(AEvent, TQ3KeyNumbers.OfKey(AEvent.VirtualKey, AEvent.ScanCode));
end;

// the binding of the release has already had it: "if ( cls.keyCatchers & KEYCATCH_CGAME && cgvm )"
procedure TQ3CgameInput.Release(AKey: Integer);
var
  LCgame: IQ3ClientGameInput;
begin
  LCgame := CatchingCgame;
  if Assigned(LCgame) and IsKey(AKey) then
    LCgame.KeyEvent(AKey, False);
end;

// MainWndProc: every notch is a press and a release
procedure TQ3CgameInput.Wheel(const AEvent: TGameHostEvent);
var
  LCgame: IQ3ClientGameInput;
  LKey: Integer;
  LNotch: Integer;
begin
  LCgame := CatchingCgame;
  if not Assigned(LCgame) then
  begin
    FNext.Post(AEvent);
    Exit;
  end;
  LKey := TQ3KeyNumbers.WHEEL_UP;
  if AEvent.WheelDelta < 0 then
    LKey := TQ3KeyNumbers.WHEEL_DOWN;
  for LNotch := 1 to Abs(AEvent.WheelDelta) div WHEEL_NOTCH do
  begin
    LCgame.KeyEvent(LKey, True);
    LCgame.KeyEvent(LKey, False);
  end;
end;

procedure TQ3CgameInput.Post(const AEvent: TGameHostEvent);
begin
  case AEvent.Kind of
    hekKeyDown:
      KeyDown(AEvent);
    hekKeyUp:
      begin
        FNext.Post(AEvent);
        Release(TQ3KeyNumbers.OfKey(AEvent.VirtualKey, AEvent.ScanCode));
      end;
    hekMouseDown:
      Press(AEvent, TQ3KeyNumbers.OfButton(AEvent.Button));
    hekMouseUp:
      begin
        FNext.Post(AEvent);
        Release(TQ3KeyNumbers.OfButton(AEvent.Button));
      end;
    hekMouseWheel:
      Wheel(AEvent);
  else
    FNext.Post(AEvent);
  end;
end;

end.
