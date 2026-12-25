{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idShaking                    }
{                                                                              }
{  Expected values worked out by hand from Misc.cpp (idShaking): no C++        }
{  parity.                                                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.Shaking;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.D3Game.Shaking, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameShaking = class
  strict private
    class function CreateRig(const AShakingKeys: AnsiString; const AWithShaking: Boolean = True): TD3MapRig; static;
    class function Shaking(const ARig: TD3MapRig): TD3Shaking; static;
    class function AxisText(const ARig: TD3MapRig): string; static;
  public
    /// <summary>The spawn draws one number of the game for the phase; with <c>start_off</c> none</summary>
    [Test]
    procedure DovrebbeEstrarreUnNumeroAllaNascitaSoloSeParte;
    /// <summary>While it shakes the axis changes from a frame to the next one</summary>
    [Test]
    procedure DovrebbeCambiareLAsseMentreTrema;
    /// <summary>With <c>start_off</c> it does not move; <c>activate</c> starts it</summary>
    [Test]
    procedure DovrebbePartireConLAttivazioneSeSpento;
    /// <summary>An <c>activate</c> while it shakes stops it where it is</summary>
    [Test]
    procedure DovrebbeFermarsiConLAttivazioneMentreTrema;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.MathCore.Float.Mat3;

const
  SMapName = 'maps/shake';
  SShakingName = 'shake1';
  FRAMES_TO_SHAKE = 5;

class function TTestD3GameShaking.CreateRig(const AShakingKeys: AnsiString; const AWithShaking: Boolean): TD3MapRig;
var
  LEntity: AnsiString;
begin
  Result := TD3MapRig.Create;
  LEntity := '';
  if AWithShaking then
    LEntity := '{'#10'"classname" "func_shaking"'#10'"name" "' + SShakingName + '"'#10'"origin" "200 0 32"'#10 +
      '"size" "16 16 16"'#10 + AShakingKeys + '}'#10;
  Result.Scripts.Files.SetFile(SMapName + '.map', TD3MapRig.MapText(False) + LEntity);
  Result.Scripts.Files.SetFile(SMapName + '.script', 'void main() { }'#10);
  Result.Runner.LoadMap(SMapName + '.map');
end;

class function TTestD3GameShaking.Shaking(const ARig: TD3MapRig): TD3Shaking;
begin
  Assert.IsTrue(ARig.Game.FindEntity(SShakingName) is TD3Shaking, SShakingName);
  Result := TD3Shaking(ARig.Game.FindEntity(SShakingName));
end;

class function TTestD3GameShaking.AxisText(const ARig: TD3MapRig): string;
var
  LAxis: TIdMat3;
begin
  LAxis := Shaking(ARig).GetPhysics.GetAxis;
  Result := Format('%.6f %.6f %.6f %.6f', [LAxis.Rows[0].X, LAxis.Rows[0].Y, LAxis.Rows[0].Z, LAxis.Rows[1].Z]);
end;

procedure TTestD3GameShaking.DovrebbeEstrarreUnNumeroAllaNascitaSoloSeParte;
var
  LWithout, LOff, LOn: TD3MapRig;
  LExpected: Integer;
begin
  LWithout := nil;
  LOff := nil;
  LOn := nil;
  try
    LWithout := CreateRig('', False);
    LOff := CreateRig('"start_off" "1"'#10);
    LOn := CreateRig('');
    LExpected := LWithout.Game.RandomInt(1000000);
    Assert.AreEqual(LExpected, LOff.Game.RandomInt(1000000), 'start_off draws nothing');
    Assert.AreNotEqual(LExpected, LOn.Game.RandomInt(1000000), 'the phase is drawn');
    Assert.IsTrue(Shaking(LOn).Active);
    Assert.IsFalse(Shaking(LOff).Active);
  finally
    LOn.Free;
    LOff.Free;
    LWithout.Free;
  end;
end;

procedure TTestD3GameShaking.DovrebbeCambiareLAsseMentreTrema;
var
  LRig: TD3MapRig;
  LBefore: string;
begin
  LRig := CreateRig('"shake" "2 3 4"'#10'"period" "0.2"'#10);
  try
    LRig.Frames(1);
    LBefore := AxisText(LRig);
    LRig.Frames(FRAMES_TO_SHAKE);
    Assert.AreNotEqual(LBefore, AxisText(LRig));
  finally
    LRig.Free;
  end;
end;

procedure TTestD3GameShaking.DovrebbePartireConLAttivazioneSeSpento;
var
  LRig: TD3MapRig;
  LBefore: string;
begin
  LRig := CreateRig('"start_off" "1"'#10'"shake" "2 3 4"'#10'"period" "0.2"'#10);
  try
    LBefore := AxisText(LRig);
    LRig.Frames(FRAMES_TO_SHAKE);
    Assert.AreEqual(LBefore, AxisText(LRig), 'off');
    Assert.IsTrue(Shaking(LRig).ProcessEntityEvent(LRig.Game.GetEvents.Activate, nil));
    Assert.IsTrue(Shaking(LRig).Active);
    LRig.Frames(FRAMES_TO_SHAKE);
    Assert.AreNotEqual(LBefore, AxisText(LRig), 'on');
  finally
    LRig.Free;
  end;
end;

procedure TTestD3GameShaking.DovrebbeFermarsiConLAttivazioneMentreTrema;
var
  LRig: TD3MapRig;
  LStopped: string;
begin
  LRig := CreateRig('"shake" "2 3 4"'#10'"period" "0.2"'#10);
  try
    LRig.Frames(FRAMES_TO_SHAKE);
    Assert.IsTrue(Shaking(LRig).ProcessEntityEvent(LRig.Game.GetEvents.Activate, nil));
    Assert.IsFalse(Shaking(LRig).Active);
    LRig.Frames(1);
    LStopped := AxisText(LRig);
    LRig.Frames(FRAMES_TO_SHAKE);
    Assert.AreEqual(LStopped, AxisText(LRig));
  finally
    LRig.Free;
  end;
end;

end.
