{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the colour and the shader    }
{  parameters of idEntity and their script events, on synthetic maps           }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.ShaderParms;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.Entity, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameShaderParms = class
  strict private
    FRig: TD3MapRig;
    class function LampText(const AName, AKeys: AnsiString): AnsiString; static;
    procedure Load(const AEntities, AScript: AnsiString);
    function Find(const AName: AnsiString): TD3Entity;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeEssereBiancoSenzaChiavi;
    [Test]
    procedure DovrebbeLeggereColoreEParametriDalleChiavi;
    [Test]
    procedure DovrebbeLasciareLAlfaConIlColoreSenzaAlfa;
    [Test]
    procedure DovrebbeIgnorareUnIndiceFuoriIntervallo;
    [Test]
    procedure DovrebbeRispondereAgliEventiDegliScript;
    [Test]
    procedure DovrebbeDareErroreSeSiLeggeUnIndiceFuoriIntervallo;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec4, DelphiDoom.DoomScript.Types, DelphiDoom.D3Game.Types;

const
  SMapName = 'p';
  SNoScript = 'void main() {}'#10;
  PARM_TOLERANCE = 0.001;

class function TTestD3GameShaderParms.LampText(const AName, AKeys: AnsiString): AnsiString;
begin
  Result := '{'#10'"classname" "func_static"'#10'"name" "' + AName + '"'#10 + AKeys + '}'#10;
end;

procedure TTestD3GameShaderParms.Setup;
begin
  FRig := TD3MapRig.Create;
end;

procedure TTestD3GameShaderParms.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameShaderParms.Load(const AEntities, AScript: AnsiString);
begin
  FRig.AddMap(SMapName, AScript);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) + AEntities);
  FRig.Runner.LoadMap('maps/' + SMapName);
  FRig.Frames(1);
end;

function TTestD3GameShaderParms.Find(const AName: AnsiString): TD3Entity;
begin
  Result := FRig.Game.FindEntity(AName);
  Assert.IsTrue(Assigned(Result), string(AName));
end;

procedure TTestD3GameShaderParms.DovrebbeEssereBiancoSenzaChiavi;
var
  LColor: TIdVec4;
begin
  Load('', SNoScript);
  LColor := Find('door1').GetColor;
  Assert.AreEqual(Double(1), Double(LColor.X), PARM_TOLERANCE);
  Assert.AreEqual(Double(1), Double(LColor.W), PARM_TOLERANCE);
  Assert.AreEqual(Double(0), Double(Find('door1').GetShaderParm(D3_SHADERPARM_MODE)), PARM_TOLERANCE);
end;

procedure TTestD3GameShaderParms.DovrebbeLeggereColoreEParametriDalleChiavi;
var
  LEntity: TD3Entity;
begin
  Load(LampText('lamp1', '"_color" "0.5 0.25 0"'#10'"shaderParm3" "0.5"'#10'"shaderParm9" "4"'#10), SNoScript);
  LEntity := Find('lamp1');
  Assert.AreEqual(Double(0.5), Double(LEntity.GetColor.X), PARM_TOLERANCE);
  Assert.AreEqual(Double(0.25), Double(LEntity.GetColor.Y), PARM_TOLERANCE);
  Assert.AreEqual(Double(0.5), Double(LEntity.GetColor.W), PARM_TOLERANCE);
  Assert.AreEqual(Double(4), Double(LEntity.GetShaderParm(9)), PARM_TOLERANCE);
end;

procedure TTestD3GameShaderParms.DovrebbeLasciareLAlfaConIlColoreSenzaAlfa;
var
  LEntity: TD3Entity;
begin
  Load(LampText('lamp1', '"shaderParm3" "0.5"'#10), SNoScript);
  LEntity := Find('lamp1');
  LEntity.SetColor(0.1, 0.2, 0.3);
  Assert.AreEqual(Double(0.3), Double(LEntity.GetColor.Z), PARM_TOLERANCE);
  Assert.AreEqual(Double(0.5), Double(LEntity.GetColor.W), PARM_TOLERANCE);
  LEntity.SetColor(TIdVec4.Create(1, 1, 1, 0.75));
  Assert.AreEqual(Double(0.75), Double(LEntity.GetColor.W), PARM_TOLERANCE);
end;

procedure TTestD3GameShaderParms.DovrebbeIgnorareUnIndiceFuoriIntervallo;
var
  LEntity: TD3Entity;
begin
  Load(LampText('lamp1', ''), SNoScript);
  LEntity := Find('lamp1');
  LEntity.SetShaderParm(D3_MAX_SHADER_PARMS, 5);
  LEntity.SetShaderParm(-1, 5);
  Assert.AreEqual(Double(1), Double(LEntity.GetColor.X), PARM_TOLERANCE);
  Assert.AreEqual(Double(0), Double(LEntity.GetShaderParm(D3_MAX_SHADER_PARMS - 1)), PARM_TOLERANCE);
end;

procedure TTestD3GameShaderParms.DovrebbeRispondereAgliEventiDegliScript;
var
  LColor: TIdVec4;
begin
  Load(LampText('lamp1', '') + LampText('lamp2', ''),
    'scriptEvent void setColor( float red, float green, float blue );'#10 +
    'scriptEvent vector getColor();'#10 +
    'scriptEvent void setShaderParm( float parm, float value );'#10 +
    'scriptEvent float getShaderParm( float parm );'#10 +
    'scriptEvent void setShaderParms( float parm0, float parm1, float parm2, float parm3 );'#10 +
    'void main() {'#10 +
    '  vector c;'#10 +
    '  float v;'#10 +
    '  $lamp1.setShaderParms( 0.1, 0.2, 0.3, 0.4 );'#10 +
    '  c = $lamp1.getColor();'#10 +
    '  $lamp2.setColor( c_z, c_y, c_x );'#10 +
    '  $lamp1.setShaderParm( 8, 3 );'#10 +
    '  v = $lamp1.getShaderParm( 8 );'#10 +
    '  $lamp2.setShaderParm( 9, v );'#10 +
    '}'#10);
  FRig.Frames(2);

  LColor := Find('lamp2').GetColor;
  Assert.AreEqual(Double(0.3), Double(LColor.X), PARM_TOLERANCE);
  Assert.AreEqual(Double(0.2), Double(LColor.Y), PARM_TOLERANCE);
  Assert.AreEqual(Double(0.1), Double(LColor.Z), PARM_TOLERANCE);
  Assert.AreEqual(Double(1), Double(LColor.W), PARM_TOLERANCE);
  Assert.AreEqual(Double(0.4), Double(Find('lamp1').GetColor.W), PARM_TOLERANCE);
  Assert.AreEqual(Double(3), Double(Find('lamp2').GetShaderParm(9)), PARM_TOLERANCE);
end;

procedure TTestD3GameShaderParms.DovrebbeDareErroreSeSiLeggeUnIndiceFuoriIntervallo;
var
  LEntity: TD3Entity;
  LArgs: TDoomScriptEventArgs;
begin
  Load(LampText('lamp1', ''), SNoScript);
  LEntity := Find('lamp1');
  LArgs := Default(TDoomScriptEventArgs);
  LArgs[0].Kind := DS_EVENT_INTEGER;
  LArgs[0].IntValue := D3_MAX_SHADER_PARMS;
  Assert.WillRaise(
    procedure
    begin
      LEntity.ProcessEvent(FRig.Game.GetEvents.GetShaderParm, LArgs);
    end, ED3GameException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameShaderParms);

end.
