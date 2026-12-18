{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer library - RE_Shutdown and       }
{  R_Init on the same renderer (vid_restart)                                   }
{                                                                              }
{  A file system in memory with one image, the recorder of Q3Host inside the   }
{  adapter, a fake GL api behind the dispatch sink. No OpenArena, no context   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.Restart;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  DUnitX.TestFramework, System.SysUtils, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Q3Host.Client.Intf,
  DelphiDoom.Q3Render.Texture.Types, DelphiDoom.Q3Render.Backend.Gl.Api, DelphiDoom.Tests.Q3Render.GlApiFake;

type
  [TestFixture]
  [Category('Q3Render')]
  TTestQ3RenderRestart = class
  strict private
    const
      IMAGE_NAME = 'textures/test/wall';
    var
      FFiles: IGameFileSystem;
      FApi: TQ3FakeGlApi;
      FApiKeeper: IQ3GlApi;
      FStartup: TQ3RenderStartup;
      FReads: Integer;
    function CreateRenderer: IQ3HostRenderer;
    procedure DrawWall(const ARenderer: IQ3HostRenderer; AHandle: Integer);
    function Uploads: TArray<string>;
    function LastBoundTexture: Integer;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRifareLeTabelleSulloStessoOggetto;
    [Test]
    procedure DovrebbeRileggerePicmipEGammaAlRiavvio;
    [Test]
    procedure UnRiavvioSenzaCambiDovrebbeDareLoStessoDiUnRendererNuovo;
    [Test]
    procedure DovrebbeCancellareLeTextureSenzaRidareINumeri;
    [Test]
    procedure SenzaCreatoreDiTabelleDovrebbeTenereLeTabelle;
  end;

implementation

uses
  System.Classes, DelphiDoom.Wad.Fs.Types, DelphiDoom.Wad.Fs.Factory, DelphiDoom.Q3Host.ClientRecordingRenderer,
  DelphiDoom.Q3Render.Intf, DelphiDoom.Q3Render.Factory, DelphiDoom.Q3Render.Host.Adapter,
  DelphiDoom.Q3Render.Backend.Gl.DispatchSink, DelphiDoom.Tests.Wad.MemoryDisk;

function Tga(AWidth, AHeight: Integer; ARed, AGreen, ABlue: Byte): TBytes;
var
  LIndex: Integer;
begin
  SetLength(Result, 18 + AWidth * AHeight * 3);
  FillChar(Result[0], 18, 0);
  Result[2] := 2;
  Result[12] := AWidth and $FF;
  Result[14] := AHeight and $FF;
  Result[16] := 24;
  for LIndex := 0 to AWidth * AHeight - 1 do
  begin
    Result[18 + LIndex * 3] := ABlue;
    Result[19 + LIndex * 3] := AGreen;
    Result[20 + LIndex * 3] := ARed;
  end;
end;

procedure TTestQ3RenderRestart.Setup;
var
  LDisk: TMemoryGameDisk;
  LSettings: TGameFsSettings;
begin
  LDisk := TMemoryGameDisk.Create;
  LDisk.AddFile('c:\q3\baseq3\' + IMAGE_NAME + '.tga', Tga(16, 16, 64, 128, 200));
  LSettings := Default(TGameFsSettings);
  LSettings.BasePath := 'c:\q3';
  LSettings.GameBase := 'baseq3';
  LSettings.PakExtension := '.pk3';
  FFiles := TGameFileSystemFactory.CreateWithDisk(LDisk, LSettings);
  FFiles.Startup;
  FApi := TQ3FakeGlApi.Create;
  FApiKeeper := FApi;
  // a window: no overbright, the gamma in the texels
  FStartup := TQ3RenderStartup.Defaults;
  FStartup.ColorMappings := TQ3ColorMappingsInput.Windowed(1, 1);
  FReads := 0;
end;

procedure TTestQ3RenderRestart.TearDown;
begin
  FFiles := nil;
  FApiKeeper := nil;
end;

function TTestQ3RenderRestart.CreateRenderer: IQ3HostRenderer;
begin
  Result := TQ3RenderFactory.CreateRestartingHostRenderer(TQ3RecordingRenderer.Create, FFiles,
    TQ3RenderFactory.CreateGlCallCounter,
    function: TQ3RenderStartup
    begin
      Inc(FReads);
      Result := FStartup;
    end, nil,
    function: Integer
    begin
      Result := 1000;
    end, TQ3GlDispatchSink.Create(FApi), FApi);
end;

procedure TTestQ3RenderRestart.DrawWall(const ARenderer: IQ3HostRenderer; AHandle: Integer);
var
  LFrames: IQ3RenderFrames;
begin
  LFrames := ARenderer as IQ3RenderFrames;
  LFrames.BeginFrame;
  ARenderer.DrawStretchPic(0, 0, 64, 64, 0, 0, 1, 1, AHandle);
  LFrames.EndFrame('wall');
end;

function TTestQ3RenderRestart.Uploads: TArray<string>;
var
  LLine: string;
begin
  Result := nil;
  for LLine in FApi.Lines do
    if LLine.StartsWith('TexImage2D 0 ') then
      Result := Result + [LLine];
end;

function TTestQ3RenderRestart.LastBoundTexture: Integer;
var
  LLine: string;
  LParts: TArray<string>;
begin
  Result := 0;
  for LLine in FApi.Lines do
    if LLine.StartsWith('BindTexture ') then
    begin
      LParts := LLine.Split([' ']);
      Result := StrToInt(LParts[High(LParts)]);
    end;
end;

procedure TTestQ3RenderRestart.DovrebbeRifareLeTabelleSulloStessoOggetto;
var
  LRenderer: IQ3HostRenderer;
  LAdapter: TQ3HostRendererAdapter;
  LRestart: IQ3RenderRestart;
  LOld: IQ3RenderSystem;
  LHandle, LEntry: Integer;
begin
  LRenderer := CreateRenderer;
  LAdapter := LRenderer as TQ3HostRendererAdapter;
  Assert.IsTrue(Supports(LRenderer, IQ3RenderRestart, LRestart));
  Assert.AreEqual(1, FReads, 'R_Register alla creazione');
  LHandle := LRenderer.RegisterShader(IMAGE_NAME);
  LEntry := LAdapter.HostShaderEntry(LHandle);
  Assert.IsTrue(LEntry > 0);
  LOld := LAdapter.System;
  Assert.AreEqual(1, LOld.Shaders.RegisteredCount);

  LRestart.Shutdown;
  LRestart.Startup;

  Assert.AreEqual(2, FReads, 'R_Register di nuovo al riavvio');
  Assert.AreEqual(1, LRestart.StartupCount);
  Assert.IsTrue(LAdapter.System <> LOld, 'tabelle nuove');
  Assert.AreEqual(0, LAdapter.System.Shaders.RegisteredCount);
  Assert.AreEqual(0, LAdapter.System.Images.LoadedCount);
  Assert.AreEqual(0, LAdapter.HostShaderEntry(LHandle), 'un handle di prima non vale piu''');
  Assert.AreEqual(1, LAdapter.Renderer.RestartCount, 'lo stesso renderer, ripartito');
  // the module registers again: the recorder gives the same handle, the new table the same entry
  Assert.AreEqual(LHandle, LRenderer.RegisterShader(IMAGE_NAME));
  Assert.AreEqual(LEntry, LAdapter.HostShaderEntry(LHandle));
end;

procedure TTestQ3RenderRestart.DovrebbeRileggerePicmipEGammaAlRiavvio;
var
  LRenderer: IQ3HostRenderer;
  LRestart: IQ3RenderRestart;
  LHandle: Integer;
  LBefore, LAfter: TArray<string>;
begin
  LRenderer := CreateRenderer;
  LRestart := LRenderer as IQ3RenderRestart;
  LHandle := LRenderer.RegisterShader(IMAGE_NAME);
  DrawWall(LRenderer, LHandle);
  LBefore := Uploads;
  Assert.AreEqual<Integer>(1, Length(LBefore), FApi.Lines.Text);
  // r_picmip 1: 16 x 16 is uploaded as 8 x 8; the colour as it is (gamma 1)
  Assert.IsTrue(LBefore[0].Contains(' 8x8 '), LBefore[0]);
  Assert.IsTrue(LBefore[0].EndsWith('FFC88040'), LBefore[0]);

  // the cvars change: nothing happens until the restart
  FStartup.PicMip := 0;
  FStartup.ColorMappings.Gamma := 2;
  FApi.Lines.Clear;
  DrawWall(LRenderer, LHandle);
  Assert.AreEqual<Integer>(0, Length(Uploads), 'la texture c''e'' gia''');

  LRestart.Shutdown;
  LRestart.Startup;
  LHandle := LRenderer.RegisterShader(IMAGE_NAME);
  FApi.Lines.Clear;
  DrawWall(LRenderer, LHandle);
  LAfter := Uploads;
  Assert.AreEqual<Integer>(1, Length(LAfter), FApi.Lines.Text);
  Assert.IsTrue(LAfter[0].Contains(' 16x16 '), 'r_picmip 0: ' + LAfter[0]);
  // gamma 2: 64 -> 128, 128 -> 181, 200 -> 226 (255 * sqrt(c / 255) + 0.5)
  Assert.IsTrue(LAfter[0].EndsWith('FFE2B580'), 'r_gamma 2: ' + LAfter[0]);
end;

procedure TTestQ3RenderRestart.UnRiavvioSenzaCambiDovrebbeDareLoStessoDiUnRendererNuovo;
var
  LRenderer, LFresh: IQ3HostRenderer;
  LRestart: IQ3RenderRestart;
  LHandle, LEntry: Integer;
  LRestarted, LNew: TArray<string>;
  LAdapter, LFreshAdapter: TQ3HostRendererAdapter;
begin
  LRenderer := CreateRenderer;
  LAdapter := LRenderer as TQ3HostRendererAdapter;
  LRestart := LRenderer as IQ3RenderRestart;
  LRenderer.RegisterShader('textures/test/missing');
  DrawWall(LRenderer, LRenderer.RegisterShader(IMAGE_NAME));
  LRestart.Shutdown;
  LRestart.Startup;
  FApi.Lines.Clear;
  LHandle := LRenderer.RegisterShader(IMAGE_NAME);
  LEntry := LAdapter.HostShaderEntry(LHandle);
  DrawWall(LRenderer, LHandle);
  LRestarted := Uploads;

  LFresh := CreateRenderer;
  LFreshAdapter := LFresh as TQ3HostRendererAdapter;
  FApi.Lines.Clear;
  LHandle := LFresh.RegisterShader(IMAGE_NAME);
  DrawWall(LFresh, LHandle);
  LNew := Uploads;

  Assert.AreEqual(LFreshAdapter.HostShaderEntry(LHandle), LEntry, 'la stessa voce della tabella');
  Assert.AreEqual(LFreshAdapter.System.Shaders.RegisteredCount, LAdapter.System.Shaders.RegisteredCount);
  Assert.AreEqual(LFreshAdapter.System.Images.LoadedCount, LAdapter.System.Images.LoadedCount);
  // the external shaders of R_InitShaders are defective here (no script) in both; the one of before is forgotten
  Assert.AreEqual<Integer>(Length(LFreshAdapter.System.Shaders.DefectiveNames),
    Length(LAdapter.System.Shaders.DefectiveNames), 'la shader difettosa di prima e'' dimenticata');
  Assert.AreEqual<Integer>(Length(LNew), Length(LRestarted));
  // the same image with the same levels; only the texture number may differ
  Assert.AreEqual(string.Join('|', LNew), string.Join('|', LRestarted));
end;

procedure TTestQ3RenderRestart.DovrebbeCancellareLeTextureSenzaRidareINumeri;
var
  LRenderer: IQ3HostRenderer;
  LRestart: IQ3RenderRestart;
  LHandle, LBefore, LMade: Integer;
begin
  LRenderer := CreateRenderer;
  LRestart := LRenderer as IQ3RenderRestart;
  LHandle := LRenderer.RegisterShader(IMAGE_NAME);
  DrawWall(LRenderer, LHandle);
  LBefore := LastBoundTexture;
  Assert.IsTrue(LBefore > 0, FApi.Lines.Text);
  LMade := Length(Uploads);
  FApi.Lines.Clear;
  LRestart.Shutdown;
  // R_DeleteTextures: every texture that was made
  Assert.AreEqual(LMade, FApi.Count('DeleteTexture'), FApi.Lines.Text);
  Assert.AreEqual(1, FApi.Count('DeleteTexture ' + IntToStr(LBefore)), FApi.Lines.Text);
  LRestart.Startup;
  LHandle := LRenderer.RegisterShader(IMAGE_NAME);
  FApi.Lines.Clear;
  DrawWall(LRenderer, LHandle);
  Assert.IsTrue(LastBoundTexture > LBefore, 'un numero nuovo: ' + IntToStr(LastBoundTexture));
end;

procedure TTestQ3RenderRestart.SenzaCreatoreDiTabelleDovrebbeTenereLeTabelle;
var
  LSystem: IQ3RenderSystem;
  LRenderer: IQ3HostRenderer;
  LAdapter: TQ3HostRendererAdapter;
  LHandle: Integer;
begin
  LSystem := TQ3RenderFactory.CreateSystem(FFiles);
  LRenderer := TQ3RenderFactory.CreateHostRenderer(TQ3RecordingRenderer.Create, LSystem);
  LAdapter := LRenderer as TQ3HostRendererAdapter;
  LHandle := LRenderer.RegisterShader(IMAGE_NAME);
  (LRenderer as IQ3RenderRestart).Shutdown;
  (LRenderer as IQ3RenderRestart).Startup;
  Assert.AreEqual(0, (LRenderer as IQ3RenderRestart).StartupCount);
  Assert.IsTrue(LAdapter.System = LSystem, 'le tabelle restano');
  Assert.AreEqual(1, LSystem.Shaders.RegisteredCount);
  Assert.AreEqual(LHandle, LRenderer.RegisterShader(IMAGE_NAME));
end;

end.
