{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the dormancy of the          }
{  entities                                                                    }
{                                                                              }
{  Expected values worked out by hand from Entity.cpp (idEntity::DoDormantTests,}
{  CheckDormant, Event_SetNeverDormant), Mover.cpp (idMover_Periodic::Think)   }
{  and Game_local.cpp (SetupPlayerPVS, InPlayerPVS): no C++ parity (the PVS    }
{  itself has it, see DelphiDoom.Tests.D3Game.PVS).                            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.Dormancy;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.D3Game.DormancyCVar.Intf, DelphiDoom.D3Game.Entity,
  DelphiDoom.Tests.D3Game.FakeDormancyCVar, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameDormancy = class
  strict private
    FRig: TD3MapRig;
    FCVar: TD3FakeDormancyCVar;
    FCVarRef: ID3DormancyCVar;
    procedure Load(const AOrigin, AKeys: AnsiString; const ADormancy: Boolean = True);
    function Mover: TD3Entity;
    function AxisX: Single;
  public
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeNonFareLaPVSSenzaIlCvar;
    [Test]
    procedure DovrebbeFareLaPVSConIlCvar;
    [Test]
    procedure DovrebbeRestareSveglioSenzaDormienza;
    [Test]
    procedure DovrebbeAddormentarsiTagliatoFuoriDalGiocatore;
    [Test]
    procedure DovrebbeRestareSveglioNellaStessaArea;
    [Test]
    procedure DovrebbeSvegliarsiQuandoIlPortaleSiApre;
    [Test]
    procedure DovrebbeNonAddormentarsiConNeverDormant;
    [Test]
    procedure DovrebbeDareTreSecondiDopoSetNeverDormant;
    [Test]
    procedure DovrebbeAddormentarsiSenzaGiocatore;
  end;

implementation

uses
  DelphiDoom.D3Render.Types, DelphiDoom.D3Game.Types;

const
  SMapName = 'dormancy';
  SNoScript = 'void main() {}'#10;
  // two areas split by the plane x = 0 and a portal on it where the door of the rig stands: the door closes it
  SProc = 'mapProcFile003'#10 +
    'model { "_area0" 0 }'#10 +
    'model { "_area1" 0 }'#10 +
    'interAreaPortals { 2 1'#10 +
    '4 0 1 ( 0 -100 -200 ) ( 0 100 -200 ) ( 0 100 200 ) ( 0 -100 200 )'#10 +
    '}'#10 +
    'nodes { 1'#10 +
    '( 1 0 0 0 ) -2 -1'#10 +
    '}'#10;
  // in the second area, out of the trigger of the door (120 units around it)
  SFarPlayerStart = '// entity 2'#10'{'#10'"classname" "info_player_start"'#10'"origin" "400 0 20"'#10'}'#10;
  // the first area is behind the portal, the player is in the second
  FAR_ORIGIN = '-100 0 100';
  NEAR_ORIGIN = '100 100 100';
  ROTATING = '"start_on" "1"'#10;
  // a frame is 16 ms: the 3 seconds are 188 frames
  DELAY_FRAMES = 200;
  // the entity goes dormant within 5 frames of its birth
  FEW_FRAMES = 12;

{ TTestD3GameDormancy }

procedure TTestD3GameDormancy.TearDown;
begin
  FreeAndNil(FRig);
  FCVarRef := nil;
  FCVar := nil;
end;

procedure TTestD3GameDormancy.Load(const AOrigin, AKeys: AnsiString; const ADormancy: Boolean);
begin
  FCVar := TD3FakeDormancyCVar.Create(ADormancy);
  FCVarRef := FCVar;
  FRig := TD3MapRig.Create(nil, True, FCVarRef);
  FRig.AddMap(SMapName, SNoScript, True);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.proc', SProc);
  // the player starts out of the trigger of the door: its box (idPhysics_Player) would open it
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) + SFarPlayerStart +
    '// entity 3'#10'{'#10'"classname" "func_rotating"'#10'"name" "m1"'#10'"origin" "' + AOrigin + '"'#10 +
    '"size" "32 32 32"'#10 + AKeys + '}'#10);
  FRig.Runner.LoadMap('maps/' + SMapName);
  FRig.Game.SpawnPlayer(0);
end;

function TTestD3GameDormancy.Mover: TD3Entity;
begin
  Result := FRig.Game.FindEntity('m1');
  Assert.IsNotNull(Result, 'm1');
end;

function TTestD3GameDormancy.AxisX: Single;
begin
  Result := Mover.GetPhysics.GetAxis.Rows[0].X;
end;

procedure TTestD3GameDormancy.DovrebbeNonFareLaPVSSenzaIlCvar;
begin
  Load(FAR_ORIGIN, ROTATING, False);
  Assert.IsFalse(FRig.Game.IsDormancyEnabled);
  // nothing was printed of the PVS either
  Assert.IsFalse(FRig.Scripts.Log.Entries.Text.Contains('PVS data'), FRig.Scripts.Log.Entries.Text);
