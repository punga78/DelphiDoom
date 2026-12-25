{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idCombatNode                 }
{                                                                              }
{  Expected values worked out by hand from AI.cpp (idCombatNode::Spawn,        }
{  EntityInView, Event_Activate, Event_MarkUsed): no C++ parity.               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.CombatNode;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.D3Game.CombatNode, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameCombatNode = class
  strict private
    FRig: TD3MapRig;
    procedure Load(const AKeys: AnsiString);
    function Node: TD3CombatNode;
    function InView(const AX, AY, AZ: Single; const AHealth: Integer = 100): Boolean;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>The heights around the origin plus <c>offset</c> and the two sides of a cone of 90 degrees</summary>
    [Test]
    procedure DovrebbeCalcolareAltezzeEConoAllaNascita;
    /// <summary>An actor in front, in the cone and between <c>min</c> and <c>max</c> is in view</summary>
    [Test]
    procedure DovrebbeVedereUnAttoreNelCono;
    /// <summary>Out of the cone, of the distances, of the heights, or dead, it is not</summary>
    [Test]
    [TestCase('FuoriASinistra', '100,150,0,100')]
    [TestCase('FuoriADestra', '100,-150,0,100')]
    [TestCase('OltreIlMassimo', '300,0,0,100')]
    [TestCase('PrimaDelMinimo', '10,0,0,100')]
    [TestCase('TroppoInAlto', '100,0,100,100')]
    [TestCase('TroppoInBasso', '100,0,-100,100')]
    [TestCase('Morto', '100,0,0,0')]
    procedure NonDovrebbeVedereFuoriDalCono(const AX, AY, AZ: Single; const AHealth: Integer);
    /// <summary><c>activate</c> switches the node, <c>start_off</c> starts it off</summary>
    [Test]
    procedure DovrebbeAccendereESpegnereConLAttivazione;
    /// <summary><c>markUsed</c> switches it off only with <c>use_once</c></summary>
    [Test]
    [TestCase('ConUseOnce', '1,True')]
    [TestCase('SenzaUseOnce', '0,False')]
    procedure DovrebbeSpegnersiDopoLUsoSoloConUseOnce(const AUseOnce: Integer; const AExpected: Boolean);
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.D3Game.Entity;

const
  SMapName = 'maps/node';
  SNodeName = 'node1';
  SNodeKeys = '"min" "16"'#10'"max" "256"'#10'"height" "64"'#10'"fov" "90"'#10'"offset" "0 0 10"'#10;
  TOLERANCE = 0.0001;

procedure TTestD3GameCombatNode.Setup;
begin
  FRig := TD3MapRig.Create;
end;

procedure TTestD3GameCombatNode.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameCombatNode.Load(const AKeys: AnsiString);
begin
  FRig.Scripts.Files.SetFile(SMapName + '.map', TD3MapRig.MapText(False) +
    '{'#10'"classname" "ai_attackcone"'#10'"name" "' + SNodeName + '"'#10'"origin" "-300 0 0"'#10 + AKeys + '}'#10);
  FRig.Scripts.Files.SetFile(SMapName + '.script', 'void main() { }'#10);
  FRig.Runner.LoadMap(SMapName + '.map');
end;

function TTestD3GameCombatNode.Node: TD3CombatNode;
begin
  Assert.IsTrue(FRig.Game.FindEntity(SNodeName) is TD3CombatNode, SNodeName);
  Result := TD3CombatNode(FRig.Game.FindEntity(SNodeName));
end;

// an actor of the bounds of the player (-16 -16 0, 16 16 72) at a point relative to the node
function TTestD3GameCombatNode.InView(const AX, AY, AZ: Single; const AHealth: Integer): Boolean;
begin
  Result := Node.EntityInView(AHealth, TIdVec3.Create(-16, -16, 0), TIdVec3.Create(16, 16, 72),
    TIdVec3.Create(-300 + AX, AY, AZ));
end;

procedure TTestD3GameCombatNode.DovrebbeCalcolareAltezzeEConoAllaNascita;
begin
  Load(SNodeKeys);
  Assert.AreEqual(Single(-22), Node.MinHeight, TOLERANCE);
  Assert.AreEqual(Single(42), Node.MaxHeight, TOLERANCE);
  // yaw 0: the left side at -45 degrees, the right side at 45
  Assert.AreEqual(Single(Sqrt(0.5)), Node.ConeLeft.X, TOLERANCE);
  Assert.AreEqual(Single(-Sqrt(0.5)), Node.ConeLeft.Y, TOLERANCE);
  Assert.AreEqual(Single(Sqrt(0.5)), Node.ConeRight.X, TOLERANCE);
  Assert.AreEqual(Single(Sqrt(0.5)), Node.ConeRight.Y, TOLERANCE);
  Assert.IsFalse(Node.IsDisabled);
end;

procedure TTestD3GameCombatNode.DovrebbeVedereUnAttoreNelCono;
begin
  Load(SNodeKeys);
  Assert.IsTrue(InView(100, 0, 0));
  Assert.IsTrue(InView(200, 50, 0));
end;

procedure TTestD3GameCombatNode.NonDovrebbeVedereFuoriDalCono(const AX, AY, AZ: Single; const AHealth: Integer);
begin
  Load(SNodeKeys);
  Assert.IsFalse(InView(AX, AY, AZ, AHealth));
end;

procedure TTestD3GameCombatNode.DovrebbeAccendereESpegnereConLAttivazione;
begin
  Load(SNodeKeys + '"start_off" "1"'#10);
  Assert.IsTrue(Node.IsDisabled);
  Assert.IsTrue(Node.ProcessEntityEvent(FRig.Game.GetEvents.Activate, nil));
  Assert.IsFalse(Node.IsDisabled);
  Assert.IsTrue(Node.ProcessEntityEvent(FRig.Game.GetEvents.Activate, nil));
  Assert.IsTrue(Node.IsDisabled);
end;

procedure TTestD3GameCombatNode.DovrebbeSpegnersiDopoLUsoSoloConUseOnce(const AUseOnce: Integer;
  const AExpected: Boolean);
begin
  Load(SNodeKeys + AnsiString(Format('"use_once" "%d"'#10, [AUseOnce])));
  Assert.IsTrue(Node.ProcessEvent(FRig.Scripts.Machine.Events.FindEvent('markUsed')));
  Assert.AreEqual(AExpected, Node.IsDisabled);
end;

end.
