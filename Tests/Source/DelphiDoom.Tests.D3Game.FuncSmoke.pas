{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idFuncSmoke without the      }
{  smoke of the game                                                           }
{                                                                              }
{  Expected values worked out by hand from Misc.cpp (idFuncSmoke): no C++      }
{  parity.                                                                     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.FuncSmoke;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.D3Game.FuncSmoke, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameFuncSmoke = class
  strict private
    class function CreateRig(const ASmokeKeys: AnsiString): TD3MapRig; static;
    class function Smoke(const ARig: TD3MapRig): TD3FuncSmoke; static;
    class function UpdatesParticles(const ARig: TD3MapRig): Boolean; static;
  public
    /// <summary>With a <c>smoke</c> it updates its particles from the spawn and starts again at the end</summary>
    [Test]
    procedure DovrebbeEmettereDallaNascitaConUnFumo;
    /// <summary>With <c>start_off</c> it waits for an <c>activate</c></summary>
    [Test]
    procedure DovrebbeAspettareLAttivazioneConStartOff;
    /// <summary>An <c>activate</c> while it emits lets the system end</summary>
    [Test]
    procedure DovrebbeNonRipartireSeAttivatoMentreEmette;
    /// <summary>Without <c>smoke</c> it does nothing</summary>
    [Test]
    procedure NonDovrebbeFareNullaSenzaFumo;
    /// <summary>It is not solid</summary>
    [Test]
    procedure NonDovrebbeEssereSolido;
    /// <summary>Each think that emits draws a number of the game (CRandomFloat)</summary>
    [Test]
    procedure DovrebbeEstrarreUnNumeroAOgniPensiero;
  end;

implementation

uses
  DelphiDoom.D3Game.Types;

const
  SMapName = 'maps/smoke';
  SSmokeName = 'smoke1';
  SSmokeKey = '"smoke" "rig_smoke.prt"'#10;
  FRAMES_TO_EMIT = 4;

class function TTestD3GameFuncSmoke.CreateRig(const ASmokeKeys: AnsiString): TD3MapRig;
begin
  Result := TD3MapRig.Create;
  Result.Scripts.Files.SetFile(SMapName + '.map', TD3MapRig.MapText(False) +
    '{'#10'"classname" "func_smoke"'#10'"name" "' + SSmokeName + '"'#10'"origin" "200 0 32"'#10 +
    '"size" "16 16 16"'#10 + ASmokeKeys + '}'#10);
  Result.Scripts.Files.SetFile(SMapName + '.script', 'void main() { }'#10);
  Result.Runner.LoadMap(SMapName + '.map');
end;

class function TTestD3GameFuncSmoke.Smoke(const ARig: TD3MapRig): TD3FuncSmoke;
begin
  Assert.IsTrue(ARig.Game.FindEntity(SSmokeName) is TD3FuncSmoke, SSmokeName);
  Result := TD3FuncSmoke(ARig.Game.FindEntity(SSmokeName));
end;

class function TTestD3GameFuncSmoke.UpdatesParticles(const ARig: TD3MapRig): Boolean;
begin
  Result := (Smoke(ARig).ThinkFlags and D3_TH_UPDATEPARTICLES) <> 0;
end;

procedure TTestD3GameFuncSmoke.DovrebbeEmettereDallaNascitaConUnFumo;
var
  LRig: TD3MapRig;
begin
  LRig := CreateRig(SSmokeKey);
  try
    Assert.IsTrue(UpdatesParticles(LRig));
    Assert.IsTrue(Smoke(LRig).Restart);
    Assert.AreEqual(LRig.Game.Time, Smoke(LRig).SmokeTime);
    Assert.AreEqual('rig_smoke.prt', string(Smoke(LRig).SmokeName));
  finally
    LRig.Free;
  end;
end;

procedure TTestD3GameFuncSmoke.DovrebbeAspettareLAttivazioneConStartOff;
var
  LRig: TD3MapRig;
begin
  LRig := CreateRig(SSmokeKey + '"start_off" "1"'#10);
  try
    Assert.IsFalse(UpdatesParticles(LRig));
    Assert.AreEqual(0, Smoke(LRig).SmokeTime);
    Assert.IsFalse(Smoke(LRig).Restart);
    LRig.Frames(FRAMES_TO_EMIT);
    Assert.IsTrue(Smoke(LRig).ProcessEntityEvent(LRig.Game.GetEvents.Activate, nil));
    Assert.IsTrue(UpdatesParticles(LRig));
    Assert.IsTrue(Smoke(LRig).Restart);
    Assert.AreEqual(LRig.Game.Time, Smoke(LRig).SmokeTime);
  finally
    LRig.Free;
  end;
end;

procedure TTestD3GameFuncSmoke.DovrebbeNonRipartireSeAttivatoMentreEmette;
var
  LRig: TD3MapRig;
begin
  LRig := CreateRig(SSmokeKey);
  try
    LRig.Frames(FRAMES_TO_EMIT);
    Assert.IsTrue(Smoke(LRig).ProcessEntityEvent(LRig.Game.GetEvents.Activate, nil));
    Assert.IsFalse(Smoke(LRig).Restart);
    Assert.IsTrue(UpdatesParticles(LRig), 'the system ends by itself');
  finally
    LRig.Free;
  end;
end;

procedure TTestD3GameFuncSmoke.NonDovrebbeFareNullaSenzaFumo;
var
  LRig: TD3MapRig;
begin
  LRig := CreateRig('');
  try
    Assert.IsFalse(UpdatesParticles(LRig));
    Assert.AreEqual(0, Smoke(LRig).SmokeTime);
  finally
    LRig.Free;
  end;
end;

procedure TTestD3GameFuncSmoke.NonDovrebbeEssereSolido;
var
  LRig: TD3MapRig;
begin
  LRig := CreateRig(SSmokeKey);
  try
    Assert.AreEqual(0, Smoke(LRig).GetPhysics.GetContents);
  finally
    LRig.Free;
  end;
end;

procedure TTestD3GameFuncSmoke.DovrebbeEstrarreUnNumeroAOgniPensiero;
var
  LOff, LOn: TD3MapRig;
begin
  LOff := nil;
  LOn := nil;
  try
    LOff := CreateRig(SSmokeKey + '"start_off" "1"'#10);
    LOn := CreateRig(SSmokeKey);
    // the spawn draws nothing: the generators are the same before the first frame
    Assert.AreEqual(LOff.Game.RandomInt(1000000), LOn.Game.RandomInt(1000000), 'at the spawn');
    LOff.Frames(1);
    LOn.Frames(1);
    Assert.AreNotEqual(LOff.Game.RandomInt(1000000), LOn.Game.RandomInt(1000000), 'after a think');
  finally
    LOn.Free;
    LOff.Free;
  end;
end;

end.
