{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III host library - the time of the client     }
{  (CL_SetCGameTime, CL_FirstSnapshot, CL_AdjustTimeDelta): the answers are    }
{  computed by hand on cl_cgame.c                                              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Host.ClientServerTime;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Console.Q3.Intf, DelphiDoom.Q3Host.Client.Intf,
  DelphiDoom.Q3Host.ClientState, DelphiDoom.Q3Host.ClientServerTime;

type
  [TestFixture]
  [Category('Q3Host')]
  TTestQ3ClientServerTime = class
  strict private
    FArguments: IQ3CommandArguments;
    FState: TQ3ClientState;
    FStateKeeper: IQ3HostClientState;
    FTime: TQ3ClientServerTime;
    FNudge: Integer;
    FMessage: Integer;
    procedure GiveGamestate;
    procedure GiveSnapshot(AServerTime: Integer; AFlags: Integer = 0);
    /// <summary>A frame of the client: the real time goes on, then CL_SetCGameTime</summary>
    function Frame(AMilliseconds: Integer): Boolean;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure SenzaSnapshotNonDovrebbeEssereAttivo;
    [Test]
    procedure IlPrimoSnapshotDovrebbeFissareIlTempoSulSuo;
    [Test]
    procedure UnoSnapshotNonAttivoDovrebbeEssereIgnorato;
    [Test]
    procedure FraDueSnapshotIlTempoDovrebbeCorrereColTempoReale;
    [Test]
    procedure DopoUnFrameEstrapolatoLaDerivaDovrebbeTornareIndietroDiDue;
    [Test]
    procedure SenzaEstrapolazioneLaDerivaDovrebbeAvanzareDiUno;
    [Test]
    procedure UnoScartoOltreCentoDovrebbeEssereDimezzato;
    [Test]
    procedure IlDimezzamentoDiUnValoreNegativoDovrebbeArrotondareInGiu;
    [Test]
    procedure UnoScartoOltreMezzoSecondoDovrebbeRipartireDalloSnapshot;
    [Test]
    procedure IlTempoNonDovrebbeTornareIndietro;
    [Test]
    procedure IlTimeNudgeDovrebbeEssereLimitatoATrenta;
    [Test]
    procedure UnoSnapshotPiuVecchioDovrebbeEssereUnErrDrop;
    [Test]
    procedure UnNuovoGamestateDovrebbeRicominciare;
    [Test]
    procedure SenzaStatoIlCostruttoreDovrebbeSollevare;
  end;

implementation

uses
  DelphiDoom.Console.Q3.CommandArguments, DelphiDoom.Q3Host.Client.Types;

const
  SNAPFLAG_NOT_ACTIVE = 2;

procedure TTestQ3ClientServerTime.Setup;
begin
  FArguments := TQ3CommandArguments.Create;
  FState := TQ3ClientState.Create(FArguments);
  FStateKeeper := FState;
  FNudge := 0;
  FMessage := 0;
  FTime := TQ3ClientServerTime.Create(FState,
    function: Integer
    begin
      Result := FNudge;
    end);
  GiveGamestate;
end;

procedure TTestQ3ClientServerTime.TearDown;
begin
  FTime.Free;
  FStateKeeper := nil;
  FArguments := nil;
end;

procedure TTestQ3ClientServerTime.GiveGamestate;
begin
  FState.ClearState;
  FState.GamestateEnd(0, 0);
end;

procedure TTestQ3ClientServerTime.GiveSnapshot(AServerTime, AFlags: Integer);
var
  LSnapshot: TQ3ClientSnapshot;
begin
  Inc(FMessage);
  LSnapshot := Default(TQ3ClientSnapshot);
  LSnapshot.MessageNum := FMessage;
  LSnapshot.ServerTime := AServerTime;
  LSnapshot.SnapFlags := AFlags;
  FState.AddSnapshot(LSnapshot, nil);
end;

function TTestQ3ClientServerTime.Frame(AMilliseconds: Integer): Boolean;
begin
  FTime.AddRealTime(AMilliseconds);
  Result := FTime.SetGameTime;
end;

procedure TTestQ3ClientServerTime.SenzaSnapshotNonDovrebbeEssereAttivo;
begin
  Assert.IsTrue(Frame(50));
  Assert.IsFalse(FTime.IsActive);
  Assert.IsFalse(FState.HasServerTime);
  Assert.AreEqual<Integer>(0, FState.ServerTime);
end;

procedure TTestQ3ClientServerTime.IlPrimoSnapshotDovrebbeFissareIlTempoSulSuo;
begin
  GiveSnapshot(5000);
  Assert.IsTrue(Frame(1000));
  Assert.IsTrue(FTime.IsActive);
  Assert.IsTrue(FState.HasServerTime);
  Assert.AreEqual<Integer>(5000, FState.ServerTime);
  Assert.AreEqual<Integer>(4000, FTime.ServerTimeDelta);
end;

procedure TTestQ3ClientServerTime.UnoSnapshotNonAttivoDovrebbeEssereIgnorato;
begin
  GiveSnapshot(5000, SNAPFLAG_NOT_ACTIVE);
  Assert.IsTrue(Frame(1000));
  Assert.IsFalse(FTime.IsActive);
  GiveSnapshot(5050);
  Assert.IsTrue(Frame(50));
  Assert.AreEqual<Integer>(5050, FState.ServerTime);
  Assert.AreEqual<Integer>(4000, FTime.ServerTimeDelta);
end;

procedure TTestQ3ClientServerTime.FraDueSnapshotIlTempoDovrebbeCorrereColTempoReale;
begin
  GiveSnapshot(5000);
  Frame(1000);
  Frame(16);
  Assert.AreEqual<Integer>(5016, FState.ServerTime);
  Frame(17);
  Assert.AreEqual<Integer>(5033, FState.ServerTime);
  // no new snapshot: the delta stays
  Assert.AreEqual<Integer>(4000, FTime.ServerTimeDelta);
end;

procedure TTestQ3ClientServerTime.DopoUnFrameEstrapolatoLaDerivaDovrebbeTornareIndietroDiDue;
begin
  GiveSnapshot(5000);
  Frame(1000);
  GiveSnapshot(5050);
  Frame(50);
  // the time of the frame is computed with the old delta, the adjustment comes after
  Assert.AreEqual<Integer>(5050, FState.ServerTime);
  Assert.AreEqual<Integer>(3998, FTime.ServerTimeDelta);
end;

procedure TTestQ3ClientServerTime.SenzaEstrapolazioneLaDerivaDovrebbeAvanzareDiUno;
begin
  GiveSnapshot(5000);
  Frame(1000);
  GiveSnapshot(5050);
  Frame(50);
  // delta 3998, real time 1100: 5098 is more than 5 ms before the snapshot, no extrapolation
  GiveSnapshot(5150);
  Frame(50);
  Assert.AreEqual<Integer>(5098, FState.ServerTime);
  Assert.AreEqual<Integer>(3999, FTime.ServerTimeDelta);
end;

procedure TTestQ3ClientServerTime.UnoScartoOltreCentoDovrebbeEssereDimezzato;
begin
  GiveSnapshot(5000);
  Frame(1000);
  // new delta 4200, 200 away: (4000 + 4200) >> 1
  GiveSnapshot(5250);
  Frame(50);
  Assert.AreEqual<Integer>(4100, FTime.ServerTimeDelta);
  Assert.AreEqual<Integer>(5050, FState.ServerTime);
end;

procedure TTestQ3ClientServerTime.IlDimezzamentoDiUnValoreNegativoDovrebbeArrotondareInGiu;
begin
  GiveSnapshot(9899);
  Frame(10000);
  Assert.AreEqual<Integer>(-101, FTime.ServerTimeDelta);
  // new delta -300: (-101 + -300) >> 1 is -201, not -200
  GiveSnapshot(10000);
  Frame(300);
  Assert.AreEqual<Integer>(-201, FTime.ServerTimeDelta);
end;

procedure TTestQ3ClientServerTime.UnoScartoOltreMezzoSecondoDovrebbeRipartireDalloSnapshot;
begin
  GiveSnapshot(5000);
  Frame(1000);
  GiveSnapshot(6000);
  Frame(50);
  Assert.AreEqual<Integer>(4950, FTime.ServerTimeDelta);
  Assert.AreEqual<Integer>(6000, FState.ServerTime);
end;

procedure TTestQ3ClientServerTime.IlTempoNonDovrebbeTornareIndietro;
begin
  GiveSnapshot(5000);
  Frame(1000);
  GiveSnapshot(5000);
  Frame(0);
  Assert.AreEqual<Integer>(3998, FTime.ServerTimeDelta);
  Frame(0);
  Assert.AreEqual<Integer>(5000, FState.ServerTime);
  Frame(10);
  Assert.AreEqual<Integer>(5008, FState.ServerTime);
end;

procedure TTestQ3ClientServerTime.IlTimeNudgeDovrebbeEssereLimitatoATrenta;
begin
  GiveSnapshot(5000);
  FNudge := -100;
  Frame(1000);
  Assert.AreEqual<Integer>(5030, FState.ServerTime);
  FNudge := 100;
  Frame(100);
  Assert.AreEqual<Integer>(5070, FState.ServerTime);
end;

procedure TTestQ3ClientServerTime.UnoSnapshotPiuVecchioDovrebbeEssereUnErrDrop;
begin
  GiveSnapshot(5000);
  Assert.IsTrue(Frame(1000));
  GiveSnapshot(4999);
  Assert.IsFalse(Frame(50));
end;

procedure TTestQ3ClientServerTime.UnNuovoGamestateDovrebbeRicominciare;
begin
  GiveSnapshot(5000);
  Frame(1000);
  GiveGamestate;
  Assert.IsFalse(FState.HasServerTime);
  Assert.IsTrue(Frame(50));
  Assert.IsFalse(FTime.IsActive);
  // the new level counts its time from a lower number; the real time of the client goes on
  GiveSnapshot(100);
  Assert.IsTrue(Frame(50));
  Assert.AreEqual<Integer>(100, FState.ServerTime);
  Assert.AreEqual<Integer>(-1000, FTime.ServerTimeDelta);
end;

procedure TTestQ3ClientServerTime.SenzaStatoIlCostruttoreDovrebbeSollevare;
begin
  Assert.WillRaise(
    procedure
    begin
      TQ3ClientServerTime.Create(nil).Free;
    end, EArgumentNilException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ClientServerTime);

end.
