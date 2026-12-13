{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 map viewer - the keys                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.View.KeyMap;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DelphiDoom.GameHost.Events.Intf, DelphiDoom.Doom3.View.Types;

type
  /// <summary>W A S D move, Space goes up, C down, Shift is fast, Esc leaves</summary>
  TD3ViewKeyMap = class
  strict private
    FKeys: IGameHostKeyState;
    function Axis(const APositive, ANegative: Integer): Integer;
  public
    /// <summary>Over the keys that are down; EArgumentNilException when nil</summary>
    constructor Create(const AKeys: IGameHostKeyState);
    /// <summary>The movement the keys ask now (the mouse is left at 0)</summary>
    function Read: TD3ViewInput;
  end;

implementation

const
  KEY_ESCAPE = $1B;
  KEY_SPACE = $20;
  KEY_SHIFT = $10;

constructor TD3ViewKeyMap.Create(const AKeys: IGameHostKeyState);
begin
  inherited Create;
  if not Assigned(AKeys) then
    raise EArgumentNilException.Create('AKeys');
  FKeys := AKeys;
end;

function TD3ViewKeyMap.Axis(const APositive, ANegative: Integer): Integer;
begin
  Result := Ord(FKeys.IsDown(APositive)) - Ord(FKeys.IsDown(ANegative));
end;

function TD3ViewKeyMap.Read: TD3ViewInput;
begin
  Result := Default(TD3ViewInput);
  Result.Forward := Axis(Ord('W'), Ord('S'));
  Result.Right := Axis(Ord('D'), Ord('A'));
  Result.Up := Axis(KEY_SPACE, Ord('C'));
  Result.Fast := FKeys.IsDown(KEY_SHIFT);
  Result.Quit := FKeys.IsDown(KEY_ESCAPE);
end;

end.
