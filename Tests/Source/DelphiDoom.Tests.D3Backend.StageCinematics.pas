{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the cinematics of the stages      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.StageCinematics;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Classes,
  DUnitX.TestFramework,
  DelphiDoom.D3Backend.Material.Intf,
  DelphiDoom.D3Backend.Cinematic.Intf,
  DelphiDoom.D3Backend.StageCinematics;

type
  [TestFixture]
  [Category('d3backend')]
  TTestD3BackendStageCinematics = class(TObject)
  strict private
    FOpened: TStringList;
    FMaterial: ID3BackendMaterial;
    function Opener: TD3CinematicOpener;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRifiutareLApritoreNil;
    [Test]
    procedure DovrebbeAprireUnaVoltaLaCinematicaDiUnoStadio;
    [Test]
    procedure DovrebbeDareNilAUnoStadioSenzaCinematica;
    [Test]
    procedure DovrebbeDareErroreSeLApritoreNonDaNulla;
  end;

implementation

uses
  System.SysUtils,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.RoqCinematic,
  DelphiDoom.Tests.D3Backend.FakeMaterial;

{ TTestD3BackendStageCinematics }

procedure TTestD3BackendStageCinematics.Setup;
var
  LMaterial: TTestD3BackendMaterial;
  LStage: TMaterialStage;
begin
  FOpened := TStringList.Create;
  LMaterial := TTestD3BackendMaterial.Create('screens/video', True, TMaterialCoverage(0), 1, 0, 0);
  FMaterial := LMaterial;
  LStage := Default(TMaterialStage);
  LMaterial.AddStage(LStage, nil);
  LStage.Texture.HasCinematic := True;
  LStage.Texture.CinematicName := 'video/intro.roq';
  LStage.Texture.CinematicLoop := True;
  LMaterial.AddStage(LStage, nil);
  LStage := Default(TMaterialStage);
  LStage.Texture.IsSoundMap := True;
  LMaterial.AddStage(LStage, nil);
end;

procedure TTestD3BackendStageCinematics.TearDown;
begin
  FMaterial := nil;
  FOpened.Free;
end;

function TTestD3BackendStageCinematics.Opener: TD3CinematicOpener;
var
  LOpened: TStringList;
begin
  LOpened := FOpened;
  Result :=
    function(const AFileName: AnsiString; const ALoop, AIsSoundMap: Boolean): ID3BackendCinematic
    begin
      LOpened.Add(Format('%s %d %d', [string(AFileName), Ord(ALoop), Ord(AIsSoundMap)]));
      Result := TD3RoqCinematic.Create(nil);
    end;
end;

procedure TTestD3BackendStageCinematics.DovrebbeRifiutareLApritoreNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3StageCinematics.Create(nil);
    end, EArgumentNilException);
end;

procedure TTestD3BackendStageCinematics.DovrebbeAprireUnaVoltaLaCinematicaDiUnoStadio;
var
  LCinematics: TD3StageCinematics;
  LReference: IInterface;
  LFirst: ID3BackendCinematic;
begin
  LCinematics := TD3StageCinematics.Create(Opener());
  LReference := LCinematics;
  LFirst := LCinematics.CinematicOf(FMaterial, 1);
  Assert.IsNotNull(LFirst);
  Assert.AreEqual(Pointer(LFirst), Pointer(LCinematics.CinematicOf(FMaterial, 1)), 'kept');
  Assert.IsNotNull(LCinematics.CinematicOf(FMaterial, 2), 'a soundMap');
  Assert.AreEqual('video/intro.roq 1 0'#13#10' 0 1', FOpened.Text.TrimRight);
  Assert.AreEqual(2, LCinematics.Opened);
end;

procedure TTestD3BackendStageCinematics.DovrebbeDareNilAUnoStadioSenzaCinematica;
var
  LCinematics: TD3StageCinematics;
  LReference: IInterface;
begin
  LCinematics := TD3StageCinematics.Create(Opener());
  LReference := LCinematics;
  Assert.IsNull(LCinematics.CinematicOf(FMaterial, 0));
  Assert.IsNull(LCinematics.CinematicOf(FMaterial, 3), 'out of the stages');
  Assert.IsNull(LCinematics.CinematicOf(nil, 1));
  Assert.AreEqual(0, FOpened.Count);
end;

procedure TTestD3BackendStageCinematics.DovrebbeDareErroreSeLApritoreNonDaNulla;
var
  LCinematics: TD3StageCinematics;
  LReference: IInterface;
begin
  LCinematics := TD3StageCinematics.Create(
    function(const AFileName: AnsiString; const ALoop, AIsSoundMap: Boolean): ID3BackendCinematic
    begin
      Result := nil;
    end);
  LReference := LCinematics;
  Assert.WillRaise(
    procedure
    begin
      LCinematics.CinematicOf(FMaterial, 1);
    end, ED3BackendException);
end;

end.
