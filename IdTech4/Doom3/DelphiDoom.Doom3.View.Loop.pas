{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 map viewer - the frames                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.View.Loop;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, System.Math, DelphiDoom.Clock.Intf, DelphiDoom.Doom3.View.Screen.Intf,
  DelphiDoom.Doom3.View.Camera, DelphiDoom.Doom3.View.Types;

type
  /// <summary>Reads the input, moves the camera and draws until the player leaves or closes the window</summary>
  TD3ViewLoop = class
  strict private
    FScreen: ID3ViewScreen;
    FClock: IClock;
  public
    /// <summary>EArgumentNilException when one is nil</summary>
    constructor Create(const AScreen: ID3ViewScreen; const AClock: IClock);
    /// <summary>Returns the number of frames drawn</summary>
    function Run(const ACamera: TD3ViewCamera): Integer;
  end;

implementation

const
  // a long pause (the window was dragged) must not throw the camera out of the level
  MAX_FRAME_SECONDS = 0.1;

constructor TD3ViewLoop.Create(const AScreen: ID3ViewScreen; const AClock: IClock);
begin
  inherited Create;
  if not Assigned(AScreen) then
    raise EArgumentNilException.Create('AScreen');
  if not Assigned(AClock) then
    raise EArgumentNilException.Create('AClock');
  FScreen := AScreen;
  FClock := AClock;
end;

function TD3ViewLoop.Run(const ACamera: TD3ViewCamera): Integer;
var
  LLast: Double;
  LNow: Double;
  LInput: TD3ViewInput;
begin
  Result := 0;
  LLast := FClock.Seconds;
  while FScreen.Pump do
  begin
    LInput := FScreen.ReadInput;
    if LInput.Quit then
      Break;
    LNow := FClock.Seconds;
    ACamera.Update(LInput, Min(LNow - LLast, MAX_FRAME_SECONDS));
    LLast := LNow;
    FScreen.Draw(ACamera.Pose);
    Inc(Result);
    FClock.Sleep(1);
  end;
end;

end.
