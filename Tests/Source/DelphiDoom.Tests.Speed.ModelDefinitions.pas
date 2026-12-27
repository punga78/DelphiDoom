{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of TSpeedModelDefinitions - the MODELDEF of Speed Haste   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Speed.ModelDefinitions;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.Classes, System.SysUtils, System.Generics.Collections, DUnitX.TestFramework,
  DelphiDoom.Models.Definition.Types, DelphiDoom.Models.Definition.Intf,
  DelphiDoom.Models.ModelDefinitionSink.Intf;

type
  /// <summary>
  ///   The text is read by the parser of MODELDEF of Framework\Formati\Models (the one of the engine) with
  ///   the names of the states that the engine gives to the actors of TSpeedActorDefinitions
  /// </summary>
  [TestFixture]
  [Category('speed')]
  TTestSpeedModelDefinitions = class(TObject)
  strict private
    FModels: TList<TModelDefinitionItem>;
    FStates: TList<TModelDefinitionState>;
    FStateNames: TStringList;
    FWarnings: TStringList;
    procedure Parse(const AText: string);
    function ModelOfState(const AStateName: string): string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeDareUnTestoVuotoSenzaModelli;
    [Test]
    procedure DovrebbeLegareOgniAutoAlModelloDellaTabella;
    [Test]
    procedure DovrebbeDareIlModelloUnaVoltaSolaConLaScalaDelFork;
    [Test]
    procedure DovrebbeSaltareLeAutoSenzaIlLoroModello;
    [Test]
    procedure DovrebbeLegareLoScenarioAlSuoAttore;
    [Test]
    procedure DovrebbeIgnorareIFileCheNonSonoModelliDelloScenario;
    [Test]
    procedure DovrebbeDareINomiDegliStatiComeIlMotore;
    [Test]
    procedure DovrebbeUsareIlModelloDellaTabellaAncheDoveIlForkNeUsavaUnAltro;
    [Test]
    procedure DovrebbeLegareGliStatiDelGiocatoreAllAutoScelta;
    [Test]
    procedure DovrebbeNonDareLAutoDelGiocatoreSenzaModelliDelleAuto;
  end;

implementation

uses
  DelphiDoom.Logging.Intf,
  DelphiDoom.Models.Factory,
  DelphiDoom.Racing.Types, DelphiDoom.Racing.CarData,
  DelphiDoom.Speed.ActorDefinitions, DelphiDoom.Speed.ModelDefinitions,
  DelphiDoom.Tests.Speed.Fakes;

type
  /// <summary>The states of the engine: a list of names, -1 for one that is not there</summary>
  TFakeLookup = class(TInterfacedObject, IModelDefinitionLookup)
  strict private
    FNames: TStringList;
  public
    constructor Create(const ANames: TStringList);
    function FindState(const AName: string): Integer;
  end;

  /// <summary>Keeps what the parser gives</summary>
  TFakeSink = class(TInterfacedObject, IModelDefinitionSink)
  strict private
    FModels: TList<TModelDefinitionItem>;
    FStates: TList<TModelDefinitionState>;
  public
    constructor Create(const AModels: TList<TModelDefinitionItem>; const AStates: TList<TModelDefinitionState>);
    function AddModel(const AItem: TModelDefinitionItem): Integer;
    function AddTexture(const AName: string): Integer;
    procedure AddState(const AState: TModelDefinitionState);
  end;

constructor TFakeLookup.Create(const ANames: TStringList);
begin
  inherited Create;
  FNames := ANames;
end;

function TFakeLookup.FindState(const AName: string): Integer;
begin
  Result := FNames.IndexOf(AName);
end;

constructor TFakeSink.Create(const AModels: TList<TModelDefinitionItem>; const AStates: TList<TModelDefinitionState>);
begin
  inherited Create;
  FModels := AModels;
  FStates := AStates;
end;

function TFakeSink.AddModel(const AItem: TModelDefinitionItem): Integer;
var
  LIndex: Integer;
begin
  for LIndex := 0 to FModels.Count - 1 do
    if FModels[LIndex].Name = AItem.Name then
      Exit(LIndex);
  Result := FModels.Add(AItem);
end;

function TFakeSink.AddTexture(const AName: string): Integer;
begin
  Result := -1;
end;

procedure TFakeSink.AddState(const AState: TModelDefinitionState);
begin
  FStates.Add(AState);
end;

{ TTestSpeedModelDefinitions }

procedure TTestSpeedModelDefinitions.Setup;
var
  LIndex: Integer;
begin
  FModels := TList<TModelDefinitionItem>.Create;
  FStates := TList<TModelDefinitionState>.Create;
  FWarnings := TStringList.Create;
  // the names of TActorDefDehWriter: S_ + the name of the actor in capitals + the number of the state
  FStateNames := TStringList.Create;
  for LIndex := 0 to RACING_CAR_COUNT - 1 do
    FStateNames.Add('S_SPEEDCAR' + IntToStr(LIndex));
  FStateNames.Add('S_SPEEDSCENERY400');
  FStateNames.Add('S_SPEEDSCENERY5A0');
  FStateNames.Add('S_SPEEDSCENERY900');
  // the states of the player of Doom (sc_states gives the names of statenum_t)
  for LIndex := Low(SPEED_PLAYER_STATES) to High(SPEED_PLAYER_STATES) do
    FStateNames.Add(SPEED_PLAYER_STATES[LIndex]);
end;

procedure TTestSpeedModelDefinitions.TearDown;
begin
  FModels.Free;
  FStates.Free;
  FStateNames.Free;
  FWarnings.Free;
end;

procedure TTestSpeedModelDefinitions.Parse(const AText: string);
var
  LLog: TFakeLog;
  LLogReference: ILog;
begin
  LLog := TFakeLog.Create;
  LLogReference := LLog;
  TModelsFactory.CreateDefinitionParser(TFakeLookup.Create(FStateNames), LLogReference).Parse(AText,
    TFakeSink.Create(FModels, FStates));
  FWarnings.Assign(LLog.Warnings);
end;

function TTestSpeedModelDefinitions.ModelOfState(const AStateName: string): string;
var
  LState: TModelDefinitionState;
begin
  for LState in FStates do
    if LState.State = FStateNames.IndexOf(AStateName) then
      Exit(FModels[LState.ModelIndex].Name);
  Result := '';
end;

procedure TTestSpeedModelDefinitions.DovrebbeDareUnTestoVuotoSenzaModelli;
begin
  Assert.AreEqual('', TSpeedModelDefinitions.Build(nil));
  Assert.AreEqual('', TSpeedModelDefinitions.Build(['OTHER.BIN', 'XPR020.IS2']));
end;

procedure TTestSpeedModelDefinitions.DovrebbeLegareOgniAutoAlModelloDellaTabella;
var
  LCar: Integer;
begin
  Parse(TSpeedModelDefinitions.Build(['CAR0N0A.I3D', 'CAR0N1A.I3D', 'CAR0N2A.I3D', 'CAR0N3A.I3D',
    'CAR0N4A.I3D', 'CAR0N5A.I3D', 'CAR1N0A.I3D', 'CAR1N1A.I3D', 'CAR1N2A.I3D', 'CAR1N3A.I3D', 'CAR1N4A.I3D',
    'CAR1N5A.I3D']));
  Assert.AreEqual(0, FWarnings.Count, FWarnings.Text);
  Assert.AreEqual(RACING_CAR_COUNT + Length(SPEED_PLAYER_STATES), FStates.Count);
  for LCar := 0 to RACING_CAR_COUNT - 1 do
    Assert.AreEqual(UpperCase(RACING_CAR_DATA[LCar].Model3d), ModelOfState('S_SPEEDCAR' + IntToStr(LCar)),
      'auto ' + IntToStr(LCar));
end;

procedure TTestSpeedModelDefinitions.DovrebbeDareIlModelloUnaVoltaSolaConLaScalaDelFork;
var
  LText: string;
begin
  LText := TSpeedModelDefinitions.Build(['car0n0a.i3d']);
  // un modeldef e quattro stati per le auto, un modeldef e gli stati del giocatore
  Assert.AreEqual(1 + 4 + 1 + Length(SPEED_PLAYER_STATES), LText.CountChar('{'));
  Parse(LText);
  Assert.AreEqual(2, FModels.Count);
  Assert.AreEqual('CAR0N0A.I3D', FModels[0].Name);
  Assert.AreEqual(Single(-0.015), FModels[0].XScale);
  Assert.AreEqual(Single(0.015), FModels[0].YScale);
  Assert.AreEqual(Single(0.015), FModels[0].ZScale);
  Assert.AreEqual(Single(0.0), FModels[0].XOffset);
  Assert.AreEqual(Single(0.0), FModels[0].ZOffset);
end;

procedure TTestSpeedModelDefinitions.DovrebbeSaltareLeAutoSenzaIlLoroModello;
var
  LState: TModelDefinitionState;
begin
  Parse(TSpeedModelDefinitions.Build(['CAR1N5A.I3D']));
  Assert.IsTrue(FStates.Count > 0);
  for LState in FStates do
    if FModels[LState.ModelIndex].Name <> SPEED_PLAYER_CAR_MODEL then
      Assert.AreEqual('CAR1N5A.I3D', FModels[LState.ModelIndex].Name);
  Assert.AreEqual('', ModelOfState('S_SPEEDCAR0'));
end;

procedure TTestSpeedModelDefinitions.DovrebbeLegareGliStatiDelGiocatoreAllAutoScelta;
var
  LName: string;
begin
  Parse(TSpeedModelDefinitions.Build(['CAR0N0A.I3D', 'XPR040.I3D']));
  Assert.AreEqual(0, FWarnings.Count, FWarnings.Text);
  for LName in SPEED_PLAYER_STATES do
    Assert.AreEqual(SPEED_PLAYER_CAR_MODEL, ModelOfState(LName), LName);
  // dopo i modelli delle auto, con la loro scala; lo scenario viene dopo
  Assert.AreEqual(3, FModels.Count);
  Assert.AreEqual(SPEED_PLAYER_CAR_MODEL, FModels[1].Name);
  Assert.AreEqual(Single(-0.015), FModels[1].XScale);
  Assert.AreEqual(Single(0.015), FModels[1].YScale);
  Assert.AreEqual(Single(0.015), FModels[1].ZScale);
end;

procedure TTestSpeedModelDefinitions.DovrebbeNonDareLAutoDelGiocatoreSenzaModelliDelleAuto;
begin
  Parse(TSpeedModelDefinitions.Build(['XPR040.I3D']));
  Assert.AreEqual(1, FModels.Count);
  Assert.AreEqual('', ModelOfState('S_PLAY'));
end;

procedure TTestSpeedModelDefinitions.DovrebbeLegareLoScenarioAlSuoAttore;
begin
  Parse(TSpeedModelDefinitions.Build(['XPR040.I3D', 'XPR05A.I3D', 'xpr090.i3d']));
  Assert.AreEqual(0, FWarnings.Count, FWarnings.Text);
  Assert.AreEqual(3, FModels.Count);
  Assert.AreEqual('XPR040.I3D', ModelOfState('S_SPEEDSCENERY400'));
  Assert.AreEqual('XPR05A.I3D', ModelOfState('S_SPEEDSCENERY5A0'));
  Assert.AreEqual('XPR090.I3D', ModelOfState('S_SPEEDSCENERY900'));
  Assert.AreEqual(Single(0.01220703125), FModels[0].XScale);
  Assert.AreEqual(Single(0.01220703125), FModels[0].YScale);
end;

procedure TTestSpeedModelDefinitions.DovrebbeIgnorareIFileCheNonSonoModelliDelloScenario;
begin
  Assert.AreEqual('', TSpeedModelDefinitions.Build(['XPR40.I3D', 'XPRZZZ.I3D', 'XPR040.IS2', 'ABC040.I3D']));
end;

procedure TTestSpeedModelDefinitions.DovrebbeDareINomiDegliStatiComeIlMotore;
begin
  Assert.AreEqual('S_SPEEDCAR0', TSpeedActorDefinitions.StateName(SPEED_CAR_ACTOR, 0));
  Assert.AreEqual('S_SPEEDCAR39', TSpeedActorDefinitions.StateName(SPEED_CAR_ACTOR, 39));
  Assert.AreEqual('SpeedScenery5A', TSpeedActorDefinitions.SceneryActorName($05A));
  Assert.AreEqual('S_SPEEDSCENERY400', TSpeedActorDefinitions.StateName(
    TSpeedActorDefinitions.SceneryActorName($040), 0));
end;

procedure TTestSpeedModelDefinitions.DovrebbeUsareIlModelloDellaTabellaAncheDoveIlForkNeUsavaUnAltro;
begin
  // the MODELDEF of the fork gave CAR1N3A to the car 34 and CAR1N4A to the car 37; the table of the cars (and
  // the sprites of the software renderer) give CAR1N4A and CAR1N5A: the table wins
  Parse(TSpeedModelDefinitions.Build(['CAR1N3A.I3D', 'CAR1N4A.I3D', 'CAR1N5A.I3D']));
  Assert.AreEqual('CAR1N4A.I3D', ModelOfState('S_SPEEDCAR34'));
  Assert.AreEqual('CAR1N5A.I3D', ModelOfState('S_SPEEDCAR37'));
end;

end.
