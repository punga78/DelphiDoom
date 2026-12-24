{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a sound world that writes    }
{  down the fades of the sound classes                                         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.FakeFadeSoundWorld;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, System.Classes, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3,
  DelphiDoom.D3Sound.Types, DelphiDoom.D3Sound.Intf;

type
  /// <summary>
  ///   ID3SoundWorld that writes every FadeSoundClasses in <c>Fades</c> (<c>class to over</c>, invariant numbers);
  ///   it gives no emitter (an entity that starts a sound is an error of the test: the maps of the tests have none)
  /// </summary>
  TD3FakeFadeSoundWorld = class(TInterfacedObject, ID3SoundWorld)
  strict private
    FFades: TStringList;
  public
    constructor Create;
    destructor Destroy; override;
    /// <summary>The fades, one per line</summary>
    property Fades: TStringList read FFades;
    function AllocSoundEmitter: ID3SoundEmitter;
    procedure PlaceListener(const AOrigin: TIdVec3; const AAxis: TIdMat3; const AListenerId, AGameTime: Integer;
      const AAreaName: AnsiString);
    procedure ClearAllSoundEmitters;
    procedure StopAllSounds;
    procedure FadeSoundClasses(const ASoundClass: Integer; const ATo, AOverSeconds: Single);
    function GetStatistics: TD3SoundWorldStatistics;
  end;

implementation

const
  SNoEmitter = 'the fake sound world gives no emitter';

constructor TD3FakeFadeSoundWorld.Create;
begin
  inherited Create;
  FFades := TStringList.Create;
end;

destructor TD3FakeFadeSoundWorld.Destroy;
begin
  FFades.Free;
  inherited Destroy;
end;

function TD3FakeFadeSoundWorld.AllocSoundEmitter: ID3SoundEmitter;
begin
  raise ENotSupportedException.Create(SNoEmitter);
end;

procedure TD3FakeFadeSoundWorld.PlaceListener(const AOrigin: TIdVec3; const AAxis: TIdMat3;
  const AListenerId, AGameTime: Integer; const AAreaName: AnsiString);
begin
end;

procedure TD3FakeFadeSoundWorld.ClearAllSoundEmitters;
begin
end;

procedure TD3FakeFadeSoundWorld.StopAllSounds;
begin
end;

procedure TD3FakeFadeSoundWorld.FadeSoundClasses(const ASoundClass: Integer; const ATo, AOverSeconds: Single);
begin
  FFades.Add(Format('%d %g %g', [ASoundClass, ATo, AOverSeconds], TFormatSettings.Invariant));
end;

function TD3FakeFadeSoundWorld.GetStatistics: TD3SoundWorldStatistics;
begin
  Result := Default(TD3SoundWorldStatistics);
end;

end.
