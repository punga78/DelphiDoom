{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the PDA of a player in a     }
{  game of the composition root (IMPULSE_19, HandleESC, ActiveGui, GivePDA,    }
{  the PDA commands of the guis, the stop of the movement)                     }
{                                                                              }
{  Synthetic data, fakes of the guis (guis/pda.gui is a fake gui), PDA         }
{  declarations in memory. Expected values read from game\Player.cpp, no       }
{  oracle of the C++.                                                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.PlayerPdaGame;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Core.Intf, DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Decl.Intf,
  DelphiDoom.Console.IdTech4.Factory, DelphiDoom.D3Host.Input.Types, DelphiDoom.D3Game.Usercmds.Intf,
  DelphiDoom.D3Game.Composition, DelphiDoom.D3Game.Player, DelphiDoom.Tests.IdLib.Fakes,
  DelphiDoom.Tests.D3Game.FakeHudGuis;

type
  /// <summary>The usercmd of every tic, set by the test</summary>
  // stile-ok: S05 il finto sta con la sola fixture che lo usa
  TFakePdaUsercmds = class(TInterfacedObject, ID3UsercmdSource)
  public
    /// <summary>The command given</summary>
    Cmd: TD3Usercmd;
    /// <summary>Cmd</summary>
    function TicCmd(const ATicNumber: Integer): TD3Usercmd;
  end;

  [TestFixture]
  [Category('D3Game')]
  // stile-ok: S05 il finto sta con la sola fixture che lo usa
  TTestD3GamePlayerPdaGame = class
  strict private
    FFiles: TIdLibMemoryFileSystem;
    FFilesRef: IIdLibFileSystem;
    FLog: TIdLibLogRecorder;
    FLogRef: IIdLibLog;
    FManager: IDeclManager;
    FConsole: TIdTech4Console;
    FComposition: TD3GameComposition;
    FGuis: TD3FakeHudGuis;
    FGuisRef: IInterface;
    FUsercmds: TFakePdaUsercmds;
    FUsercmdsRef: ID3UsercmdSource;
    FFrame: Integer;
    function Player: TD3Player;
    procedure Frames(const ACount: Integer);
    procedure Impulse(const AImpulse: Integer);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure IlPrimoPdaDopoIlCaricamentoDovrebbeAprireIlSistemaDegliObiettivi;
    [Test]
    procedure UnPdaDatoDuranteIlCaricamentoNonDovrebbeAprirsi;
    [Test]
    procedure LaGuiAttivaDovrebbeEssereQuellaDelPdaAperto;
    [Test]
    procedure EscDovrebbeChiudereIlPdaAperto;
    [Test]
    procedure LImpulso19DovrebbeChiudereIlPdaAperto;
    [Test]
    procedure IlComandoCloseDovrebbeChiudereERimettereIlToken;
    [Test]
    procedure IlPdaApertoDovrebbeFermareIlMovimento;
    [Test]
    procedure IlPdaDovrebbePassareAlLivelloDopo;
    [Test]
    procedure IlPdaApertoDovrebbeEssereDisegnatoAlPostoDellHud;
    /// <summary>
    ///   target_givesecurity (idTarget_GiveSecurity) gives its text_security to the PDA of the player and shows the
    ///   pickup on the hud (mars_city2 has one; before, the class was missing and the entity did not spawn)
    /// </summary>
    [Test]
    procedure IlBersaglioDellAutorizzazioneDovrebbeDarlaAlPda;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Text.Lexer, DelphiDoom.IdLib.Text.Token,
  DelphiDoom.D3Game.Entity,
  DelphiDoom.Scanner.IdDict, DelphiDoom.Decl.Factory, DelphiDoom.Decl.Source.Memory,
  DelphiDoom.Tests.D3Game.MapRig, DelphiDoom.Tests.D3Game.SyntheticData;

const
  SMapName = 'maps/a';
  SDecls: AnsiString =
    'entityDef worldspawn { "spawnclass" "idWorldspawn" }'#10 +
    'entityDef func_door { "spawnclass" "idDoor" }'#10 +
    'entityDef player_doommarine { "spawnclass" "idPlayer" "hud" "guis/hud.gui" "cursor" "guis/cursor.gui" ' +
    '"text_infoTitle" "Info" "text_noPDA" "No PDA" }'#10 +
    'entityDef info_player_start { "spawnclass" "idPlayerStart" }'#10 +
    'entityDef ammo_types { "ammo_bullets" "1" }'#10 +
    'entityDef ammo_names { "ammo_bullets" "bullets" }'#10 +
    'entityDef target_givesecurity { "spawnclass" "idTarget_GiveSecurity" }'#10;
  SPdas: AnsiString =
    'pda personal { name "Personal" pda_video vid1 }'#10 +
    'pda pda_two { name "Two" fullname "John" }'#10 +
    'video vid1 { name "Welcome" video "mat/video" audio "snd/video" }'#10;
  // the frames of a map load after which GivePDA shows the pickup and opens the first PDA
  LOAD_FRAMES = 12;
  IMPULSE_19 = 19;

function TFakePdaUsercmds.TicCmd(const ATicNumber: Integer): TD3Usercmd;
begin
  Result := Cmd;
end;

procedure TTestD3GamePlayerPdaGame.Setup;
var
  LSource: TDeclMemorySource;
  LSourceRef: IInterface;
begin
  FFiles := TIdLibMemoryFileSystem.Create;
  FFilesRef := FFiles;
  FFiles.SetFile('script/doom_defs.script', TD3SyntheticData.DOOM_DEFS);
  FFiles.SetFile('script/doom_main.script', TD3SyntheticData.DOOM_MAIN);
  FFiles.SetFile('maps/a.map', TD3MapRig.MapText(True));
  FLog := TIdLibLogRecorder.Create;
  FLogRef := FLog;
  FGuis := TD3FakeHudGuis.Create;
  FGuisRef := FGuis as IInterface;
  FUsercmds := TFakePdaUsercmds.Create;
  FUsercmdsRef := FUsercmds;
  LSource := TDeclMemorySource.Create;
  LSourceRef := LSource;
  LSource.Add('def/maps.def', SDecls);
  LSource.Add('newpdas/test.pda', SPdas);
  LSource.Add('materials/test.mtr', TD3SyntheticData.MATERIALS);
  FManager := TDeclFactory.CreateStandardManager(LSource, FLogRef, True);
  FConsole := TIdTech4Console.Create(FLogRef);
  FConsole.Init;
  FComposition := TD3GameComposition.Create(FFilesRef, FLogRef, FManager, FConsole.CVars, nil, nil, nil, nil,
    FUsercmdsRef);
  FComposition.Game.HudGuis := FGuis;
  FComposition.Loader.LoadMap(SMapName);
  FFrame := 0;
end;

procedure TTestD3GamePlayerPdaGame.TearDown;
begin
  FreeAndNil(FComposition);
  FManager := nil;
  if Assigned(FConsole) then
    FConsole.Shutdown;
  FreeAndNil(FConsole);
  FUsercmdsRef := nil;
  FGuisRef := nil;
  FLogRef := nil;
  FFilesRef := nil;
end;

function TTestD3GamePlayerPdaGame.Player: TD3Player;
begin
  Result := FComposition.Game.GetLocalPlayer as TD3Player;
end;

procedure TTestD3GamePlayerPdaGame.Frames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
  begin
    Inc(FFrame);
    FComposition.Runner.RunFrame(FFrame);
  end;
end;

procedure TTestD3GamePlayerPdaGame.Impulse(const AImpulse: Integer);
begin
  FUsercmds.Cmd.Impulse := AImpulse;
  FUsercmds.Cmd.Flags := FUsercmds.Cmd.Flags xor UCF_IMPULSE_SEQUENCE;
  Frames(1);
end;

procedure TTestD3GamePlayerPdaGame.IlPrimoPdaDopoIlCaricamentoDovrebbeAprireIlSistemaDegliObiettivi;
begin
  Frames(LOAD_FRAMES);
  Assert.IsNotNull(Player.Pda.Gui, 'guis/pda.gui of the spawn');
  Player.GivePda('', nil);
  Assert.IsTrue(Player.Pda.IsOpen, 'the first PDA opens');
  Assert.IsTrue(FGuis.Lines.Text.Contains('guis/pda.gui EVENT showPDATip'), FGuis.Lines.Text);
  Assert.AreEqual(1, Player.Hud.EventCount('pdaPickup'));
  Assert.AreEqual(1, Player.Hud.EventCount('pdaPickupHide'));
  Assert.AreEqual(AnsiString('Personal'), Player.Hud.Hud.GetStateString('pda_text'));
  Assert.AreEqual(1, Player.Journal.Videos.Count, 'the videos of the PDA are copied');
  Assert.AreEqual(AnsiString('vid1'), Player.Journal.Videos[0]);
  Assert.AreEqual(AnsiString('Welcome'), Player.Pda.Gui.GetStateString('PDAVideoTitle'));
  Player.GivePda('pda_two', nil);
  Assert.AreEqual(2, Player.Journal.Pdas.Count);
  Assert.AreEqual(AnsiString('personal'), Player.Journal.Pdas[0]);
  Assert.AreEqual(0, Player.Journal.PdaSecurity.Count, 'no clearance without an item');
end;

procedure TTestD3GamePlayerPdaGame.UnPdaDatoDuranteIlCaricamentoNonDovrebbeAprirsi;
begin
  Frames(1);
  Player.GivePda('', nil);
  Assert.IsFalse(Player.Pda.IsOpen);
  Assert.AreEqual(0, Player.Hud.EventCount('pdaPickup'));
  Assert.AreEqual(1, Player.Journal.Pdas.Count);
end;

procedure TTestD3GamePlayerPdaGame.LaGuiAttivaDovrebbeEssereQuellaDelPdaAperto;
begin
  Frames(LOAD_FRAMES);
  Assert.IsNull(Player.ActiveGui);
  Player.GivePda('', nil);
  Assert.IsTrue(Player.ActiveGui = Player.Pda.Gui);
end;

procedure TTestD3GamePlayerPdaGame.EscDovrebbeChiudereIlPdaAperto;
begin
  Frames(LOAD_FRAMES);
  Assert.IsFalse(Player.HandlePdaEscape, 'nothing to close');
  Player.GivePda('', nil);
  Assert.IsTrue(Player.HandlePdaEscape);
  Assert.IsFalse(Player.Pda.IsOpen);
end;

procedure TTestD3GamePlayerPdaGame.LImpulso19DovrebbeChiudereIlPdaAperto;
begin
  Frames(LOAD_FRAMES);
  Player.GivePda('', nil);
  Impulse(IMPULSE_19);
  Assert.IsFalse(Player.Pda.IsOpen);
  // closed, with no weapon of the PDA (the player has no def_weapon): nothing opens it
  Impulse(IMPULSE_19);
  Assert.IsFalse(Player.Pda.IsOpen);
end;

procedure TTestD3GamePlayerPdaGame.IlComandoCloseDovrebbeChiudereERimettereIlToken;
var
  LLexer: TIdLexer;
  LToken: TIdToken;
begin
  Frames(LOAD_FRAMES);
  Player.GivePda('', nil);
  LLexer := TIdLexer.Create;
  try
    Assert.IsTrue(LLexer.LoadMemory('close', 'test'));
    Assert.IsFalse(Player.HandleSingleGuiCommand(nil, LLexer), 'close is put back, as in the original');
    Assert.IsFalse(Player.Pda.IsOpen);
    LToken := TIdToken.Create;
    Assert.IsTrue(LLexer.ReadToken(LToken));
    Assert.IsTrue(LToken.IsText('close'));
  finally
    LLexer.Free;
  end;
end;

procedure TTestD3GamePlayerPdaGame.IlPdaApertoDovrebbeFermareIlMovimento;
var
  LStart: TIdVec3;
  LOpen: Single;
begin
  Frames(LOAD_FRAMES);
  Player.GivePda('', nil);
  LStart := Player.GetPhysics.GetOrigin;
  FUsercmds.Cmd.ForwardMove := 127;
  Frames(20);
  // on the floor only: the player may still be falling
  LOpen := Sqrt(Sqr(Player.GetPhysics.GetOrigin.X - LStart.X) + Sqr(Player.GetPhysics.GetOrigin.Y - LStart.Y));
  Assert.AreEqual(Double(0), Double(LOpen), 1e-3, 'no move with the PDA open');
  Player.HandlePdaEscape;
  Frames(20);
  LOpen := Sqrt(Sqr(Player.GetPhysics.GetOrigin.X - LStart.X) + Sqr(Player.GetPhysics.GetOrigin.Y - LStart.Y));
  Assert.IsTrue(LOpen > 1, 'the player walks with the PDA closed');
end;

procedure TTestD3GamePlayerPdaGame.IlPdaApertoDovrebbeEssereDisegnatoAlPostoDellHud;
var
  LDrawn: Integer;
begin
  Frames(LOAD_FRAMES);
  LDrawn := Player.Hud.Counts.Drawn;
  Assert.IsTrue(LDrawn > 0, 'the hud is drawn before the PDA');
  Player.GivePda('', nil);
  Frames(5);
  Assert.AreEqual(LDrawn, Player.Hud.Counts.Drawn, 'no hud under the objective system');
  Assert.AreEqual(5, Player.Pda.RedrawCount);
  Player.HandlePdaEscape;
  Frames(2);
  Assert.AreEqual(LDrawn + 2, Player.Hud.Counts.Drawn);
  Assert.AreEqual(5, Player.Pda.RedrawCount);
end;

procedure TTestD3GamePlayerPdaGame.IlBersaglioDellAutorizzazioneDovrebbeDarlaAlPda;
var
  LTarget: TD3Entity;
begin
  FFiles.SetFile('maps/b.map', TD3MapRig.MapText(True) +
    '// entity 3'#10'{'#10'"classname" "target_givesecurity"'#10'"name" "security1"'#10'"origin" "0 0 40"'#10 +
    '"text_security" "Red Clearance"'#10'}'#10);
  FComposition.Loader.LoadMap('maps/b');
  Frames(LOAD_FRAMES);
  Player.GivePda('', nil);
  Player.HandlePdaEscape;
  LTarget := FComposition.Game.FindEntity('security1');
  Assert.IsNotNull(LTarget, 'target_givesecurity spawned ' + FLog.Entries.Text);
  LTarget.ProcessEntityEvent(FComposition.Game.GetEvents.Activate, Player);
  Assert.AreEqual(AnsiString('Red Clearance'), Player.Pda.GetPda.GetSecurity, 'the clearance of the PDA');
  Assert.AreEqual(1, Player.Hud.EventCount('securityPickup'));
end;

procedure TTestD3GamePlayerPdaGame.IlPdaDovrebbePassareAlLivelloDopo;
var
  LDict: TIdDict;
begin
  LDict := TIdDict.Create;
  try
    Frames(LOAD_FRAMES);
    Player.GivePda('', nil);
    Player.HandlePdaEscape;
    Player.SavePersistantInfo(LDict);
    Assert.AreEqual(1, LDict.GetInt('pdas'));
    Assert.AreEqual(AnsiString('personal'), LDict.GetString('pda_0'));
    Assert.AreEqual(AnsiString('vid1'), LDict.GetString('video_0'));
    Assert.AreEqual(1, LDict.GetInt('pdaOpened'));
  finally
    LDict.Free;
  end;
end;

end.
