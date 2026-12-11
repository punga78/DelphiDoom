{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idLight and the targets of   }
{  the lights on synthetic maps                                                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.Light;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Light, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameLight = class
  strict private
    FRig: TD3MapRig;
    class function EntityText(const AClassname, AName, AKeys: AnsiString): AnsiString; static;
    procedure Load(const AEntities: AnsiString; const AScript: AnsiString = 'void main() {}'#10);
    function Light(const AName: AnsiString): TD3Light;
    procedure Activate(const AName: AnsiString);
    procedure CheckColor(const AName: AnsiString; const ARed, AGreen, ABlue: Double);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeLeggereIParametriDiUnaLucePuntiforme;
    [Test]
    procedure DovrebbeLasciareNeraUnaLuceConProiezioneIncompleta;
    [Test]
    procedure DovrebbePartireSpentaERiaccendersiConActivate;
    [Test]
    procedure DovrebbeScendereDiUnLivelloAOgniActivate;
    [Test]
    procedure DovrebbeContareLeAttivazioni;
    [Test]
    procedure DovrebbeCambiareColoreEParametriDagliScript;
    [Test]
    procedure DovrebbeSpegnersiQuandoVieneNascosta;
    [Test]
    procedure DovrebbeSfumareConIBersagliDelleLuci;
    [Test]
    procedure DovrebbeScrivereIlTempoNellaLuce;
    [Test]
    procedure DovrebbeRompersiConBreakEAttivareIBersagli;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Game.Types;

const
  SMapName = 'l';
  PARM_TOLERANCE = 0.001;
  // more than the 100 ms of the fade
  FADE_FRAMES = 20;

class function TTestD3GameLight.EntityText(const AClassname, AName, AKeys: AnsiString): AnsiString;
begin
  Result := '{'#10'"classname" "' + AClassname + '"'#10'"name" "' + AName + '"'#10 + AKeys + '}'#10;
end;

procedure TTestD3GameLight.Setup;
begin
  FRig := TD3MapRig.Create;
end;

procedure TTestD3GameLight.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameLight.Load(const AEntities: AnsiString; const AScript: AnsiString);
begin
  FRig.AddMap(SMapName, AScript);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) + AEntities);
  FRig.Runner.LoadMap('maps/' + SMapName);
  // the first frame serves the events posted by the spawns and runs the main of the map
  FRig.Frames(1);
end;

function TTestD3GameLight.Light(const AName: AnsiString): TD3Light;
var
  LEntity: TD3Entity;
begin
  LEntity := FRig.Game.FindEntity(AName);
  Assert.IsTrue(LEntity is TD3Light, string(AName));
  Result := TD3Light(LEntity);
end;

procedure TTestD3GameLight.Activate(const AName: AnsiString);
var
  LEntity: TD3Entity;
begin
  LEntity := FRig.Game.FindEntity(AName);
  Assert.IsTrue(Assigned(LEntity), string(AName));
  LEntity.ProcessEntityEvent(FRig.Game.GetEvents.Activate, LEntity);
end;

procedure TTestD3GameLight.CheckColor(const AName: AnsiString; const ARed, AGreen, ABlue: Double);
var
  LLight: TD3Light;
begin
  LLight := Light(AName);
  Assert.AreEqual(ARed, Double(LLight.GetColor.X), PARM_TOLERANCE, 'red');
  Assert.AreEqual(AGreen, Double(LLight.GetColor.Y), PARM_TOLERANCE, 'green');
  Assert.AreEqual(ABlue, Double(LLight.GetColor.Z), PARM_TOLERANCE, 'blue');
end;

