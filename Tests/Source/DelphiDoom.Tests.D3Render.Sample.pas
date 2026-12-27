{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the D3Render library - a small .proc in memory         }
{                                                                              }
{  Four rooms 128 units wide and high: area 0 (x 0..128), area 1               }
{  (x 128..256), area 2 (x 256..384), all with y 0..128, and area 3 (x         }
{  128..256, y 128..256) above area 1. Portal 1 joins 0 and 1 at x = 128,      }
{  portal 2 joins 1 and 2 at x = 256, portal 3 joins 1 and 3 at y = 128.       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Render.Sample;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.D3Render.Types,
  DelphiDoom.D3Render.World.Intf, DelphiDoom.Tests.IdLib.Fakes;

type
  /// <summary>The rooms of the tests and the worlds over them</summary>
  TD3RenderSample = class sealed
  public
    /// <summary>The text of maps/rooms.proc</summary>
    class function RoomsText: AnsiString; static;
    /// <summary>A memory file system with maps/rooms.proc</summary>
    class function Files: TIdLibMemoryFileSystem; static;
    /// <summary>A world with maps/rooms loaded; the log may be nil</summary>
    class function LoadRooms(const ALog: IIdLibLog = nil): ID3RenderWorld; static;
    /// <summary>A view from the eye along the yaw (degrees), 90 by 90 degrees on 640 by 480 pixels</summary>
    class function View(const AEye: TIdVec3; const AYaw: Single): TD3RenderView; static;
  end;

implementation

uses
  System.SysUtils, System.Math, DelphiDoom.D3Render.Factory, DelphiDoom.D3Render.ScreenRect;

function AreaModel(const AArea: Integer; const AX1, AY1, AX2, AY2: Integer): AnsiString;
begin
  Result := AnsiString(Format('model { "_area%d" 1'#10 +
    '{ "textures/base/floor" 4 6'#10 +
    '( %d %d 0 0 0 0 0 1 ) ( %d %d 0 1 0 0 0 1 ) ( %d %d 0 1 1 0 0 1 ) ( %d %d 0 0 1 0 0 1 )'#10 +
    '0 1 2 0 2 3'#10 +
    '}'#10 +
    '}'#10#10, [AArea, AX1, AY1, AX2, AY1, AX2, AY2, AX1, AY2]));
end;

const
  SRoomsNotLoaded = 'maps/rooms not loaded';

{ TD3RenderSample }

class function TD3RenderSample.RoomsText: AnsiString;
begin
  Result := 'mapProcFile003'#10#10 +
    AreaModel(0, 0, 0, 128, 128) + AreaModel(1, 128, 0, 256, 128) + AreaModel(2, 256, 0, 384, 128) +
    AreaModel(3, 128, 128, 256, 256) +
    'interAreaPortals { 4 3'#10 +
    '4 0 1 ( 128 0 0 ) ( 128 128 0 ) ( 128 128 128 ) ( 128 0 128 )'#10 +
    '4 1 2 ( 256 0 0 ) ( 256 128 0 ) ( 256 128 128 ) ( 256 0 128 )'#10 +
    '4 1 3 ( 128 128 0 ) ( 128 128 128 ) ( 256 128 128 ) ( 256 128 0 )'#10 +
    '}'#10#10 +
    'nodes { 3'#10 +
    '( 1 0 0 -128 ) 1 -1'#10 +
    '( 0 1 0 -128 ) -4 2'#10 +
    '( 1 0 0 -256 ) -3 -2'#10 +
    '}'#10;
end;

class function TD3RenderSample.Files: TIdLibMemoryFileSystem;
begin
  Result := TIdLibMemoryFileSystem.Create;
  Result.SetFile('maps/rooms.proc', RoomsText);
end;

class function TD3RenderSample.LoadRooms(const ALog: IIdLibLog): ID3RenderWorld;
var
  LFiles: IIdLibFileSystem;
begin
  LFiles := Files;
  Result := TD3RenderFactory.CreateWorld(LFiles, ALog);
  if not Result.InitFromMap('maps/rooms') then
    raise Exception.Create(SRoomsNotLoaded);
end;

class function TD3RenderSample.View(const AEye: TIdVec3; const AYaw: Single): TD3RenderView;
var
  LSin, LCos: Single;
begin
  Result := Default(TD3RenderView);
  LSin := Sin(DegToRad(AYaw));
  LCos := Cos(DegToRad(AYaw));
  Result.ViewOrigin := AEye;
  Result.InitialViewAreaOrigin := AEye;
  // forward, left, up
  Result.ViewAxis := TIdMat3.Create(LCos, LSin, 0, -LSin, LCos, 0, 0, 0, 1);
  Result.FovX := 90;
  Result.FovY := 90;
  Result.Viewport := TD3ScreenRect.Make(0, 0, 639, 479);
  Result.ZNear := D3_DEFAULT_ZNEAR;
end;

end.
