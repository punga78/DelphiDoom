{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the speed library - the palettes of a game, made up    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Speed.FakeGamePalettes;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Speed.GamePalettes.Intf;

type
  /// <summary>A PLAYPAL of shades of yellow and blue and a COLORMAP whose rows keep every index</summary>
  TFakeSpeedGamePalettes = class(TInterfacedObject, ISpeedGamePalettes)
  strict private
    FReady: Boolean;
  public
    /// <summary>The palettes while Ready, otherwise False with nil bytes</summary>
    function TryGetPalettes(out APlayPal, AColorMap: TBytes): Boolean;
    /// <summary>Whether the palettes are there (False: the game is not translated yet)</summary>
    property Ready: Boolean read FReady write FReady;
  end;

implementation

const
  PALETTE_SIZE = 768;
  COLORMAP_SIZE = 34 * 256;

function TFakeSpeedGamePalettes.TryGetPalettes(out APlayPal, AColorMap: TBytes): Boolean;
var
  LIndex: Integer;
begin
  APlayPal := nil;
  AColorMap := nil;
  Result := FReady;
  if not Result then
    Exit;
  SetLength(APlayPal, PALETTE_SIZE);
  for LIndex := 0 to 255 do
  begin
    APlayPal[LIndex * 3] := LIndex;
    APlayPal[LIndex * 3 + 1] := LIndex;
    APlayPal[LIndex * 3 + 2] := 255 - LIndex;
  end;
  SetLength(AColorMap, COLORMAP_SIZE);
  for LIndex := 0 to High(AColorMap) do
    AColorMap[LIndex] := LIndex mod 256;
end;

end.
