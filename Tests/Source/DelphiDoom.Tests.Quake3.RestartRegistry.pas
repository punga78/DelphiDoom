{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the registry of the services   }
{  that restart (the order of CL_Vid_Restart_f and CL_StartHunkUsers)          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.RestartRegistry;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, System.Classes, DelphiDoom.Quake3.Restart.Intf;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3RestartRegistry = class
  strict private
    FCalls: TStringList;
    FRegistry: IQ3RestartRegistry;
    procedure AddAll;
    function Calls: string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure LArrestoDovrebbeSeguireLOrdineDiVidRestart;
    [Test]
    procedure LAvvioDovrebbeAvereUiPrimaDiCgameEIlFileSystemPerPrimo;
    [Test]
    procedure SoloGliStadiChiestiDovrebberoFermarsiEContare;
    [Test]
    procedure UnoStadioSenzaServizioDovrebbeEsserSaltato;
    [Test]
    procedure DueServiziPerLoStessoStadioDovrebberoSollevare;
    [Test]
    procedure ClearDovrebbeLasciareIServizi;
  end;

implementation

uses
  DelphiDoom.Quake3.Restart.Registry, DelphiDoom.Tests.Quake3.RestartFakes;

procedure TTestQ3RestartRegistry.Setup;
begin
  FCalls := TStringList.Create;
  FRegistry := TQ3RestartRegistry.Create;
end;

procedure TTestQ3RestartRegistry.TearDown;
begin
  FRegistry := nil;
  FreeAndNil(FCalls);
end;

procedure TTestQ3RestartRegistry.AddAll;
begin
  // added out of order on purpose: the order is the registry's
  FRegistry.Add(TQ3RestartStage.FileSystem, TQ3FakeRestartable.Create('fs', FCalls));
  FRegistry.Add(TQ3RestartStage.ClientGame, TQ3FakeRestartable.Create('cgame', FCalls));
  FRegistry.Add(TQ3RestartStage.Renderer, TQ3FakeRestartable.Create('renderer', FCalls));
  FRegistry.Add(TQ3RestartStage.Ui, TQ3FakeRestartable.Create('ui', FCalls));
  FRegistry.Add(TQ3RestartStage.Sound, TQ3FakeRestartable.Create('sound', FCalls));
end;

function TTestQ3RestartRegistry.Calls: string;
begin
  Result := string.Join(',', FCalls.ToStringArray);
end;

procedure TTestQ3RestartRegistry.LArrestoDovrebbeSeguireLOrdineDiVidRestart;
begin
  AddAll;
  FRegistry.Shutdown([Low(TQ3RestartStage)..High(TQ3RestartStage)]);
  Assert.AreEqual('down ui,down cgame,down sound,down renderer,down fs', Calls);
end;

procedure TTestQ3RestartRegistry.LAvvioDovrebbeAvereUiPrimaDiCgameEIlFileSystemPerPrimo;
begin
  AddAll;
  FRegistry.Startup([Low(TQ3RestartStage)..High(TQ3RestartStage)]);
  // FS_Restart, CL_InitRef, S_Init, CL_InitUI (CL_StartHunkUsers), then CL_InitCGame
  Assert.AreEqual('up fs,up renderer,up sound,up ui,up cgame', Calls);
end;

procedure TTestQ3RestartRegistry.SoloGliStadiChiestiDovrebberoFermarsiEContare;
var
  LStage: TQ3RestartStage;
begin
  AddAll;
  FRegistry.Shutdown([TQ3RestartStage.Ui, TQ3RestartStage.ClientGame, TQ3RestartStage.Renderer]);
  FRegistry.Startup([TQ3RestartStage.Renderer, TQ3RestartStage.Ui, TQ3RestartStage.ClientGame]);
  FRegistry.Startup([TQ3RestartStage.ClientGame]);
  Assert.AreEqual('down ui,down cgame,down renderer,up renderer,up ui,up cgame,up cgame', Calls);
  Assert.AreEqual<Integer>(1, FRegistry.Shutdowns(TQ3RestartStage.ClientGame));
  Assert.AreEqual<Integer>(2, FRegistry.Startups(TQ3RestartStage.ClientGame));
  for LStage in [TQ3RestartStage.Sound, TQ3RestartStage.FileSystem] do
  begin
    Assert.AreEqual<Integer>(0, FRegistry.Shutdowns(LStage));
    Assert.AreEqual<Integer>(0, FRegistry.Startups(LStage));
  end;
end;

procedure TTestQ3RestartRegistry.UnoStadioSenzaServizioDovrebbeEsserSaltato;
begin
  FRegistry.Add(TQ3RestartStage.Ui, TQ3FakeRestartable.Create('ui', FCalls));
  FRegistry.Shutdown([TQ3RestartStage.Ui, TQ3RestartStage.Sound]);
  Assert.AreEqual('down ui', Calls);
  Assert.IsFalse(FRegistry.Has(TQ3RestartStage.Sound));
  Assert.AreEqual<Integer>(0, FRegistry.Shutdowns(TQ3RestartStage.Sound), 'a missing service is not counted');
end;

procedure TTestQ3RestartRegistry.DueServiziPerLoStessoStadioDovrebberoSollevare;
begin
  FRegistry.Add(TQ3RestartStage.Ui, TQ3FakeRestartable.Create('ui', FCalls));
  Assert.WillRaise(
    procedure
    begin
      FRegistry.Add(TQ3RestartStage.Ui, TQ3FakeRestartable.Create('ui2', FCalls));
    end, EArgumentException);
end;

procedure TTestQ3RestartRegistry.ClearDovrebbeLasciareIServizi;
var
  LService: IQ3Restartable;
  LObject: TQ3FakeRestartable;
begin
  LObject := TQ3FakeRestartable.Create('ui', FCalls);
  LService := LObject;
  FRegistry.Add(TQ3RestartStage.Ui, LService);
  FRegistry.Clear;
  Assert.IsFalse(FRegistry.Has(TQ3RestartStage.Ui));
  // only the reference of the test is left
  Assert.AreEqual<Integer>(1, LObject.RefCount);
  FRegistry.Shutdown([TQ3RestartStage.Ui]);
  Assert.AreEqual('', Calls);
end;

end.
