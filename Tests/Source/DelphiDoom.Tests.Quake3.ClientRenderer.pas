{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the renderer that the client   }
{  of "-cgame" gets from the composition root, on a folder made by the test    }
{  (nothing of OpenArena needed)                                               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.ClientRenderer;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Quake3.DedicatedServer;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3ClientRenderer = class
  strict private
    FFolder: string;
    FOutput: TStringBuilder;
    FServer: TQ3DedicatedServer;
    procedure AddFile(const AName: string; const AData: TBytes);
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure UnaShaderRegistrataDovrebbeCaricareLImmagineEContarsiNelRegistratore;
    [Test]
    procedure UnMondoDanneggiatoDovrebbeDareUnAvvisoSullaConsole;
    [Test]
    procedure SenzaCgameNonDovrebbeEsserciUnRenderer;
    [Test]
    procedure UnFrameDovrebbeContareIBatchELeChiamateGl;
    [Test]
    procedure UnModelloAssenteDovrebbeDareZeroEFinireNellElencoDeiNonTrovati;
  end;

implementation

uses
  System.IOUtils, DelphiDoom.Clock.Intf, DelphiDoom.Clock.ManualClock, DelphiDoom.Quake3.Clock.Adapter,
  DelphiDoom.Quake3.Types, DelphiDoom.Quake3.CommandLine, DelphiDoom.Quake3.Factory,
  DelphiDoom.Q3Render.Host.Adapter, DelphiDoom.Q3Render.Types;

const
  // an uncompressed true colour TGA of one pixel: 18 bytes of header and BGR
  ONE_PIXEL_TGA: array[0..20] of Byte = (0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 0, 1, 0, 24, 0, 10, 20, 30);

function CreateServer(const AFolder: string; const AExtra: string; const AOutput: TStringBuilder): TQ3DedicatedServer;
var
  LOptions: TQ3ProgramOptions;
  LError: string;
  LClock: IClock;
  LArguments: TArray<string>;
begin
  LArguments := ['-fs_basepath', AFolder, '-frames', '1'];
  if AExtra <> '' then
    LArguments := LArguments + [AExtra];
  Assert.IsTrue(TQ3CommandLine.Parse(LArguments, LOptions, LError), LError);
  LClock := TManualClock.Create;
  Result := TQuake3Factory.CreateDedicatedServer(LOptions, TQ3ClockAdapter.Create(LClock),
    procedure(AText: string)
    begin
      AOutput.Append(AText);
    end);
end;

{ TTestQ3ClientRenderer }

procedure TTestQ3ClientRenderer.Setup;
begin
  FFolder := TPath.Combine(TPath.GetTempPath, 'ddq3ren_' + TGUID.NewGuid.ToString.Substring(1, 8));
  TDirectory.CreateDirectory(FFolder);
  FOutput := TStringBuilder.Create;
  FServer := nil;
end;

procedure TTestQ3ClientRenderer.TearDown;
begin
  FServer.Free;
  FOutput.Free;
  if TDirectory.Exists(FFolder) then
    TDirectory.Delete(FFolder, True);
end;

procedure TTestQ3ClientRenderer.AddFile(const AName: string; const AData: TBytes);
var
  LPath: string;
begin
  LPath := TPath.Combine(TPath.Combine(FFolder, 'baseoa'), AName);
  TDirectory.CreateDirectory(ExtractFilePath(LPath));
  TFile.WriteAllBytes(LPath, AData);
end;

procedure TTestQ3ClientRenderer.UnaShaderRegistrataDovrebbeCaricareLImmagineEContarsiNelRegistratore;
var
  LData: TBytes;
begin
  SetLength(LData, Length(ONE_PIXEL_TGA));
  Move(ONE_PIXEL_TGA[0], LData[0], Length(ONE_PIXEL_TGA));
  AddFile('gfx\test.tga', LData);
  FServer := CreateServer(FFolder, '-cgame', FOutput);
  Assert.AreEqual(1, FServer.Parts.CgameRendererIntf.RegisterShader('gfx/test'));
  Assert.AreEqual(1, FServer.Parts.CgameRenderer.CallCount('RegisterShader'), 'il registratore conta la chiamata');
  Assert.AreEqual(1, FServer.Parts.RenderSystem.Images.LoadedCount, 'l''immagine e'' stata letta davvero');
end;

procedure TTestQ3ClientRenderer.UnMondoDanneggiatoDovrebbeDareUnAvvisoSullaConsole;
begin
  AddFile('maps\bad.bsp', TBytes.Create(1, 2, 3, 4, 5, 6, 7, 8));
  FServer := CreateServer(FFolder, '-cgame', FOutput);
  FServer.Parts.CgameRendererIntf.LoadWorld('maps/bad.bsp');
  Assert.IsFalse(Assigned((FServer.Parts.CgameRendererIntf as TQ3HostRendererAdapter).World));
  Assert.IsTrue(FOutput.ToString.Contains('I_Warning: RE_LoadWorldMap'), FOutput.ToString);
end;

procedure TTestQ3ClientRenderer.SenzaCgameNonDovrebbeEsserciUnRenderer;
begin
  FServer := CreateServer(FFolder, '', FOutput);
  // RenderSystem comes from the renderer: no renderer, no tables
  Assert.IsFalse(Assigned(FServer.Parts.CgameRendererIntf));
end;

procedure TTestQ3ClientRenderer.UnFrameDovrebbeContareIBatchELeChiamateGl;
var
  LData: TBytes;
  LTotals: TQ3RenderTotals;
  LShader: Integer;
begin
  SetLength(LData, Length(ONE_PIXEL_TGA));
  Move(ONE_PIXEL_TGA[0], LData[0], Length(ONE_PIXEL_TGA));
  AddFile('gfx\test.tga', LData);
  FServer := CreateServer(FFolder, '-cgame', FOutput);
  LShader := FServer.Parts.CgameRendererIntf.RegisterShader('gfx/test');
  FServer.Parts.CgameFrames.BeginFrame;
  FServer.Parts.CgameRendererIntf.DrawStretchPic(0, 0, 16, 16, 0, 0, 1, 1, LShader);
  FServer.Parts.CgameFrames.EndFrame('1');
  LTotals := FServer.Parts.CgameFrames.Totals;
  Assert.AreEqual<Integer>(1, LTotals.Frames);
  Assert.AreEqual<Integer>(1, LTotals.Batches);
  Assert.AreEqual<Integer>(0, LTotals.DrawSurfs, 'nessuna scena');
  Assert.IsTrue(FServer.Parts.CgameGlCalls.CallCount > 0);
  Assert.AreEqual<Int64>(0, FServer.Parts.CgameGlCalls.Stream.Size, 'nessun testo tenuto');
end;

procedure TTestQ3ClientRenderer.UnModelloAssenteDovrebbeDareZeroEFinireNellElencoDeiNonTrovati;
begin
  FServer := CreateServer(FFolder, '-cgame', FOutput);
  Assert.AreEqual(0, FServer.Parts.CgameRendererIntf.RegisterModel('models/a_barrel.md3'));
  Assert.AreEqual(0, FServer.Parts.CgameRendererIntf.RegisterModel('models/b.md3'));
  Assert.AreEqual(0, FServer.Parts.CgameRendererIntf.RegisterModel('models/a_barrel.md3'));
  Assert.AreEqual('Quake3Server: 2 models not found: models/a_barrel.md3, models/b.md3',
    TQ3DedicatedServer.MissingModelsText(FServer.Parts.RenderSystem.Models.MissingNames));
  Assert.AreEqual('', TQ3DedicatedServer.MissingModelsText(nil));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3ClientRenderer);

end.
