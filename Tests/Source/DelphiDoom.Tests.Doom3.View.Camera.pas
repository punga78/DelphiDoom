{******************************************************************************}
{                                                                              }
{  DelphiDoom: unit tests - TD3ViewCamera                                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.View.Camera;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Doom3.View.Types, DelphiDoom.Doom3.View.Camera;

type
  /// <summary>The free camera</summary>
  [TestFixture]
  [Category('Doom3View')]
  TTestD3ViewCamera = class
  strict private
    function Moved(const AYaw: Single; const AInput: TD3ViewInput; const ASeconds: Double): TD3ViewPose;
    procedure CheckVector(const AExpected, AActual: TIdVec3);
  public
    [Test]
    procedure DovrebbeAndareAvantiLungoXConImbardataZero;
    [Test]
    procedure DovrebbeAndareADestraVersoMenoY;
    [Test]
    procedure DovrebbeCorrereESalireConMaiuscESpazio;
    [Test]
    procedure DovrebbeGirareADestraColMouseELimitareLoSguardo;
  end;

implementation

function TTestD3ViewCamera.Moved(const AYaw: Single; const AInput: TD3ViewInput;
  const ASeconds: Double): TD3ViewPose;
var
  LCamera: TD3ViewCamera;
  LPose: TD3ViewPose;
begin
  LPose := Default(TD3ViewPose);
  LPose.Yaw := AYaw;
  LCamera := TD3ViewCamera.Create(LPose);
  try
    LCamera.Update(AInput, ASeconds);
    Result := LCamera.Pose;
  finally
    LCamera.Free;
  end;
end;

procedure TTestD3ViewCamera.CheckVector(const AExpected, AActual: TIdVec3);
begin
  Assert.AreEqual(Double(AExpected.X), Double(AActual.X), 0.001);
  Assert.AreEqual(Double(AExpected.Y), Double(AActual.Y), 0.001);
  Assert.AreEqual(Double(AExpected.Z), Double(AActual.Z), 0.001);
end;

procedure TTestD3ViewCamera.DovrebbeAndareAvantiLungoXConImbardataZero;
var
  LInput: TD3ViewInput;
begin
  LInput := Default(TD3ViewInput);
  LInput.Forward := 1;
  CheckVector(TIdVec3.Create(D3_VIEW_SPEED * 0.5, 0, 0), Moved(0, LInput, 0.5).Position);
  CheckVector(TIdVec3.Create(0, D3_VIEW_SPEED, 0), Moved(90, LInput, 1).Position);
end;

procedure TTestD3ViewCamera.DovrebbeAndareADestraVersoMenoY;
var
  LInput: TD3ViewInput;
begin
  LInput := Default(TD3ViewInput);
  LInput.Right := 1;
  CheckVector(TIdVec3.Create(0, -D3_VIEW_SPEED, 0), Moved(0, LInput, 1).Position);
end;

procedure TTestD3ViewCamera.DovrebbeCorrereESalireConMaiuscESpazio;
var
  LInput: TD3ViewInput;
begin
  LInput := Default(TD3ViewInput);
  LInput.Up := 1;
  LInput.Fast := True;
  CheckVector(TIdVec3.Create(0, 0, D3_VIEW_SPEED * D3_VIEW_FAST_FACTOR), Moved(0, LInput, 1).Position);
end;

procedure TTestD3ViewCamera.DovrebbeGirareADestraColMouseELimitareLoSguardo;
var
  LInput: TD3ViewInput;
  LPose: TD3ViewPose;
begin
  LInput := Default(TD3ViewInput);
  LInput.LookX := 100;
  LInput.LookY := -10000;
  LPose := Moved(0, LInput, 0);
  Assert.AreEqual(Double(360 - 100 * D3_VIEW_SENSITIVITY), Double(LPose.Yaw), 0.001);
  Assert.AreEqual(Double(D3_VIEW_MAX_PITCH), Double(LPose.Pitch), 0.001);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3ViewCamera);

end.
