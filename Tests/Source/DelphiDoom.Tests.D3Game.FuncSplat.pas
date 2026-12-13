{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idFuncSplat                  }
{                                                                              }
{  A game on a synthetic map. No C++ parity.                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.FuncSplat;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.FuncSplat, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameFuncSplat = class
  strict private
    FRig: TD3MapRig;
    procedure Load(const AKeys: AnsiString);
    function Splat: TD3FuncSplat;
    procedure Activate;
  public
    /// <summary>Makes the rig</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>The splat comes splatDelay after the activation and draws the material and the angle of each</summary>
    [Test]
    procedure DovrebbeScegliereIMaterialiDopoIlRitardo;
    /// <summary>With no mtr_splat key nothing is drawn</summary>
    [Test]
    procedure NonDovrebbeEstrarreSenzaMateriali;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Random;

const
  SMapName = 'p';
  SNoScript = 'void main() {}'#10;
  SName = 'splat1';
  SMaterials = '"mtr_splat1" "textures/a"'#10 + '"mtr_splat2" "textures/b"'#10;
  // the frames are of 16 ms: a quarter of a second is behind
  FRAMES_PAST_THE_DELAY = 30;
  FLOAT_TOLERANCE = 0.000001;

procedure TTestD3GameFuncSplat.Setup;
begin
  FRig := TD3MapRig.Create;
end;

procedure TTestD3GameFuncSplat.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameFuncSplat.Load(const AKeys: AnsiString);
begin
  FRig.AddMap(SMapName, SNoScript);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) + '{'#10 +
    '"classname" "func_splat"'#10 + '"name" "' + SName + '"'#10 + '"origin" "0 -200 16"'#10 + AKeys + '}'#10);
  FRig.Runner.LoadMap('maps/' + SMapName);
  FRig.Frames(2);
end;

function TTestD3GameFuncSplat.Splat: TD3FuncSplat;
begin
  Assert.IsTrue(FRig.Game.FindEntity(SName) is TD3FuncSplat, SName);
  Result := TD3FuncSplat(FRig.Game.FindEntity(SName));
end;

procedure TTestD3GameFuncSplat.Activate;
begin
  Splat.ProcessEntityEvent(FRig.Game.GetEvents.Activate, nil);
end;

procedure TTestD3GameFuncSplat.DovrebbeScegliereIMaterialiDopoIlRitardo;
var
  LRandom: TIdRandom;
begin
  Load('"splatCount" "2"'#10 + SMaterials);
  Activate;
  Assert.IsTrue(Splat.EmitterHidden, 'l''emettitore si e'' fermato');
  Assert.AreEqual(0, Splat.SplatCount);
  FRig.Frames(FRAMES_PAST_THE_DELAY);
  Assert.AreEqual(2, Splat.SplatCount);
  LRandom := TIdRandom.Create(0);
  LRandom.RandomInt(2);
  LRandom.RandomFloat;
  LRandom.RandomInt(2);
  LRandom.RandomFloat;
  Assert.AreEqual(Double(LRandom.RandomFloat), Double(FRig.Game.RandomFloat), FLOAT_TOLERANCE);
end;

procedure TTestD3GameFuncSplat.NonDovrebbeEstrarreSenzaMateriali;
var
  LRandom: TIdRandom;
begin
  Load('');
  Activate;
  FRig.Frames(FRAMES_PAST_THE_DELAY);
  Assert.AreEqual(0, Splat.SplatCount);
  LRandom := TIdRandom.Create(0);
  Assert.AreEqual(Double(LRandom.RandomFloat), Double(FRig.Game.RandomFloat), FLOAT_TOLERANCE);
end;

end.
