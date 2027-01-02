{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the model that a script gives to an entity (setModel)  }
{                                                                              }
{  Written for the repository; licensed under the GNU General Public License,  }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.EntityModelEvent;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf, DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf,
  DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Composition,
  DelphiDoom.Tests.IdLib.Fakes;

type
  /// <summary>
  ///   idEntity::Event_SetModel (Entity.cpp), as <c>map_comm1::setup_objects</c> uses it on the movers it spawned: the
  ///   render model follows, and the save holds its name
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameEntityModelEvent = class
  strict private
    FFiles: TIdLibMemoryFileSystem;
    FFilesRef: IIdLibFileSystem;
    FLog: TIdLibLogRecorder;
    FLogRef: IIdLibLog;
    FManager: IDeclManager;
    FConsole: TIdTech4Console;
    FGame: TD3GameComposition;
    function Load: TD3GameComposition;
    class function Thing(const AComposition: TD3GameComposition): TD3Entity; static;
    class function PresentedModel(const AComposition: TD3GameComposition): string; static;
    procedure GiveModel(const AName: AnsiString);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure IlModelloDellaChiaveDovrebbeEssereQuelloPresentato;
    [Test]
    procedure SetModelDovrebbeCambiareIlModelloPresentato;
    [Test]
    procedure IlModelloDiSetModelDovrebbePassareDalSalvataggio;
  end;

implementation

uses
  System.SysUtils, System.Classes, DelphiDoom.Decl.Factory, DelphiDoom.Decl.Source.Memory,
  DelphiDoom.DoomScript.Types, DelphiDoom.D3Render.Types, DelphiDoom.D3Game.EntityRenderModels.Intf,
  DelphiDoom.D3Game.GameSaveGame, DelphiDoom.Doom3.Md5RenderModels, DelphiDoom.Tests.D3Game.MapRig,
  DelphiDoom.Tests.D3Game.SyntheticData;

const
  SMapName = 'maps/a';
  SNoModel = '(none)';
  SDecls: AnsiString =
    'entityDef worldspawn { "spawnclass" "idWorldspawn" }'#10 +
    'entityDef func_door { "spawnclass" "idDoor" }'#10 +
    'entityDef player_doommarine { "spawnclass" "idPlayer" }'#10 +
    'entityDef info_player_start { "spawnclass" "idPlayerStart" }'#10 +
    'entityDef func_static { "spawnclass" "idStaticEntity" }'#10 +
    'entityDef damage_telefrag { "damage" "1000" }'#10 +
    'entityDef ammo_types { "ammo_bullets" "1" }'#10;
  SEntities: AnsiString =
    '{'#10'"classname" "func_static"'#10'"name" "thing"'#10'"origin" "0 200 16"'#10'"model" "first"'#10'}'#10;
  // one area, and two models for the entities
  SProc: AnsiString = 'mapProcFile003'#10 +
    'model { "_area0" 0 }'#10 +
    'model { "first" 0 }'#10 +
    'model { "second" 0 }'#10 +
    'interAreaPortals { 1 0 }'#10 +
    'nodes { 0 }'#10;

procedure TTestD3GameEntityModelEvent.Setup;
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
begin
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('script/doom_defs.script', TD3SyntheticData.DOOM_DEFS);
  FFiles.SetFile('script/doom_main.script', TD3SyntheticData.DOOM_MAIN);
  FFiles.SetFile('maps/a.map', TD3MapRig.MapText(True) + SEntities);
  FFiles.SetFile('maps/a.proc', SProc);
  FLog := TIdLibLogRecorder.Create;
  FLogRef := FLog;
  LSource := TDeclMemorySource.Create;
  LSourceRef := LSource;
  LSource.Add('def/maps.def', SDecls);
  LSource.Add('materials/test.mtr', TD3SyntheticData.MATERIALS);
  FManager := TDeclFactory.CreateStandardManager(LSource, FLogRef, True);
  FConsole := TIdTech4Console.Create(FLogRef);
  FConsole.Init;
  FGame := Load;
end;

procedure TTestD3GameEntityModelEvent.TearDown;
begin
  FreeAndNil(FGame);
  FManager := nil;
  if Assigned(FConsole) then
    FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
end;

function TTestD3GameEntityModelEvent.Load: TD3GameComposition;
begin
  Result := TD3GameComposition.Create(FFilesRef, FLogRef, FManager, FConsole.CVars, nil, nil, nil,
    TD3Md5RenderModels.Create(nil));
  Result.Loader.LoadMap(SMapName);
end;

class function TTestD3GameEntityModelEvent.Thing(const AComposition: TD3GameComposition): TD3Entity;
begin
  Result := AComposition.Game.FindEntity('thing');
  Assert.IsNotNull(Result);
end;

class function TTestD3GameEntityModelEvent.PresentedModel(const AComposition: TD3GameComposition): string;
var
  LModels: ID3EntityRenderModels;
  LModel: TD3EntityRenderModel;
  LParms: TD3RenderEntityParms;
begin
  AComposition.Runner.RunFrame(1);
  LModels := AComposition.Game.EntityRenderModels;
  Assert.IsTrue(Assigned(LModels), 'the presentation');
  Result := SNoModel;
  if LModels.FindEntityModel(Thing(AComposition).EntityNumber, LModel) and
    AComposition.Game.RenderWorld.Defs.GetRenderEntity(LModel.Handle, LParms) and Assigned(LParms.Model) then
    Result := string(LParms.Model.Name);
end;

procedure TTestD3GameEntityModelEvent.GiveModel(const AName: AnsiString);
var
  LArgs: TDoomScriptEventArgs;
begin
  LArgs := Default(TDoomScriptEventArgs);
  LArgs[0].Kind := 's';
  LArgs[0].StringValue := AName;
  Assert.IsTrue(Thing(FGame).ProcessEvent(FGame.Game.GetEvents.SetModel, LArgs), 'idEntity answers setModel');
end;

procedure TTestD3GameEntityModelEvent.IlModelloDellaChiaveDovrebbeEssereQuelloPresentato;
begin
  Assert.AreEqual('first', string(Thing(FGame).RenderModel));
  Assert.AreEqual('first', PresentedModel(FGame));
end;

procedure TTestD3GameEntityModelEvent.SetModelDovrebbeCambiareIlModelloPresentato;
begin
  Assert.AreEqual('first', PresentedModel(FGame));
  GiveModel('second');
  Assert.AreEqual('second', PresentedModel(FGame));
  Assert.AreEqual('first', string(Thing(FGame).SpawnArgs.GetString('model')), 'the key does not change');
end;

procedure TTestD3GameEntityModelEvent.IlModelloDiSetModelDovrebbePassareDalSalvataggio;
var
  LRestored: TD3GameComposition;
  LStream: TMemoryStream;
  LSaver: TD3GameSaveGame;
begin
  GiveModel('second');
  LRestored := nil;
  LStream := TMemoryStream.Create;
  try
    LSaver := FGame.CreateSaveGame;
    try
      LSaver.Save(LStream);
    finally
      LSaver.Free;
    end;
    LRestored := Load;
    LStream.Position := 0;
    LSaver := LRestored.CreateSaveGame;
    try
      LSaver.Restore(LStream);
    finally
      LSaver.Free;
    end;
    Assert.AreEqual('second', string(Thing(LRestored).RenderModel));
    Assert.AreEqual('second', PresentedModel(LRestored));
  finally
    LRestored.Free;
    LStream.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameEntityModelEvent);

end.
