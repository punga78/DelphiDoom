{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - idFuncEmitter                }
{                                                                              }
{  A game on a synthetic map. No C++ parity.                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.FuncEmitter;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.D3Game.FuncEmitter, DelphiDoom.Tests.D3Game.MapRig;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameFuncEmitter = class
  strict private
    FRig: TD3MapRig;
    procedure Load(const AKeys: AnsiString);
    function Emitter: TD3FuncEmitter;
    procedure Activate;
    function GameSeconds: Double;
    function Parm(const AIndex: Integer): Double;
  public
    /// <summary>Makes the rig</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>With no key the emitter is running</summary>
    [Test]
    procedure DovrebbeNascereAcceso;
    /// <summary>start_off: stop time of one millisecond</summary>
    [Test]
    procedure DovrebbeNascereFermoConStartOff;
    /// <summary>activate stops and starts it</summary>
    [Test]
    procedure DovrebbeFermareERiavviareConLAttivazione;
    /// <summary>cycleTrigger</summary>
    [Test]
    procedure DovrebbeRiavviareSempreConCycleTrigger;
    /// <summary>A particle model draws the time offset of the static entity</summary>
    [Test]
    procedure DovrebbeEstrarreLoScostamentoDelleParticelle;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Random, DelphiDoom.D3Game.Types;

const
  SMapName = 'm';
  SNoScript = 'void main() {}'#10;
  SName = 'emitter1';
  PARM_TOLERANCE = 0.000001;

procedure TTestD3GameFuncEmitter.Setup;
begin
  FRig := TD3MapRig.Create;
end;

procedure TTestD3GameFuncEmitter.TearDown;
begin
  FreeAndNil(FRig);
end;

procedure TTestD3GameFuncEmitter.Load(const AKeys: AnsiString);
begin
  FRig.AddMap(SMapName, SNoScript);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) + '{'#10 +
    '"classname" "func_emitter"'#10 + '"name" "' + SName + '"'#10 + '"origin" "0 -200 16"'#10 + AKeys + '}'#10);
  FRig.Runner.LoadMap('maps/' + SMapName);
  FRig.Frames(2);
end;

function TTestD3GameFuncEmitter.Emitter: TD3FuncEmitter;
begin
  Assert.IsTrue(FRig.Game.FindEntity(SName) is TD3FuncEmitter, SName);
  Result := TD3FuncEmitter(FRig.Game.FindEntity(SName));
end;

procedure TTestD3GameFuncEmitter.Activate;
begin
  Emitter.ProcessEntityEvent(FRig.Game.GetEvents.Activate, nil);
end;

function TTestD3GameFuncEmitter.GameSeconds: Double;
begin
  Result := FRig.Game.GetTime * 0.001;
end;

function TTestD3GameFuncEmitter.Parm(const AIndex: Integer): Double;
begin
  Result := Emitter.GetShaderParm(AIndex);
end;

procedure TTestD3GameFuncEmitter.DovrebbeNascereAcceso;
begin
  Load('');
  Assert.IsFalse(Emitter.EmitterHidden);
  Assert.AreEqual(0.0, Parm(D3_SHADERPARM_PARTICLE_STOPTIME), PARM_TOLERANCE);
end;

procedure TTestD3GameFuncEmitter.DovrebbeNascereFermoConStartOff;
begin
  Load('"start_off" "1"'#10);
  Assert.IsTrue(Emitter.EmitterHidden);
  Assert.AreEqual(0.001, Parm(D3_SHADERPARM_PARTICLE_STOPTIME), PARM_TOLERANCE);
end;

procedure TTestD3GameFuncEmitter.DovrebbeFermareERiavviareConLAttivazione;
begin
  Load('');
  Activate;
  Assert.IsTrue(Emitter.EmitterHidden);
  Assert.AreEqual(GameSeconds, Parm(D3_SHADERPARM_PARTICLE_STOPTIME), PARM_TOLERANCE);
  Activate;
  Assert.IsFalse(Emitter.EmitterHidden);
  Assert.AreEqual(0.0, Parm(D3_SHADERPARM_PARTICLE_STOPTIME), PARM_TOLERANCE);
  Assert.AreEqual(-GameSeconds, Parm(D3_SHADERPARM_TIMEOFFSET), PARM_TOLERANCE);
end;

procedure TTestD3GameFuncEmitter.DovrebbeRiavviareSempreConCycleTrigger;
begin
  Load('"cycleTrigger" "1"'#10);
  Activate;
  Assert.IsFalse(Emitter.EmitterHidden);
  Assert.AreEqual(-GameSeconds, Parm(D3_SHADERPARM_TIMEOFFSET), PARM_TOLERANCE);
end;

procedure TTestD3GameFuncEmitter.DovrebbeEstrarreLoScostamentoDelleParticelle;
var
  LRandom: TIdRandom;
  LOffset: Integer;
begin
  Load('"model" "smoke.prt"'#10);
  LRandom := TIdRandom.Create(0);
  LOffset := LRandom.RandomInt(32767);
  Assert.AreEqual(Double(LOffset), Parm(D3_SHADERPARM_TIMEOFFSET), PARM_TOLERANCE);
end;

end.
