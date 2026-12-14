{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests of the undo of the last move (issue 210), with a     }
{  fake unit                                                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.XcomBattle.StepUndo;

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.XcomMod.MapBlock, DelphiDoom.XcomBattle.UnitPose,
  DelphiDoom.XcomBattle.StepSubject.Intf, DelphiDoom.XcomBattle.StepUndo;

type
  TFakeStepSubject = class(TInterfacedObject, IXcomStepSubject)
  public
    Current: TXcomUnitPose;
    Seen: TArray<Int64>;
    Restorable: Boolean;
    Restored: Integer;
    /// <summary>A unit that stands with its time units</summary>
    constructor Create;
    /// <summary>The pose set by the test</summary>
    function Pose: TXcomUnitPose;
    /// <summary>The field Restorable</summary>
    function CanRestore: Boolean;
    /// <summary>A copy of Seen</summary>
    function Observation: TArray<Int64>;
    /// <summary>Takes the pose and counts the calls</summary>
    procedure Restore(const APose: TXcomUnitPose);
    /// <summary>The unit walks one tile and spends time units</summary>
    procedure Walk;
  end;

  [TestFixture]
  [Category('XcomBattle')]
  TTestXcomStepUndo = class
  strict private
    FUndo: TXcomStepUndo;
    FSubject: TFakeStepSubject;
    FSubjectRef: IXcomStepSubject;
    /// <summary>A whole order that walks</summary>
    procedure Order;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRiportareLUnitaDovEra;
    [Test]
    procedure DovrebbeAnnullareUnaSolaVolta;
    [Test]
    procedure NonDovrebbeAnnullareSeSiEVistoQualcosa;
    [Test]
    procedure NonDovrebbeAnnullareSeLUnitaHaFattoAltroDopo;
    [Test]
    procedure NonDovrebbeAnnullarePrimaCheIlCamminoSiaFinito;
    [Test]
    procedure NonDovrebbeAnnullareSeLUnitaNonSiPuoRipristinare;
    [Test]
    procedure UnOrdineCheNonFaCamminareDovrebbeTenereLaMossaDiPrima;
    [Test]
    procedure UnCamminoCheNonSpostaNonLasciaNienteDaAnnullare;
    [Test]
    procedure ClearDovrebbeDimenticare;
  end;

implementation

{ TFakeStepSubject }

constructor TFakeStepSubject.Create;
begin
  inherited Create;
  Current := Default(TXcomUnitPose);
  Current.Position := TXcomPosition.Make(3, 4, 0);
  Current.TimeUnits := 60;
  Seen := TArray<Int64>.Create(1, 2, 3);
  Restorable := True;
end;

function TFakeStepSubject.Pose: TXcomUnitPose;
begin
  Result := Current;
end;

function TFakeStepSubject.CanRestore: Boolean;
begin
  Result := Restorable;
end;

function TFakeStepSubject.Observation: TArray<Int64>;
begin
  Result := Copy(Seen);
end;

procedure TFakeStepSubject.Restore(const APose: TXcomUnitPose);
begin
  Current := APose;
  Inc(Restored);
end;

procedure TFakeStepSubject.Walk;
begin
  Current.Position := Current.Position + TXcomPosition.Make(1, 0, 0);
  Dec(Current.TimeUnits, 4);
end;

{ TTestXcomStepUndo }

procedure TTestXcomStepUndo.Setup;
begin
  FUndo := TXcomStepUndo.Create;
  FSubject := TFakeStepSubject.Create;
  FSubjectRef := FSubject;
end;

procedure TTestXcomStepUndo.TearDown;
begin
  FreeAndNil(FUndo);
  FSubjectRef := nil;
end;

procedure TTestXcomStepUndo.Order;
begin
  FUndo.Prepare(FSubjectRef);
  FSubject.Walk;
  FUndo.Started(True);
  FUndo.Settle;
end;

procedure TTestXcomStepUndo.DovrebbeRiportareLUnitaDovEra;
begin
  Order;
  Assert.IsTrue(FUndo.Undo);
  Assert.AreEqual(3, FSubject.Current.Position.X);
  Assert.AreEqual(60, FSubject.Current.TimeUnits);
end;

procedure TTestXcomStepUndo.DovrebbeAnnullareUnaSolaVolta;
begin
  Order;
  Order;
  Assert.IsTrue(FUndo.Undo);
  Assert.AreEqual(4, FSubject.Current.Position.X, 'only the last move');
  Assert.IsFalse(FUndo.Undo);
  Assert.AreEqual(1, FSubject.Restored);
end;

procedure TTestXcomStepUndo.NonDovrebbeAnnullareSeSiEVistoQualcosa;
begin
  Order;
  FSubject.Seen[1] := 7;
  Assert.IsFalse(FUndo.Undo);
  Assert.AreEqual(4, FSubject.Current.Position.X);
end;

procedure TTestXcomStepUndo.NonDovrebbeAnnullareSeLUnitaHaFattoAltroDopo;
begin
  Order;
  Dec(FSubject.Current.TimeUnits, 1);
  Assert.IsFalse(FUndo.Undo);
  Assert.AreEqual(0, FSubject.Restored);
end;

procedure TTestXcomStepUndo.NonDovrebbeAnnullarePrimaCheIlCamminoSiaFinito;
begin
  FUndo.Prepare(FSubjectRef);
  FUndo.Started(True);
  FSubject.Walk;
  Assert.IsFalse(FUndo.Undo);
end;

procedure TTestXcomStepUndo.NonDovrebbeAnnullareSeLUnitaNonSiPuoRipristinare;
begin
  Order;
  FSubject.Restorable := False;
  Assert.IsFalse(FUndo.Undo);
end;

procedure TTestXcomStepUndo.UnOrdineCheNonFaCamminareDovrebbeTenereLaMossaDiPrima;
begin
  Order;
  // a click that only selects or previews
  FUndo.Prepare(FSubjectRef);
  FUndo.Started(False);
  Assert.IsTrue(FUndo.Undo);
  Assert.AreEqual(3, FSubject.Current.Position.X);
end;

procedure TTestXcomStepUndo.UnCamminoCheNonSpostaNonLasciaNienteDaAnnullare;
begin
  FUndo.Prepare(FSubjectRef);
  FUndo.Started(True);
  FUndo.Settle;
  Assert.IsFalse(FUndo.Undo);
end;

procedure TTestXcomStepUndo.ClearDovrebbeDimenticare;
begin
  Order;
  FUndo.Clear;
  Assert.IsFalse(FUndo.Undo);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestXcomStepUndo);

end.
