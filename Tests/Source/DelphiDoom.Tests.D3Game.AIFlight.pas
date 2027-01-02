{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - the numbers of the flight of }
{  an idAI. Expected values worked out by hand from AI.cpp: no C++ parity.     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.AIFlight;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Scanner.IdDict, DelphiDoom.D3Game.AI.Flight;

type
  /// <summary>A frame of the game is 16 ms in every expected value</summary>
  [TestFixture]
  [Category('D3Game')]
  TTestD3GameAIFlight = class
  strict private
    FArgs: TIdDict;
    FFlight: TD3AIFlight;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>From where the velocity brings in 0.3 s; four times as much with the default scale</summary>
    [Test]
    procedure SeekGoalDovrebbePuntareAllaMetaDallaPosizionePrevista;
    /// <summary>fly_bob_vert is the frequency to the side, as in the original</summary>
    [Test]
    procedure BobDovrebbeUsareLeChiaviScambiate;
    /// <summary>Damped, then a little toward the speed of the move, never over it</summary>
    [Test]
    procedure AdjustSpeedDovrebbeAndareVersoLaVelocitaDelMovimento;
    /// <summary>One twentieth of the lean for each frame, within the maximum; straight when slow</summary>
    [Test]
    procedure AdjustAnglesDovrebbeInclinarsiPocoAllaVolta;
    /// <summary>Every field, the angles too</summary>
    [Test]
    procedure IlSalvataggioDovrebbeTenereChiaviEAngoli;
  end;

implementation

uses
  System.SysUtils, System.Classes, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.IdLib.Math.Mat3,
  DelphiDoom.D3Game.SaveGame.Intf, DelphiDoom.Tests.D3Game.FakeSaveClasses;

procedure TTestD3GameAIFlight.Setup;
begin
  FArgs := TIdDict.Create;
  FFlight := TD3AIFlight.Create;
end;

procedure TTestD3GameAIFlight.TearDown;
begin
  FreeAndNil(FFlight);
  FreeAndNil(FArgs);
end;

procedure TTestD3GameAIFlight.SeekGoalDovrebbePuntareAllaMetaDallaPosizionePrevista;
var
  LVelocity: TIdVec3;
begin
  // predicted at 130 of 200: 70 * 0.016
  LVelocity := FFlight.SeekGoal(TIdVec3.Create(100, 0, 0), TIdVec3.Create(100, 0, 0), TIdVec3.Create(200, 0, 50));
  Assert.AreEqual(Double(101.12), Double(LVelocity.X), 0.001);
  Assert.AreEqual(Double(0.8), Double(LVelocity.Z), 0.001);
  FFlight.ReadKeys(FArgs);
  LVelocity := FFlight.SeekGoal(TIdVec3.Create(100, 0, 0), TIdVec3.Create(100, 0, 0), TIdVec3.Create(200, 0, 50));
  Assert.AreEqual(Double(104.48), Double(LVelocity.X), 0.001, 'fly_seek_scale is 4 by default');
end;

procedure TTestD3GameAIFlight.BobDovrebbeUsareLeChiaviScambiate;
var
  LVelocity, LStill: TIdVec3;
begin
  LStill.Zero;
  Assert.AreEqual(Double(0), Double(FFlight.Bob(LStill, TIdMat3.Identity, 1000, 0).Length), 0.0, 'no strength');
  FArgs.SetValue('fly_bob_vert', '0');
  FArgs.SetValue('fly_bob_horz', '1');
  FFlight.ReadKeys(FArgs);
  LVelocity := FFlight.Bob(LStill, TIdMat3.Identity, 1000, 0);
  Assert.AreEqual(Double(0), Double(LVelocity.Y), 0.0, 'the key vert is that of the side');
  Assert.AreEqual(Double(Sin(1.0) * 50 * 0.016), Double(LVelocity.Z), 0.001);
  LVelocity := FFlight.Bob(LStill, TIdMat3.Identity, 1000, 2);
  Assert.AreEqual(Double(Sin(1.994) * 50 * 0.016), Double(LVelocity.Z), 0.001, 'each AI at its own time');
end;

procedure TTestD3GameAIFlight.AdjustSpeedDovrebbeAndareVersoLaVelocitaDelMovimento;
var
  LVelocity: TIdVec3;
begin
  // 100 * ( 1 - 0.15 * 0.016 ) = 99.76, then ( 140 - 99.76 ) * 0.016 more
  LVelocity := TD3AIFlight.AdjustSpeed(TIdVec3.Create(0, 100, 0), 140);
  Assert.AreEqual(Double(100.40384), Double(LVelocity.Y), 0.001);
  LVelocity := TD3AIFlight.AdjustSpeed(TIdVec3.Create(0, 400, 0), 140);
  Assert.AreEqual(Double(140), Double(LVelocity.Y), 0.001, 'never faster than the move');
  LVelocity := TD3AIFlight.AdjustSpeed(TIdVec3.Create(0, 100, 0), 0);
  Assert.AreEqual(Double(98.16384), Double(LVelocity.Y), 0.001, 'without a move it slows down');
end;

procedure TTestD3GameAIFlight.AdjustAnglesDovrebbeInclinarsiPocoAllaVolta;
begin
  FFlight.ReadKeys(FArgs);
  // 70 to the left at a fly speed of 140: 0.5 * -90 degrees; 14 up: 0.1 * -45
  FFlight.AdjustAngles(TIdVec3.Create(0, 70, 14), TIdMat3.Identity, 140);
  Assert.AreEqual(Double(-45 * 0.05), Double(FFlight.Roll), 0.001);
  Assert.AreEqual(Double(-4.5 * 0.05), Double(FFlight.Pitch), 0.001);
  Assert.IsTrue(FFlight.IsLeaning);
  FFlight.AdjustAngles(TIdVec3.Create(0, 4, 0), TIdMat3.Identity, 140);
  Assert.AreEqual(Double(-45 * 0.05 * 0.95), Double(FFlight.Roll), 0.001, 'slow: back to straight');
  FFlight.Free;
  FFlight := TD3AIFlight.Create;
  FFlight.ReadKeys(FArgs);
  FFlight.AdjustAngles(TIdVec3.Create(0, -700, -700), TIdMat3.Identity, 140);
  Assert.AreEqual(Double(60 * 0.05), Double(FFlight.Roll), 0.001, 'fly_roll_max');
  Assert.AreEqual(Double(30 * 0.05), Double(FFlight.Pitch), 0.001, 'fly_pitch_max');
end;

procedure TTestD3GameAIFlight.IlSalvataggioDovrebbeTenereChiaviEAngoli;
var
  LStream: TMemoryStream;
  LSave: ID3SaveGame;
  LRestore: ID3RestoreGame;
  LRestored: TD3AIFlight;
  LVelocity: TIdVec3;
begin
  FFlight.ReadKeys(FArgs);
  LVelocity := TIdVec3.Create(20, 70, 14);
  FFlight.AdjustAngles(LVelocity, TIdMat3.Identity, 140);
  LRestored := TD3AIFlight.Create;
  LStream := TMemoryStream.Create;
  try
    LSave := TD3FakeSaveClasses.CreateSave(LStream);
    FFlight.SaveTo(LSave);
    LSave := nil;
    LRestore := TD3FakeSaveClasses.CreateRestore(LStream);
    LRestored.RestoreFrom(LRestore);
    Assert.AreEqual(LStream.Size, LStream.Position, 'all of it read');
    LRestore := nil;
    Assert.AreEqual(FFlight.Roll, LRestored.Roll);
    Assert.AreEqual(FFlight.Pitch, LRestored.Pitch);
    // the keys: the same next frame
    FFlight.AdjustAngles(LVelocity, TIdMat3.Identity, 140);
    LRestored.AdjustAngles(LVelocity, TIdMat3.Identity, 140);
    Assert.AreEqual(FFlight.Roll, LRestored.Roll);
    Assert.AreEqual(FFlight.Pitch, LRestored.Pitch);
    Assert.IsTrue(FFlight.Bob(LVelocity, TIdMat3.Identity, 777, 3).Compare(
      LRestored.Bob(LVelocity, TIdMat3.Identity, 777, 3)), 'the bob');
    Assert.IsTrue(FFlight.SeekGoal(LVelocity, LVelocity, LVelocity * 9).Compare(
      LRestored.SeekGoal(LVelocity, LVelocity, LVelocity * 9)), 'the seek');
  finally
    LStream.Free;
    LRestored.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameAIFlight);

end.
