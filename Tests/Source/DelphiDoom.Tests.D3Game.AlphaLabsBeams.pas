{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - func_beam on alphalabs1      }
{  (the real data)                                                             }
{                                                                              }
{  The engine of Doom3 -headless on game/alphalabs1, read only if the data is  }
{  there (DELPHIDOOM_DOOM3_BASE or Reference\_dati\doom3, the folder that has  }
{  base\pak000.pk4); the data are not in the repository.                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.AlphaLabsBeams;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Doom3.Engine;

type
  /// <summary>
  ///   The two func_beam of alphalabs1 with their real def (spawnclass idBeam): func_beam_1 targets func_beam_3 and
  ///   starts off; activated, it shows with its end on the origin of its target and the game presents it on the
  ///   model _BEAM
  /// </summary>
  [TestFixture]
  [Category('D3Game')]
  [Category('RealData')]
  TTestD3GameAlphaLabsBeams = class
  strict private
    FBase: string;
    FSave: string;
    FOutput: TStringBuilder;
    FEngine: TD3Engine;
    class function Base: string; static;
    procedure RunFrames(const ACount: Integer);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>The beam is hidden by start_off, then shown by activate and presented</summary>
    [Test]
    procedure IlRaggioDovrebbeAccendersiVersoIlSuoBersaglio;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Clock.ManualClock, DelphiDoom.Wad.Fs.Disk, DelphiDoom.Wad.Fs.DiskWriter,
  DelphiDoom.IdLib.Math.Vec3, DelphiDoom.Doom3.Types, DelphiDoom.D3Game.Entity, DelphiDoom.D3Game.Beam,
  DelphiDoom.D3Game.EntityRenderModels.Intf;

const
  SPak = 'base\pak000.pk4';
  SMap = 'game/alphalabs1';
  START_FRAMES = 10;

class function TTestD3GameAlphaLabsBeams.Base: string;
var
  LCurrent, LParent: string;
begin
  Result := GetEnvironmentVariable('DELPHIDOOM_DOOM3_BASE');
  if (Result <> '') and TFile.Exists(TPath.Combine(Result, SPak)) then
    Exit;
  Result := '';
  LCurrent := ExtractFilePath(ParamStr(0));
  while LCurrent <> '' do
  begin
    if TFile.Exists(TPath.Combine(LCurrent, 'Reference\_dati\doom3\' + SPak)) then
      Exit(TPath.Combine(LCurrent, 'Reference\_dati\doom3'));
    LParent := ExtractFileDir(ExcludeTrailingPathDelimiter(LCurrent));
    if (LParent = '') or (LParent = ExcludeTrailingPathDelimiter(LCurrent)) then
      Break;
    LCurrent := IncludeTrailingPathDelimiter(LParent);
  end;
end;

procedure TTestD3GameAlphaLabsBeams.Setup;
begin
  FBase := Base;
  FEngine := nil;
  FOutput := nil;
  FSave := '';
end;

procedure TTestD3GameAlphaLabsBeams.TearDown;
begin
  FreeAndNil(FEngine);
  FreeAndNil(FOutput);
  if (FSave <> '') and TDirectory.Exists(FSave) then
    TDirectory.Delete(FSave, True);
end;

procedure TTestD3GameAlphaLabsBeams.RunFrames(const ACount: Integer);
var
  LIndex: Integer;
begin
  for LIndex := 1 to ACount do
    FEngine.RunFrame;
end;

procedure TTestD3GameAlphaLabsBeams.IlRaggioDovrebbeAccendersiVersoIlSuoBersaglio;
var
  LEnvironment: TD3EngineEnvironment;
  LOutput: TStringBuilder;
  LEntity: TD3Entity;
  LBeam, LTarget: TD3Beam;
  LModel: TD3EntityRenderModel;
begin
  if FBase = '' then
  begin
    Assert.Pass('Doom 3 data not found (base\pak000.pk4): test skipped');
    Exit;
  end;
  FSave := TPath.Combine(TPath.GetTempPath, 'dd296beams' + TPath.GetGUIDFileName);
  TDirectory.CreateDirectory(FSave);
  FOutput := TStringBuilder.Create;
  LOutput := FOutput;
  LEnvironment := Default(TD3EngineEnvironment);
  LEnvironment.Clock := TManualClock.Create;
  LEnvironment.Disk := TGameDisk.Create;
  LEnvironment.DiskWriter := TGameDiskWriter.Create;
  LEnvironment.Output :=
    procedure(const AText: string)
    begin
      LOutput.Append(AText);
    end;
  LEnvironment.BasePath := FBase;
  LEnvironment.SavePath := FSave;
  FEngine := TD3Engine.Create(LEnvironment);
  FEngine.Init(['+set', 'fs_basepath', AnsiString(FBase), '+set', 'fs_savepath', AnsiString(FSave), '+map', SMap]);
  RunFrames(START_FRAMES);
  Assert.IsNotNull(FEngine.Game, FOutput.ToString);

  LEntity := FEngine.Game.Game.FindEntity('func_beam_1');
  Assert.IsTrue(LEntity is TD3Beam, 'func_beam_1 is an idBeam ' + FOutput.ToString);
  LBeam := TD3Beam(LEntity);
  LEntity := FEngine.Game.Game.FindEntity('func_beam_3');
  Assert.IsTrue(LEntity is TD3Beam, 'func_beam_3 is an idBeam');
  LTarget := TD3Beam(LEntity);
  Assert.IsTrue(LBeam.TargetBeam = LTarget, 'the target');
  Assert.IsTrue(LTarget.MasterBeam = LBeam, 'the master');
  Assert.IsTrue(LBeam.IsHidden, 'start_off');
  Assert.IsTrue(LTarget.IsHidden, 'the target beam has no target');
  Assert.AreEqual(Single(12), LBeam.GetShaderParm(11), 'width');

  LBeam.ProcessEntityEvent(FEngine.Game.Game.GetEvents.Activate, LBeam);
  RunFrames(2);
  Assert.IsFalse(LBeam.IsHidden, 'activate shows it');
  Assert.IsTrue(LBeam.BeamEnd.Compare(TIdVec3.Create(-768, 3442, 98)), 'the end on the origin of func_beam_3');
  Assert.IsTrue(Assigned(FEngine.Game.Game.EntityRenderModels), 'the presentation');
  Assert.IsTrue(FEngine.Game.Game.EntityRenderModels.FindEntityModel(LBeam.EntityNumber, LModel),
    'the definition of the beam on _BEAM');
  Assert.IsFalse(FEngine.Game.Game.EntityRenderModels.FindEntityModel(LTarget.EntityNumber, LModel),
    'none for the hidden target');
end;

initialization
  TDUnitX.RegisterTestFixture(TTestD3GameAlphaLabsBeams);

end.
