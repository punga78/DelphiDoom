{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idStaticEntity               }
{  (func_static) on a game that loads synthetic maps                           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.StaticEntity;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.StaticEntity, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameStaticEntity = class
  strict private
    FRig: TD3MapRig;
    class function Brush: AnsiString; static;
    class function StaticText(const AName, AKeys: AnsiString): AnsiString; static;
    procedure Load(const AEntities, AScript: AnsiString; const AWorldKeys: AnsiString = '');
    function Find(const AName: AnsiString): TD3StaticEntity;
    function ContentsOf(const AName: AnsiString): Integer;
    procedure Activate(const AEntity: TD3StaticEntity);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeEssereSolidoSoloConLaChiaveSolid;
    [Test]
    procedure DovrebbeNascereNascostoENonSolidoConHide;
    [Test]
    procedure DovrebbeTornareSolidoQuandoSiMostra;
    [Test]
    procedure DovrebbeNascondereQuelloInline;
    [Test]
    procedure DovrebbeNascondereTuttiConInlineAllStaticsSulMondo;
    [Test]
    procedure DovrebbeAlternareConActivateSoloSeHaLaChiaveHide;
    [Test]
    procedure DovrebbeEstrarreIlTempoDelleParticelle;
    [Test]
    procedure DovrebbeSfumareIlColoreESmettereDiPensare;
    [Test]
    procedure DovrebbePensareSubitoConRunGui;
    [Test]
    procedure DovrebbeEssereUnOggettoVeroPerGliScript;
    [Test]
    procedure DovrebbeLeggereIParametriDiShaderDalleChiavi;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec4, DelphiDoom.IdLib.Math.Random, DelphiDoom.Collision.Types,
  DelphiDoom.D3Game.EntityEvents, DelphiDoom.D3Game.Types, DelphiDoom.D3Game.Entity;

const
  SMapName = 's';
  SNoScript = 'void main() {}'#10;
  SWorldClass = '"classname" "worldspawn"'#10;
  COLOR_TOLERANCE = 0.001;

class function TTestD3GameStaticEntity.Brush: AnsiString;

  function Side(const ANormal: AnsiString): AnsiString;
  begin
    // a box of 32 units a side around the origin of the entity
    Result := '( ' + ANormal + ' -16 ) ( ( 0.0156 0 0 ) ( 0 0.0156 0 ) ) "textures/solid" 0 0 0'#10;
  end;

begin
  Result := '{'#10'brushDef3'#10'{'#10 + Side('1 0 0') + Side('-1 0 0') + Side('0 1 0') + Side('0 -1 0')
    + Side('0 0 1') + Side('0 0 -1') + '}'#10'}'#10;
end;

class function TTestD3GameStaticEntity.StaticText(const AName, AKeys: AnsiString): AnsiString;
begin
  Result := '{'#10'"classname" "func_static"'#10'"name" "' + AName + '"'#10'"model" "' + AName + '"'#10
    + '"origin" "0 200 64"'#10 + AKeys + Brush + '}'#10;
end;

procedure TTestD3GameStaticEntity.Setup;
begin
  FRig := TD3MapRig.Create;
end;

procedure TTestD3GameStaticEntity.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameStaticEntity.Load(const AEntities, AScript, AWorldKeys: AnsiString);
var
  LMap: AnsiString;
begin
  LMap := TD3MapRig.MapText(False) + AEntities;
  LMap := AnsiString(StringReplace(string(LMap), string(SWorldClass), string(SWorldClass + AWorldKeys), []));
  FRig.AddMap(SMapName, AScript);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', LMap);
  FRig.Runner.LoadMap('maps/' + SMapName);
  // the first frame serves the events posted by the spawns (hide)
  FRig.Frames(1);
end;

function TTestD3GameStaticEntity.Find(const AName: AnsiString): TD3StaticEntity;
begin
  Assert.IsTrue(FRig.Game.FindEntity(AName) is TD3StaticEntity, string(AName));
  Result := TD3StaticEntity(FRig.Game.FindEntity(AName));
end;

function TTestD3GameStaticEntity.ContentsOf(const AName: AnsiString): Integer;
begin
  Result := Find(AName).GetPhysics.GetContents;
end;

procedure TTestD3GameStaticEntity.Activate(const AEntity: TD3StaticEntity);
begin
  AEntity.ProcessEntityEvent(FRig.Game.GetEvents.Activate, AEntity);
end;

procedure TTestD3GameStaticEntity.DovrebbeEssereSolidoSoloConLaChiaveSolid;
begin
  Load(StaticText('solid1', '"solid" "1"'#10) + StaticText('ghost1', ''), SNoScript);
  Assert.AreEqual(CONTENTS_SOLID, ContentsOf('solid1'));
  Assert.AreEqual(0, ContentsOf('ghost1'));
end;

procedure TTestD3GameStaticEntity.DovrebbeNascereNascostoENonSolidoConHide;
begin
  Load(StaticText('hidden1', '"solid" "1"'#10'"hide" "1"'#10), SNoScript);
  Assert.IsTrue(Find('hidden1').IsHidden);
  Assert.AreEqual(0, ContentsOf('hidden1'));
end;

procedure TTestD3GameStaticEntity.DovrebbeTornareSolidoQuandoSiMostra;
begin
  Load(StaticText('hidden1', '"solid" "1"'#10'"hide" "1"'#10), SNoScript);
  Find('hidden1').Show;
  Assert.AreEqual(CONTENTS_SOLID, ContentsOf('hidden1'));
  Find('hidden1').Hide;
  Assert.AreEqual(0, ContentsOf('hidden1'));
end;

procedure TTestD3GameStaticEntity.DovrebbeNascondereQuelloInline;
begin
  Load(StaticText('merged1', '"inline" "1"'#10'"solid" "1"'#10) + StaticText('plain1', ''), SNoScript);
  Assert.IsTrue(Find('merged1').IsHidden);
  Assert.AreEqual(0, ContentsOf('merged1'));
  Assert.IsFalse(Find('plain1').IsHidden);
end;

procedure TTestD3GameStaticEntity.DovrebbeNascondereTuttiConInlineAllStaticsSulMondo;
begin
  Load(StaticText('plain1', '"solid" "1"'#10), SNoScript, '"inlineAllStatics" "1"'#10);
  Assert.IsTrue(Find('plain1').IsHidden);
  Assert.AreEqual(0, ContentsOf('plain1'));
end;

procedure TTestD3GameStaticEntity.DovrebbeAlternareConActivateSoloSeHaLaChiaveHide;
var
  LWithKey: TD3StaticEntity;
  LWithout: TD3StaticEntity;
begin
  Load(StaticText('switch1', '"hide" "1"'#10) + StaticText('plain1', ''), SNoScript);
  LWithKey := Find('switch1');
  LWithout := Find('plain1');

  Activate(LWithKey);
  Activate(LWithout);
  Assert.IsFalse(LWithKey.IsHidden);
  Assert.IsFalse(LWithout.IsHidden);
  Assert.IsTrue(LWithout.Active);
  Assert.AreEqual(Double(1), Double(LWithout.GetShaderParm(D3_SHADERPARM_ACTIVE)), COLOR_TOLERANCE);
  Assert.AreEqual(Double(1), Double(LWithout.GetShaderParm(D3_SHADERPARM_MODE)), COLOR_TOLERANCE);
  Assert.AreEqual(Double(-LWithout.SpawnTime / 1000), Double(LWithout.GetShaderParm(D3_SHADERPARM_TIMEOFFSET)),
    COLOR_TOLERANCE);

  Activate(LWithKey);
  Assert.IsTrue(LWithKey.IsHidden);
  Assert.IsFalse(LWithKey.Active);
end;

procedure TTestD3GameStaticEntity.DovrebbeEstrarreIlTempoDelleParticelle;
var
  LExpected: TIdRandom;
begin
  Load('{'#10'"classname" "func_static"'#10'"name" "smoke1"'#10'"model" "particles/smoke.prt"'#10'}'#10,
    SNoScript);
  LExpected := TIdRandom.Create(0);
  Assert.AreEqual(Double(LExpected.RandomInt(32767)),
    Double(Find('smoke1').GetShaderParm(D3_SHADERPARM_TIMEOFFSET)), COLOR_TOLERANCE);
  // the draw is part of the sequence of the game
  Assert.AreEqual(Double(LExpected.RandomFloat), Double(FRig.Game.RandomFloat), COLOR_TOLERANCE);
end;

procedure TTestD3GameStaticEntity.DovrebbeSfumareIlColoreESmettereDiPensare;
var
  LEntity: TD3StaticEntity;
begin
  Load(StaticText('lamp1', '"_color" "1 0 0"'#10), SNoScript);
  LEntity := Find('lamp1');
  Assert.AreEqual(Double(1), Double(LEntity.GetColor.W), COLOR_TOLERANCE);

  LEntity.Fade(TIdVec4.Create(0, 1, 0, 1), 0.1);
  Assert.IsTrue((LEntity.ThinkFlags and D3_TH_THINK) <> 0);
  FRig.Frames(3);
  Assert.IsTrue((LEntity.GetColor.X > 0) and (LEntity.GetColor.X < 1), 'a meta della sfumatura');

  FRig.Frames(20);
  Assert.AreEqual(Double(0), Double(LEntity.GetColor.X), COLOR_TOLERANCE);
  Assert.AreEqual(Double(1), Double(LEntity.GetColor.Y), COLOR_TOLERANCE);
  Assert.AreEqual(0, LEntity.ThinkFlags and D3_TH_THINK);
end;

procedure TTestD3GameStaticEntity.DovrebbePensareSubitoConRunGui;
begin
  Load(StaticText('screen1', '"runGui" "1"'#10), SNoScript);
  Assert.IsTrue(Find('screen1').RunGui);
  Assert.IsTrue(Find('screen1').IsActive);
end;

procedure TTestD3GameStaticEntity.DovrebbeEssereUnOggettoVeroPerGliScript;
begin
  Load(StaticText('func_static_1', '"solid" "1"'#10),
    'scriptEvent void hide();'#10 +
    'scriptEvent float isHidden();'#10 +
    'void main() {'#10 +
    '  $func_static_1.hide();'#10 +
    '  if ( $func_static_1.isHidden() ) { sys.println( "static hidden" ); }'#10 +
    '}'#10);
  FRig.Frames(2);
  Assert.IsTrue(FRig.Scripts.Printed.Contains('static hidden'), FRig.Scripts.Printed);
  Assert.AreEqual(0, ContentsOf('func_static_1'));
end;

procedure TTestD3GameStaticEntity.DovrebbeLeggereIParametriDiShaderDalleChiavi;
var
  LEntity: TD3StaticEntity;
begin
  Load(StaticText('lamp1', '"shaderParm3" "0.5"'#10'"shaderParm7" "1"'#10'"shaderParm11" "2"'#10), SNoScript);
  LEntity := Find('lamp1');
  Assert.AreEqual(Double(0.5), Double(LEntity.GetColor.W), COLOR_TOLERANCE);
  Assert.AreEqual(Double(2), Double(LEntity.GetShaderParm(11)), COLOR_TOLERANCE);

  Activate(LEntity);
  Assert.AreEqual(Double(0), Double(LEntity.GetShaderParm(D3_SHADERPARM_MODE)), COLOR_TOLERANCE);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameStaticEntity);

end.
