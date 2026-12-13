{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests - keys held down by hand                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.View.FakeKeys;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.GameHost.Events.Intf;

type
  /// <summary>The keys a test says are down</summary>
  TD3ViewFakeKeys = class(TInterfacedObject, IGameHostKeyState)
  strict private
    FDown: set of Byte;
  public
    /// <summary>Holds the virtual key</summary>
    procedure Press(const AVirtualKey: Byte);
    /// <inheritdoc/>
    function IsDown(AVirtualKey: Integer): Boolean;
  end;

implementation

procedure TD3ViewFakeKeys.Press(const AVirtualKey: Byte);
begin
  Include(FDown, AVirtualKey);
end;

function TD3ViewFakeKeys.IsDown(AVirtualKey: Integer): Boolean;
begin
  Result := (AVirtualKey >= 0) and (AVirtualKey <= 255) and (Byte(AVirtualKey) in FDown);
end;

end.
