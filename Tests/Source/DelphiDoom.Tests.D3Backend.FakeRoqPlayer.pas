{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - a fake RoQ player                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.FakeRoqPlayer;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.Cinematic.RoqPlayer.Intf,
  DelphiDoom.Cinematic.RoqPlayerImage;

type
  /// <summary>IRoqPlayer of the tests: the image it is given, at every time (the last time asked is kept)</summary>
  TTestD3BackendRoqPlayer = class(TInterfacedObject, IRoqPlayer)
  strict private
    FImage: TRoqPlayerImage;
    FLastTime: Integer;
  public
    /// <summary>The player of one image</summary>
    constructor Create(const AImage: TRoqPlayerImage);
    /// <summary>The image</summary>
    function ImageForTime(AMilliseconds: Integer): TRoqPlayerImage;
    /// <summary>Nothing</summary>
    procedure ResetTime;
    /// <summary>The time of the last ImageForTime</summary>
    property LastTime: Integer read FLastTime;
  end;

implementation

{ TTestD3BackendRoqPlayer }

constructor TTestD3BackendRoqPlayer.Create(const AImage: TRoqPlayerImage);
begin
  inherited Create;
  FImage := AImage;
end;

function TTestD3BackendRoqPlayer.ImageForTime(AMilliseconds: Integer): TRoqPlayerImage;
begin
  FLastTime := AMilliseconds;
  Result := FImage;
end;

procedure TTestD3BackendRoqPlayer.ResetTime;
begin
end;

end.