end;

procedure TTestD3GameDormancy.DovrebbeFareLaPVSConIlCvar;
begin
  Load(FAR_ORIGIN, ROTATING);
  Assert.IsTrue(FRig.Game.IsDormancyEnabled);
  Assert.IsTrue(FRig.Scripts.Log.Entries.Text.Contains('2 areas'), FRig.Scripts.Log.Entries.Text);
end;

procedure TTestD3GameDormancy.DovrebbeRestareSveglioSenzaDormienza;
var
  LX: Single;
begin
  Load(FAR_ORIGIN, ROTATING, False);
  FRig.Frames(DELAY_FRAMES);
  Assert.IsFalse(Mover.IsDormant);
  LX := AxisX;
  FRig.Frames(30);
  Assert.IsTrue(Abs(AxisX - LX) > 0.001, 'still turning');
end;

procedure TTestD3GameDormancy.DovrebbeAddormentarsiTagliatoFuoriDalGiocatore;
var
  LX: Single;
begin
  Load(FAR_ORIGIN, ROTATING);
  // the door closes the portal at spawn: nothing of the first area is connected to the player
  Assert.AreEqual(D3_PS_BLOCK_ALL, FRig.RenderWorld.Portals.GetPortalState(1));
  Assert.IsFalse(Mover.NeverDormant);
  // not yet: it just got closed off
  FRig.Frames(2);
  Assert.IsFalse(Mover.IsDormant);
  FRig.Frames(FEW_FRAMES);
  Assert.IsTrue(Mover.IsDormant, 'dormant within 5 frames of its birth');
  LX := AxisX;
  FRig.Frames(30);
  Assert.AreEqual(Double(LX), Double(AxisX), 0.000001);
end;

procedure TTestD3GameDormancy.DovrebbeRestareSveglioNellaStessaArea;
var
  LX: Single;
begin
  Load(NEAR_ORIGIN, ROTATING);
  FRig.Frames(DELAY_FRAMES);
  Assert.IsFalse(Mover.IsDormant);
  LX := AxisX;
  FRig.Frames(30);
  Assert.IsTrue(Abs(AxisX - LX) > 0.001, 'still turning');
end;

procedure TTestD3GameDormancy.DovrebbeSvegliarsiQuandoIlPortaleSiApre;
var
  LX: Single;
begin
  Load(FAR_ORIGIN, ROTATING);
  FRig.Frames(FEW_FRAMES);
  Assert.IsTrue(Mover.IsDormant);
  FRig.RenderWorld.Portals.SetPortalState(1, D3_PS_BLOCK_NONE);
  FRig.Frames(2);
  Assert.IsFalse(Mover.IsDormant, 'woken up');
  LX := AxisX;
  FRig.Frames(30);
  Assert.IsTrue(Abs(AxisX - LX) > 0.001, 'turning again');
  // closed again: it waits its 3 seconds before it goes back to sleep
  FRig.RenderWorld.Portals.SetPortalState(1, D3_PS_BLOCK_ALL);
  FRig.Frames(FEW_FRAMES);
  Assert.IsFalse(Mover.IsDormant);
  FRig.Frames(DELAY_FRAMES);
  Assert.IsTrue(Mover.IsDormant);
end;

procedure TTestD3GameDormancy.DovrebbeNonAddormentarsiConNeverDormant;
begin
  Load(FAR_ORIGIN, ROTATING + '"neverDormant" "1"'#10);
  Assert.IsTrue(Mover.NeverDormant);
  FRig.Frames(DELAY_FRAMES);
  Assert.IsFalse(Mover.IsDormant);
end;

procedure TTestD3GameDormancy.DovrebbeDareTreSecondiDopoSetNeverDormant;
begin
  Load(FAR_ORIGIN, ROTATING + '"neverDormant" "1"'#10);
  FRig.Frames(10);
  // Event_SetNeverDormant( 0 ): the clock of the closing off starts again
  Mover.SetNeverDormant(False);
  Assert.AreEqual(0, Mover.DormantStart);
  FRig.Frames(DELAY_FRAMES - 20);
  Assert.IsFalse(Mover.IsDormant);
  FRig.Frames(40);
  Assert.IsTrue(Mover.IsDormant);
end;

procedure TTestD3GameDormancy.DovrebbeAddormentarsiSenzaGiocatore;
begin
  Load(NEAR_ORIGIN, ROTATING);
  FRig.Game.RemoveEntity(0);
  // no player: playerPVS.i is -1 and nothing is in a connected area
  FRig.Frames(FEW_FRAMES);
  Assert.IsTrue(Mover.IsDormant);
end;

end.