procedure TTestD3GameLight.DovrebbeLeggereIParametriDiUnaLucePuntiforme;
begin
  Load(EntityText('light', 'lamp', '"_color" "0.5 0.25 1"'#10'"light" "100"'#10)
    + EntityText('light', 'big', '"light_radius" "1 2 3"'#10));
  Assert.IsTrue(Light('lamp').RenderLight.PointLight);
  Assert.AreEqual(Double(100), Double(Light('lamp').RenderLight.Radius.Y), PARM_TOLERANCE);
  Assert.AreEqual(Double(3), Double(Light('big').RenderLight.Radius.Z), PARM_TOLERANCE);
  Assert.AreEqual('lights/squarelight1', string(Light('lamp').RenderLight.Shader));
  Assert.AreEqual(Double(1), Double(Light('lamp').RenderLight.ShaderParms[D3_SHADERPARM_ALPHA]), PARM_TOLERANCE);
  CheckColor('lamp', 0.5, 0.25, 1);
end;

procedure TTestD3GameLight.DovrebbeLasciareNeraUnaLuceConProiezioneIncompleta;
begin
  Load(EntityText('light', 'lamp', '"light_target" "0 0 -1"'#10));
  CheckColor('lamp', 0, 0, 0);
  Assert.IsTrue(FRig.Scripts.Log.Entries.Text.Contains('has bad target info'), FRig.Scripts.Log.Entries.Text);
end;

procedure TTestD3GameLight.DovrebbePartireSpentaERiaccendersiConActivate;
begin
  Load(EntityText('light', 'lamp', '"_color" "1 0.5 0"'#10'"start_off" "1"'#10));
  CheckColor('lamp', 0, 0, 0);
  Assert.AreEqual(0, Light('lamp').CurrentLevel);
  Activate('lamp');
  CheckColor('lamp', 1, 0.5, 0);
  // the entity has the same colour as its light
  Assert.AreEqual(Double(0.5), Double(Light('lamp').GetShaderParm(D3_SHADERPARM_GREEN)), PARM_TOLERANCE);
  Activate('lamp');
  CheckColor('lamp', 0, 0, 0);
end;

procedure TTestD3GameLight.DovrebbeScendereDiUnLivelloAOgniActivate;
begin
  Load(EntityText('light', 'lamp', '"levels" "2"'#10));
  Activate('lamp');
  CheckColor('lamp', 0.5, 0.5, 0.5);
  Activate('lamp');
  CheckColor('lamp', 0, 0, 0);
  Activate('lamp');
  CheckColor('lamp', 1, 1, 1);
end;

procedure TTestD3GameLight.DovrebbeContareLeAttivazioni;
begin
  Load(EntityText('light', 'lamp', '"count" "2"'#10));
  Activate('lamp');
  CheckColor('lamp', 1, 1, 1);
  Activate('lamp');
  CheckColor('lamp', 0, 0, 0);
end;

procedure TTestD3GameLight.DovrebbeCambiareColoreEParametriDagliScript;
begin
  Load(EntityText('light', 'lamp', ''),
    'scriptEvent void setColor( float red, float green, float blue );'#10 +
    'scriptEvent void setLightParm( float parm, float value );'#10 +
    'scriptEvent void setRadius( float radius );'#10 +
    'void main() {'#10 +
    '  $lamp.setColor( 0, 1, 0 );'#10 +
    '  $lamp.setLightParm( 7, 3 );'#10 +
    '  $lamp.setRadius( 50 );'#10 +
    '}'#10);
  CheckColor('lamp', 0, 1, 0);
  Assert.AreEqual(Double(3), Double(Light('lamp').RenderLight.ShaderParms[D3_SHADERPARM_MODE]), PARM_TOLERANCE);
  Assert.AreEqual(Double(50), Double(Light('lamp').RenderLight.Radius.X), PARM_TOLERANCE);
  // setLightParm is only of the light, not of the entity
  Assert.AreEqual(Double(0), Double(Light('lamp').GetShaderParm(D3_SHADERPARM_MODE)), PARM_TOLERANCE);
end;

procedure TTestD3GameLight.DovrebbeSpegnersiQuandoVieneNascosta;
begin
  Load(EntityText('light', 'lamp', ''),
    'scriptEvent void hide();'#10'void main() { $lamp.hide(); }'#10);
  Assert.IsTrue(Light('lamp').IsHidden);
  CheckColor('lamp', 0, 0, 0);
end;

procedure TTestD3GameLight.DovrebbeSfumareConIBersagliDelleLuci;
begin
  Load(EntityText('light', 'lamp', '"_color" "1 0 0"'#10)
    + EntityText('target_lightfadeout', 'fadeout', '"target" "lamp"'#10'"fadetime" "0.1"'#10)
    + EntityText('target_lightfadein', 'fadein', '"target" "lamp"'#10'"fadetime" "0.1"'#10));
  Activate('fadeout');
  FRig.Frames(3);
  Assert.IsTrue((Light('lamp').GetColor.X > 0) and (Light('lamp').GetColor.X < 1), 'a meta della sfumatura');
  FRig.Frames(FADE_FRAMES);
  CheckColor('lamp', 0, 0, 0);
  Assert.AreEqual(0, Light('lamp').ThinkFlags and D3_TH_THINK);

  Activate('fadein');
  FRig.Frames(FADE_FRAMES);
  CheckColor('lamp', 1, 0, 0);
end;

procedure TTestD3GameLight.DovrebbeScrivereIlTempoNellaLuce;
begin
  Load(EntityText('light', 'lamp', '')
    + EntityText('target_setshadertime', 'clock', '"target" "lamp"'#10));
  FRig.Frames(5);
  Activate('clock');
  Assert.AreEqual(Double(-FRig.Game.Time / 1000),
    Double(Light('lamp').RenderLight.ShaderParms[D3_SHADERPARM_TIMEOFFSET]), PARM_TOLERANCE);
end;

procedure TTestD3GameLight.DovrebbeRompersiConBreakEAttivareIBersagli;
begin
  Load(EntityText('light', 'lamp', '"break" "1"'#10'"mtr_broken" "lights/broken"'#10'"target" "other"'#10)
    + EntityText('light', 'other', '"start_off" "1"'#10));
  Activate('lamp');
  Assert.AreEqual('lights/broken', string(Light('lamp').RenderLight.Shader));
  Assert.AreEqual(Double(1), Double(Light('lamp').GetShaderParm(D3_SHADERPARM_MODE)), PARM_TOLERANCE);
  CheckColor('other', 1, 1, 1);
  // broken once: the next activate switches it off
  Activate('lamp');
  CheckColor('lamp', 0, 0, 0);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameLight);

end.
