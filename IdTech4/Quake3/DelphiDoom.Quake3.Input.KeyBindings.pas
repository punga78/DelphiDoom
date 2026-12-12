{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the keys that are bound to a command        }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): CL_KeyEvent     }
{  (cl_keys.c), the mouse wheel of MainWndProc (win_wndproc.c). Copyright (C)  }
{  1999-2005 Id Software, Inc. This unit is derived from the Quake III Arena   }
{  source code and is therefore available under the GNU General Public         }
{  License, version 2 or (at your option) any later version.                   }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.Input.KeyBindings;
{$I DelphiDoom.Quake3.inc}

interface

uses
  DelphiDoom.GameHost.Types, DelphiDoom.GameHost.Events.Intf, DelphiDoom.Console.Q3.Intf;

type
  /// <summary>
  ///   The "down only" bindings of the client, the weapons of the default.cfg of the game: the keys 1 to 9 are
  ///   "weapon N", 0 is "weapon 10", the wheel away from the player "weapprev" and towards it "weapnext". The text
  ///   goes into the command buffer of the client when the event comes, also on the repeats of a held key (as in
  ///   the C). The keys that are held for a movement are not here (IQ3KeyInput)
  /// </summary>
  TQ3KeyBindings = class(TInterfacedObject, IGameHostEventSink)
  strict private
    const
      // WHEEL_DELTA: a smaller turn (a touch pad) is nothing, as in the C
      WHEEL_NOTCH = 120;
    var
      FBuffer: IQ3CommandBuffer;
    procedure KeyDown(AKey: Integer);
    procedure Wheel(ADelta: Integer);
    procedure Run(const ACommand: AnsiString);
  public
    /// <summary>EArgumentNilException if ABuffer is nil</summary>
    constructor Create(const ABuffer: IQ3CommandBuffer);
    /// <inheritdoc/>
    procedure Post(const AEvent: TGameHostEvent);
  end;

implementation

uses
  System.SysUtils;

{ TQ3KeyBindings }

constructor TQ3KeyBindings.Create(const ABuffer: IQ3CommandBuffer);
begin
  inherited Create;
  if not Assigned(ABuffer) then
    raise EArgumentNilException.Create('ABuffer');
  FBuffer := ABuffer;
end;

procedure TQ3KeyBindings.Run(const ACommand: AnsiString);
begin
  FBuffer.AddText(ACommand + #10);
end;

procedure TQ3KeyBindings.KeyDown(AKey: Integer);
begin
  // the virtual keys of the digits are their characters
  case AKey of
    Ord('1')..Ord('9'):
      Run(AnsiString('weapon ') + AnsiChar(AKey));
    Ord('0'):
      Run('weapon 10');
  end;
end;

procedure TQ3KeyBindings.Wheel(ADelta: Integer);
var
  LNotch: Integer;
begin
  for LNotch := 1 to ADelta div WHEEL_NOTCH do
    Run('weapprev');
  for LNotch := 1 to -ADelta div WHEEL_NOTCH do
    Run('weapnext');
end;

procedure TQ3KeyBindings.Post(const AEvent: TGameHostEvent);
begin
  case AEvent.Kind of
    hekKeyDown:
      KeyDown(AEvent.VirtualKey);
    hekMouseWheel:
      Wheel(AEvent.WheelDelta);
  end;
end;

end.
