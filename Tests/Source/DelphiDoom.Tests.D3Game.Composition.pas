{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the composition root         }
{                                                                              }
{  Production classes over files, log and declarations in memory and a real    }
{  cvar system. No C++ parity: the pieces have their own.                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.Composition;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf,
  DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf,
  DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Game.Composition, DelphiDoom.Decl.Source.Memory,
  DelphiDoom.Tests.IdLib.Fakes;

type
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameComposition = class
  strict private
    FFiles: TIdLibMemoryFileSystem;
    FFilesRef: IIdLibFileSystem;
    FLog: TIdLibLogRecorder;
    FLogRef: IIdLibLog;
    FManager: IDeclManager;
    FConsole: TIdTech4Console;
    FComposition: TD3GameComposition;
    FSource: TDeclMemorySource;
    procedure Compose;
    procedure Frames(const ACount: Integer);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeCaricareLaMappaConIlGiocatore;
    [Test]
    procedure DovrebbeEseguireGliScriptFinoAllaPortaAperta;
    [Test]
    procedure DovrebbeFarGirareDueMappeDiSeguito;
    [Test]
    procedure DovrebbeRegistrareICvarDelGioco;
    [Test]
    procedure DovrebbeChiudersiConUnaMappaCaricata;
    [Test]
    procedure DovrebbeDareErroreSeLoScriptPredefinitoNonCompila;
    [Test]
    procedure DovrebbeCompilareGliEventiDelleClassiNonPortate;
    [Test]
    procedure DovrebbeLeggereLeDichiarazioniModelEdExport;
    [Test]
    procedure DovrebbeChiudersiSenzaToccareOggettiGiaLiberati;
    [Test]
    procedure DovrebbeRilasciareLaSpintaDopoIlGioco;
  end;

implementation

uses
  DelphiDoom.Decl.Types, DelphiDoom.Decl.Factory, DelphiDoom.Tests.D3Game.MapRig,
  DelphiDoom.Tests.D3Game.SyntheticData, DelphiDoom.Tests.D3Game.EventCatalog, DelphiDoom.Tests.Shared.GuardedMemory,
  DelphiDoom.D3Game.GamePush.Intf;

const
  // enough frames of 16 ms for the door to travel its way
  DOOR_FRAMES = 200;

procedure TTestD3GameComposition.Setup;
var
  LSourceRef: IInterface;
begin
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('script/doom_defs.script', TD3SyntheticData.DOOM_DEFS);
  FFiles.SetFile('script/doom_main.script', TD3SyntheticData.DOOM_MAIN);
  FFiles.SetFile('maps/a.map', TD3MapRig.MapText(True));
  FFiles.SetFile('maps/a.script', TD3MapRig.DoorScript('A'));
  FFiles.SetFile('maps/b.map', TD3MapRig.MapText(True));
  FFiles.SetFile('maps/b.script', TD3MapRig.DoorScript('B'));
  FLog := TIdLibLogRecorder.Create;
  FLogRef := FLog;
  FSource := TDeclMemorySource.Create;
  LSourceRef := FSource;
  FSource.Add('def/maps.def', TD3SyntheticData.DECLS);
  FSource.Add('materials/test.mtr', TD3SyntheticData.MATERIALS);
  // as idDeclManagerLocal::Init leaves it: the types and the folders of the materials, not the ones of the game
  FManager := TDeclFactory.CreateStandardManager(FSource, FLogRef, True);
  FConsole := TIdTech4Console.Create(FLogRef);
  FConsole.Init;
end;

procedure TTestD3GameComposition.TearDown;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  FConsole.Shutdown;
  FreeAndNil(FConsole);
  FLogRef := nil;
  FFilesRef := nil;
end;

procedure TTestD3GameComposition.Compose;
begin
  FComposition := TD3GameComposition.Create(FFilesRef, FLogRef, FManager, FConsole.CVars);
end;

procedure TTestD3GameComposition.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
    FComposition.Runner.RunFrame(LIndex);
end;

procedure TTestD3GameComposition.DovrebbeCaricareLaMappaConIlGiocatore;
begin
  Compose;
  Assert.IsFalse(FLog.Entries.Text.Contains('default function ran'), 'doom_main non gira prima di una mappa');
  FComposition.Loader.LoadMap('maps/a');
  Assert.AreEqual('maps/a', string(FComposition.Game.GetMapName));
  Assert.IsNotNull(FComposition.Game.FindEntity('door1'), 'porta');
  Assert.IsNotNull(FComposition.Game.FindEntity('player1'), 'giocatore');
end;

procedure TTestD3GameComposition.DovrebbeEseguireGliScriptFinoAllaPortaAperta;
begin
  Compose;
  FComposition.Loader.LoadMap('maps/a');
  Frames(DOOR_FRAMES);
  Assert.IsTrue(FLog.Entries.Text.Contains('main A'), FLog.Entries.Text);
  Assert.IsTrue(FLog.Entries.Text.Contains('door A open'), FLog.Entries.Text);
end;

procedure TTestD3GameComposition.DovrebbeFarGirareDueMappeDiSeguito;
begin
  Compose;
  FComposition.Loader.LoadMap('maps/a');
  Frames(3);
  FComposition.Loader.LoadMap('maps/b');
  Frames(DOOR_FRAMES);
  Assert.IsTrue(FLog.Entries.Text.Contains('door B open'), FLog.Entries.Text);
  Assert.IsFalse(FLog.Entries.Text.Contains('door A open'), 'il thread della prima mappa e finito');
  FComposition.Loader.UnloadMap;
  Assert.IsNull(FComposition.Game.FindEntity('door1'));
  Assert.AreEqual(0, FComposition.Machine.NumThreads);
end;

procedure TTestD3GameComposition.DovrebbeRegistrareICvarDelGioco;
begin
  Compose;
  Assert.IsNotNull(FConsole.CVars.Find('g_skill'));
  Assert.IsNotNull(FConsole.CVars.Find('g_gravity'));
end;

procedure TTestD3GameComposition.DovrebbeChiudersiConUnaMappaCaricata;
begin
  Compose;
  FComposition.Loader.LoadMap('maps/a');
  Frames(3);
  FreeAndNil(FComposition);
  Assert.Pass;
end;

procedure TTestD3GameComposition.DovrebbeDareErroreSeLoScriptPredefinitoNonCompila;
begin
  FFiles.SetFile('script/doom_main.script', 'this is not a script'#10);
  Assert.WillRaiseAny(
    procedure
    begin
      Compose;
    end);
end;

procedure TTestD3GameComposition.DovrebbeCompilareGliEventiDelleClassiNonPortate;
begin
  // as doom_events.script of the game: a declaration for every event, ported or not
  FFiles.SetFile('script/doom_defs.script', TTestD3EventCatalog.ScriptEventDeclarations);
  FFiles.SetFile('maps/a.script',
    'void main() {'#10 +
    '  sys.setcvar( "a", "b" );'#10 +
    '  entity actor;'#10 +
    '  actor.playCycle( 0, "walk" );'#10 +
    '  sys.println( "end of main" );'#10 +
    '}'#10);
  Compose;
  FComposition.Loader.LoadMap('maps/a');
  Frames(3);
  Assert.IsTrue(FLog.Entries.Text.Contains('sys.setcvar is not available'), FLog.Entries.Text);
  Assert.IsTrue(FLog.Entries.Text.Contains('end of main'), FLog.Entries.Text);
end;

procedure TTestD3GameComposition.DovrebbeLeggereLeDichiarazioniModelEdExport;
begin
  // synthetic text with the shapes of the def files of the game: blocks inside the blocks, a comment before a decl
  FSource.Add('def/models.def',
    '/* header */'#10 +
    'export exporter {'#10 +
    '  options -keep origin'#10 +
    '  anim walk.mb'#10 +
    '}'#10 +
    'model shape {'#10 +
    '  mesh models/shape.md5mesh'#10 +
    '  channel torso ( *Waist )'#10 +
    '  anim idle models/idle.md5anim {'#10 +
    '    frame 1 sound_voice chirp'#10 +
    '  }'#10 +
    '}'#10 +
    'entityDef after_models {'#10 +
    '  "model" "shape"'#10 +
    '}'#10);
  Compose;
  Assert.IsFalse(FLog.Entries.Text.Contains('Expecting'), FLog.Entries.Text);
  Assert.IsFalse(FLog.Entries.Text.Contains('Missing decl name'), FLog.Entries.Text);
  Assert.IsNotNull(FManager.FindDeclWithoutParsing(DECL_MODELDEF, 'shape', False), 'model');
  Assert.IsNotNull(FManager.FindDeclWithoutParsing(DECL_ENTITYDEF, 'after_models', False), 'entityDef');
  Assert.IsNull(FManager.FindDeclWithoutParsing(DECL_MODELEXPORT, 'exporter', False), 'export');
end;

procedure TTestD3GameComposition.DovrebbeChiudersiSenzaToccareOggettiGiaLiberati;
var
  LComposition: TD3GameComposition;
  LWasEnabled: Boolean;
begin
  Assert.IsTrue(TGuardedMemory.Available, 'guarded memory not reserved');
  // with the guard on from the creation, an interface released after its object (the game and the script bridge are
  // not reference counted, the handlers of the events capture them) is an access violation in the destructor; a guard
  // turned on by DELPHIDOOM_GUARDED_MEMORY stays on for the tests that follow
  LWasEnabled := TGuardedMemory.Enabled;
  TGuardedMemory.Enable;
  try
    Compose;
    FComposition.Loader.LoadMap('maps/a');
    Frames(3);
    LComposition := FComposition;
    FComposition := nil;
    try
      LComposition.Free;
    except
      on E: EAccessViolation do
        Assert.Fail('the composition released an interface of an object already freed: ' + E.Message);
    end;
  finally
    if not LWasEnabled then
      TGuardedMemory.Disable;
  end;
  Assert.Pass;
end;

procedure TTestD3GameComposition.DovrebbeRilasciareLaSpintaDopoIlGioco;
var
  LPush: ID3GamePush;
  LWasEnabled: Boolean;
begin
  Assert.IsTrue(TGuardedMemory.Available, 'guarded memory not reserved');
  // gameLocal.push holds the game, which is not counted: a holder that outlives the game must not call it
  LWasEnabled := TGuardedMemory.Enabled;
  TGuardedMemory.Enable;
  try
    Compose;
    Assert.IsTrue(Supports(FComposition.Game, ID3GamePush, LPush), 'gameLocal.push');
    FreeAndNil(FComposition);
    try
      LPush := nil;
    except
      on E: EAccessViolation do
        Assert.Fail('the push released an interface of the game already freed: ' + E.Message);
    end;
  finally
    if not LWasEnabled then
      TGuardedMemory.Disable;
  end;
  Assert.Pass;
end;

end.
