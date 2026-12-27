{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the model and particle       }
{  actions of idEntityFx                                                       }
{                                                                              }
{  Synthetic maps and effects with a fake of the render models of the          }
{  effects; the expected values are worked out by hand from idEntityFx::Run,   }
{  CleanUpSingleAction and ApplyFade (Fx.cpp), no C++ parity.                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.EntityFxModels;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework,
  DelphiDoom.D3Game.FxRenderModels.Intf, DelphiDoom.D3Game.EntityFx, DelphiDoom.Tests.D3Game.MapRig,
  DelphiDoom.Tests.D3Game.FakeFxRenderModels;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameEntityFxModels = class
  strict private
    FFake: TD3FakeFxRenderModels;
    FFakeRef: ID3FxRenderModels;
    FRig: TD3MapRig;
    procedure Load(const AKeys: AnsiString);
    function Fx: TD3EntityFx;
    procedure AssertDraws(const ACount: Integer);
  public
    /// <summary>Makes the fake and the rig</summary>
    [Setup]
    procedure Setup;
    /// <summary>Frees the rig and the fake</summary>
    [TearDown]
    procedure TearDown;
    /// <summary>The model action adds one definition with the origin, axis and parameters of Run</summary>
    [Test]
    procedure DovrebbePresentareIlModelloDellAzione;
    /// <summary>When the effect is over (_killfx) the definition is freed once</summary>
    [Test]
    procedure DovrebbeLiberareIlModelloAllaFine;
    /// <summary>A fade out updates the colour; trackorigin does not update by itself</summary>
    [Test]
    procedure DovrebbeSfumareIlModelloDellaParticella;
    /// <summary>A name with no model adds nothing and is asked once</summary>
    [Test]
    procedure NonDovrebbePresentareUnNomeSenzaModello;
    /// <summary>The model actions draw no random number</summary>
    [Test]
    procedure NonDovrebbeEstrarrePerIModelli;
    /// <summary>
    ///   Loading a map again frees the definition of the old effect (MapClear, before the render world of the new map
    ///   is loaded) and the new effect adds its own
    /// </summary>
    [Test]
    procedure DovrebbeLiberareIlModelloPrimaDellaMappaNuova;
  end;

implementation

uses
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3, DelphiDoom.IdLib.Math.Random;

const
  SMapName = 'f';
  SNoScript = 'void main() {}'#10;
  SName = 'fx1';
  FEW_FRAMES = 5;
  FRAMES_OF_FIVE_SECONDS = 320;
  FLOAT_TOLERANCE = 0.000001;
  MS2SEC: Single = 0.001;

{ TTestD3GameEntityFxModels }

procedure TTestD3GameEntityFxModels.Setup;
var
  LRig: TD3MapRig;
begin
  FFake := TD3FakeFxRenderModels.Create;
  FFakeRef := FFake;
  FRig := TD3MapRig.Create(nil, False, nil, FFakeRef);
  LRig := FRig;
  FFake.Clock :=
    function: Integer
    begin
      Result := LRig.Game.GetTime;
    end;
end;

procedure TTestD3GameEntityFxModels.TearDown;
begin
  FreeAndNil(FRig);
  FFake.Clock := nil;
  FFake := nil;
  FFakeRef := nil;
end;

procedure TTestD3GameEntityFxModels.Load(const AKeys: AnsiString);
begin
  FRig.AddMap(SMapName, SNoScript);
  FRig.Scripts.Files.SetFile('maps/' + SMapName + '.map', TD3MapRig.MapText(False) + '{'#10 +
    '"classname" "func_fx"'#10 + '"name" "' + SName + '"'#10 + '"origin" "0 -200 16"'#10 + AKeys + '}'#10);
  FRig.Runner.LoadMap('maps/' + SMapName);
end;

function TTestD3GameEntityFxModels.Fx: TD3EntityFx;
begin
  Assert.IsTrue(FRig.Game.FindEntity(SName) is TD3EntityFx, SName);
  Result := TD3EntityFx(FRig.Game.FindEntity(SName));
end;

// the next number of the game is the one after ACount draws from the seed of a new map
procedure TTestD3GameEntityFxModels.AssertDraws(const ACount: Integer);
var
  LRandom: TIdRandom;
  LIndex: Integer;
begin
  LRandom := TIdRandom.Create(0);
  for LIndex := 1 to ACount do
    LRandom.RandomFloat;
  Assert.AreEqual(Double(LRandom.RandomFloat), Double(FRig.Game.RandomFloat), FLOAT_TOLERANCE);
end;

procedure TTestD3GameEntityFxModels.DovrebbePresentareIlModelloDellAzione;
var
  LCall: TD3FakeFxRenderModels.TCall;
  LTimeOffset: Single;
begin
  Load('"fx" "rig_model"'#10'"start" "1"'#10);
  FRig.Frames(FEW_FRAMES);
  // activated by the event of the spawn, at the time 0 of the map
  Assert.AreEqual(0, Fx.Started, 'started');
  Assert.AreEqual(1, FFake.Count(TD3FakeFxRenderModels.TCallKind.FxAdd));
  Assert.AreEqual(0, FFake.Count(TD3FakeFxRenderModels.TCallKind.FxUpdate));
  LCall := FFake.Calls[0];
  Assert.IsTrue(LCall.Parms.Model = FFake.Model, 'the model of the name');
  Assert.IsFalse(LCall.Parms.HasCallback);
  Assert.IsTrue(LCall.Parms.Origin.Compare(TIdVec3.Create(0, -200, 16)), 'origin');
  Assert.IsTrue(LCall.Parms.Axis.Compare(TIdMat3.Create(1, 0, 0, 0, 1, 0, 0, 0, 1)), 'axis of the physics');
  Assert.AreEqual(Double(1), Double(LCall.Parms.ShaderParms[0]));
  Assert.AreEqual(Double(1), Double(LCall.Parms.ShaderParms[1]));
  Assert.AreEqual(Double(1), Double(LCall.Parms.ShaderParms[2]));
  Assert.AreEqual(Double(1), Double(LCall.Parms.ShaderParms[3]));
  Assert.AreEqual(Double(0), Double(LCall.Parms.ShaderParms[5]));
  // SHADERPARM_TIMEOFFSET = -MS2SEC( time ) of the frame that runs the action
  LTimeOffset := -(LCall.Time * MS2SEC);
  Assert.IsTrue(LCall.Time > 0, 'time of the frame');
  Assert.AreEqual(Double(LTimeOffset), Double(LCall.Parms.ShaderParms[4]));
end;

procedure TTestD3GameEntityFxModels.DovrebbeLiberareIlModelloAllaFine;
var
  LAdded: Integer;
begin
  Load('"fx" "rig_model"'#10'"start" "1"'#10);
  FRig.Frames(FRAMES_OF_FIVE_SECONDS);
  Assert.AreEqual(1, FFake.Count(TD3FakeFxRenderModels.TCallKind.FxAdd));
  Assert.AreEqual(1, FFake.Count(TD3FakeFxRenderModels.TCallKind.FxFree));
  LAdded := FFake.Calls[0].Handle;
  Assert.AreEqual(LAdded, FFake.Calls[FFake.Calls.Count - 1].Handle);
  Assert.IsNull(FRig.Game.FindEntity(SName), 'removed at the end');
end;

procedure TTestD3GameEntityFxModels.DovrebbeSfumareIlModelloDellaParticella;
var
  LCall, LFirst: TD3FakeFxRenderModels.TCall;
  LStarted, LUpdates: Integer;
  LPrevious: Single;
begin
  Load('"fx" "rig_fade"'#10'"start" "1"'#10);
  FRig.Frames(FRAMES_OF_FIVE_SECONDS);
  LStarted := -1;
  LFirst := FFake.Calls[0];
  Assert.IsTrue(LFirst.Kind = TD3FakeFxRenderModels.TCallKind.FxAdd);
  // the offset of the action
  Assert.IsTrue(LFirst.Parms.Origin.Compare(TIdVec3.Create(0, -200, 24)), 'origin with the offset');
  LUpdates := 0;
  LPrevious := 1;
  for LCall in FFake.Calls do
  begin
    if LCall.Kind <> TD3FakeFxRenderModels.TCallKind.FxUpdate then
      Continue;
    Inc(LUpdates);
    Assert.AreEqual(LFirst.Handle, LCall.Handle);
    Assert.IsTrue(LCall.Parms.ShaderParms[0] <= LPrevious, 'the colour goes down');
    Assert.AreEqual(Double(LCall.Parms.ShaderParms[0]), Double(LCall.Parms.ShaderParms[1]));
    Assert.AreEqual(Double(LCall.Parms.ShaderParms[0]), Double(LCall.Parms.ShaderParms[2]));
    // alpha is not faded
    Assert.AreEqual(Double(1), Double(LCall.Parms.ShaderParms[3]));
    LPrevious := LCall.Parms.ShaderParms[0];
    if LStarted < 0 then
      // the first update is in the frame of the add: 1 - ( time - start ) / 500
      LStarted := LCall.Time;
  end;
  Assert.AreEqual(LFirst.Time, LStarted, 'the fade of the first frame');
  // one update for every frame the action runs (1 s = 62 or 63 frames of 16 ms), then the free
  Assert.IsTrue(LUpdates >= 60, IntToStr(LUpdates));
  // after half a second the fade is over
  Assert.AreEqual(Double(0), Double(LPrevious));
  // the action runs from the frame after the start: the first colour is already below 1
  Assert.IsTrue(FFake.Calls[1].Parms.ShaderParms[0] < 1);
  Assert.AreEqual(1, FFake.Count(TD3FakeFxRenderModels.TCallKind.FxFree));
end;

procedure TTestD3GameEntityFxModels.NonDovrebbePresentareUnNomeSenzaModello;
begin
  Load('"fx" "rig_no_model"'#10'"start" "1"'#10);
  FRig.Frames(FRAMES_OF_FIVE_SECONDS);
  Assert.AreEqual(1, FFake.Finds);
  Assert.AreEqual(0, FFake.Calls.Count);
end;

procedure TTestD3GameEntityFxModels.NonDovrebbeEstrarrePerIModelli;
begin
  Load('"fx" "rig_model"'#10'"start" "1"'#10);
  FRig.Frames(FEW_FRAMES);
  Assert.AreEqual(1, FFake.Count(TD3FakeFxRenderModels.TCallKind.FxAdd));
  AssertDraws(0);
end;

procedure TTestD3GameEntityFxModels.DovrebbeLiberareIlModelloPrimaDellaMappaNuova;
var
  LFirst: Integer;
begin
  Load('"fx" "rig_model"'#10'"start" "1"'#10);
  FRig.Frames(FEW_FRAMES);
  Assert.AreEqual(1, FFake.Calls.Count);
  LFirst := FFake.Calls[0].Handle;
  // LoadMap unloads first: the entities go away while the render world is still the one of the old map
  FRig.Runner.LoadMap('maps/' + SMapName);
  Assert.AreEqual(2, FFake.Calls.Count);
  Assert.IsTrue(FFake.Calls[1].Kind = TD3FakeFxRenderModels.TCallKind.FxFree);
  Assert.AreEqual(LFirst, FFake.Calls[1].Handle);
  FRig.Frames(FEW_FRAMES);
  Assert.AreEqual(3, FFake.Calls.Count);
  Assert.IsTrue(FFake.Calls[2].Kind = TD3FakeFxRenderModels.TCallKind.FxAdd);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameEntityFxModels);

end.
