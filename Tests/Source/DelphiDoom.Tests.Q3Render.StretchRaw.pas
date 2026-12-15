{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III renderer library - RE_StretchRaw         }
{                                                                              }
{  The frame of a cinematic through the whole renderer: the command keeps its  }
{  place among the 2D calls, the scratch texture of the client is filled by    }
{  the store and bound, the quad has the half texel coordinates of             }
{  tr_backend.c. No OpenArena, no context                                      }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Q3Render.StretchRaw;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Q3Render')]
  TTestQ3StretchRaw = class
  public
    [Test]
    procedure DovrebbeCaricareLImmagineELegareLaTextureDelClient;
    [Test]
    procedure DovrebbeDisegnareIlQuadConMezzoTexelDiMargine;
    [Test]
    procedure DovrebbeRifiutareUnaMisuraCheNonEPotenzaDiDue;
    [Test]
    procedure DovrebbeRifiutareUnClientFuoriDaiSedici;
    [Test]
    procedure DovrebbeTenereUnNumeroDiTexturePerClient;
    [Test]
    procedure DovrebbeDareUnNumeroNuovoDopoIlCambioDiMondo;
    [Test]
    procedure DovrebbeDisegnareSenzaDepositoDiTexture;
  end;

implementation

uses
  System.SysUtils, System.Classes, System.Generics.Collections, DelphiDoom.OpenGl.Recorder.Intf,
  DelphiDoom.OpenGl.Recorder.CallRecorder, DelphiDoom.Q3Render.Types, DelphiDoom.Q3Render.Scene.Types,
  DelphiDoom.Q3Render.Intf, DelphiDoom.Q3Render.Shader.Table, DelphiDoom.Q3Render.Scene.FrontEnd,
  DelphiDoom.Q3Render.Frame.Renderer,
  DelphiDoom.Q3Render.Backend.Executor, DelphiDoom.Tests.Q3Render.Support, DelphiDoom.Q3Render.Texture.Intf,
  DelphiDoom.Q3Render.Texture.Types, DelphiDoom.Q3Render.World.Data, DelphiDoom.MapFile.Bsp.Types,
  DelphiDoom.MapFile.Bsp.RenderTypes;

type
  /// <summary>A store that keeps the raw uploads it is asked for</summary>
  TRawFakeTextures = class(TInterfacedObject, IQ3TextureStore, IQ3RawTextureUpload)
  strict private
    FUploads: TList<Integer>;
    FSizes: TList<string>;
    FFirstPixels: TList<Cardinal>;
    FDeletions: Integer;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Define(ATextureNumber: Integer; const AName: AnsiString; ALightmapIndex: Integer;
      const AParams: TQ3TextureParams);
    procedure SetWorld(const AWorld: IQ3RenderWorld);
    procedure DeleteAll;
    procedure UploadRaw(ATextureNumber, ACols, ARows: Integer; const APixels: TArray<Cardinal>);
    property Uploads: TList<Integer> read FUploads;
    property Sizes: TList<string> read FSizes;
    property FirstPixels: TList<Cardinal> read FFirstPixels;
    property Deletions: Integer read FDeletions;
  end;

  /// <summary>A renderer with no world and no script, its recorder writing into a stream</summary>
  TRawScene = class
  strict private
    FFiles: TMemoryFiles;
    FSystem: IQ3RenderSystem;
    FTable: IQ3ShaderTable;
    FStream: TMemoryStream;
    FRecorder: IGlCallRecorder;
    FRenderer: TQ3Renderer;
  public
    constructor Create(const ATextures: IQ3TextureStore);
    destructor Destroy; override;
    function Calls: string;
    property Renderer: TQ3Renderer read FRenderer;
  end;

constructor TRawFakeTextures.Create;
begin
  inherited Create;
  FUploads := TList<Integer>.Create;
  FSizes := TList<string>.Create;
  FFirstPixels := TList<Cardinal>.Create;
end;

destructor TRawFakeTextures.Destroy;
begin
  FFirstPixels.Free;
  FSizes.Free;
  FUploads.Free;
  inherited Destroy;
end;

procedure TRawFakeTextures.Define(ATextureNumber: Integer; const AName: AnsiString; ALightmapIndex: Integer;
  const AParams: TQ3TextureParams);
begin
end;

procedure TRawFakeTextures.SetWorld(const AWorld: IQ3RenderWorld);
begin
end;

procedure TRawFakeTextures.DeleteAll;
begin
  Inc(FDeletions);
end;

procedure TRawFakeTextures.UploadRaw(ATextureNumber, ACols, ARows: Integer; const APixels: TArray<Cardinal>);
begin
  FUploads.Add(ATextureNumber);
  FSizes.Add(Format('%dx%d', [ACols, ARows]));
  FFirstPixels.Add(APixels[0]);
end;

constructor TRawScene.Create(const ATextures: IQ3TextureStore);
var
  LTable: TQ3ShaderTable;
  LIdentity: TQ3HandleMapper;
begin
  inherited Create;
  FFiles := TMemoryFiles.Create;
  FSystem := TTestSupport.BuildSystem(FFiles as IQ3RenderFiles, []);
  LTable := TQ3ShaderTable.Create(FSystem.Shaders);
  FTable := LTable;
  LTable.RegisterExternalShaders;
  FStream := TMemoryStream.Create;
  FRecorder := TGlCallRecorder.Create(FStream);
  LIdentity :=
    function(AHandle: Integer): Integer
    begin
      Result := AHandle;
    end;
  FRenderer := TQ3Renderer.Create(FRecorder, FTable, FSystem.Models, LIdentity, LIdentity,
    TQ3RenderSettings.Defaults, 640, 480,
    function: Integer
    begin
      Result := 0;
    end, nil, ATextures);
end;

destructor TRawScene.Destroy;
begin
  FRenderer.Free;
  FStream.Free;
  inherited Destroy;
end;

function TRawScene.Calls: string;
var
  LBytes: TBytes;
begin
  SetLength(LBytes, FStream.Size);
  FStream.Position := 0;
  if FStream.Size > 0 then
    FStream.ReadBuffer(LBytes[0], FStream.Size);
  Result := TEncoding.ANSI.GetString(LBytes);
end;

// a float as the recording sink writes it
function Hex(AValue: Single): string;
begin
  Result := '#' + IntToHex(PCardinal(@AValue)^, 8);
end;

function MakeImage(ACols, ARows: Integer; AFirst: Cardinal): TArray<Cardinal>;
var
  LIndex: Integer;
begin
  SetLength(Result, ACols * ARows);
  for LIndex := 0 to High(Result) do
    Result[LIndex] := $FF000000 or Cardinal(LIndex);
  Result[0] := AFirst;
end;

{ TTestQ3StretchRaw }

procedure TTestQ3StretchRaw.DovrebbeCaricareLImmagineELegareLaTextureDelClient;
var
  LTextures: TRawFakeTextures;
  LKeeper: IQ3TextureStore;
  LScene: TRawScene;
begin
  LTextures := TRawFakeTextures.Create;
  LKeeper := LTextures;
  LScene := TRawScene.Create(LKeeper);
  try
    LScene.Renderer.BeginFrame;
    LScene.Renderer.StretchRaw(0, 0, 640, 480, 4, 2, MakeImage(4, 2, $FF332211), 0, True);
    LScene.Renderer.EndFrame('raw');
    Assert.AreEqual<Integer>(1, LTextures.Uploads.Count, 'one upload for one frame');
    Assert.AreEqual('4x2', LTextures.Sizes[0]);
    Assert.AreEqual<Cardinal>($FF332211, LTextures.FirstPixels[0], 'the pixels go to the store as they are');
    Assert.IsTrue(LScene.Calls.Contains(Format('glBindTexture($0DE1,%d)', [LTextures.Uploads[0]])),
      'the scratch texture is bound after the upload: ' + LScene.Calls);
    Assert.AreEqual(1, LScene.Renderer.Backend.Stats.RawImages);
  finally
    LScene.Free;
  end;
end;

procedure TTestQ3StretchRaw.DovrebbeDisegnareIlQuadConMezzoTexelDiMargine;
var
  LScene: TRawScene;
  LCalls: string;
  LBegin, LEnd: Integer;
begin
  LScene := TRawScene.Create(nil);
  try
    LScene.Renderer.BeginFrame;
    LScene.Renderer.StretchRaw(10, 20, 300, 200, 4, 8, MakeImage(4, 8, 0), 0, True);
    LScene.Renderer.EndFrame('raw');
    LCalls := LScene.Calls;
    LBegin := LCalls.IndexOf('glBegin($0007)');
    LEnd := LCalls.IndexOf('glEnd()', LBegin);
    Assert.IsTrue((LBegin >= 0) and (LEnd > LBegin), 'one quad in immediate mode: ' + LCalls);
    Assert.IsTrue(LCalls.IndexOf('glOrtho') < LBegin, 'RB_SetGL2D before the quad');
    // the colour of the identity light: 0.5 with one overbright bit
    Assert.IsTrue(LCalls.Contains('glColor3f(' + Hex(0.5) + ',' + Hex(0.5) + ',' + Hex(0.5) + ')'), LCalls);
    // 0.5 / 4 = 0.125, (4 - 0.5) / 4 = 0.875, 0.5 / 8 = 0.0625, (8 - 0.5) / 8 = 0.9375; corners clockwise
    LCalls := LCalls.Substring(LBegin, LEnd - LBegin);
    Assert.IsTrue(LCalls.Contains('glTexCoord2fv(' + Hex(0.125) + ',' + Hex(0.0625) + ')'), LCalls);
    Assert.IsTrue(LCalls.Contains('glVertex3f(' + Hex(10) + ',' + Hex(20) + ',' + Hex(0) + ')'), 'x, y');
    Assert.IsTrue(LCalls.Contains('glTexCoord2fv(' + Hex(0.875) + ',' + Hex(0.0625) + ')'), LCalls);
    Assert.IsTrue(LCalls.Contains('glTexCoord2fv(' + Hex(0.875) + ',' + Hex(0.9375) + ')'), LCalls);
    Assert.IsTrue(LCalls.Contains('glTexCoord2fv(' + Hex(0.125) + ',' + Hex(0.9375) + ')'), LCalls);
    Assert.IsTrue(LCalls.Contains('glVertex3f(' + Hex(310) + ',' + Hex(220) + ',' + Hex(0) + ')'), 'x + w, y + h');
    Assert.IsTrue(LCalls.Contains('glVertex3f(' + Hex(10) + ',' + Hex(220) + ',' + Hex(0) + ')'), 'x, y + h');
  finally
    LScene.Free;
  end;
end;

procedure TTestQ3StretchRaw.DovrebbeRifiutareUnaMisuraCheNonEPotenzaDiDue;
var
  LScene: TRawScene;
begin
  LScene := TRawScene.Create(nil);
  try
    LScene.Renderer.BeginFrame;
    Assert.WillRaise(
      procedure
      begin
        LScene.Renderer.StretchRaw(0, 0, 640, 480, 6, 4, MakeImage(6, 4, 0), 0, True);
      end, DelphiDoom.Q3Render.Types.EQ3RenderException);
    Assert.WillRaise(
      procedure
      begin
        LScene.Renderer.StretchRaw(0, 0, 640, 480, 4, 4, MakeImage(2, 2, 0), 0, True);
      end, DelphiDoom.Q3Render.Types.EQ3RenderException, 'fewer pixels than the size says');
    LScene.Renderer.AbortFrame;
  finally
    LScene.Free;
  end;
end;

procedure TTestQ3StretchRaw.DovrebbeRifiutareUnClientFuoriDaiSedici;
var
  LScene: TRawScene;
begin
  LScene := TRawScene.Create(nil);
  try
    LScene.Renderer.BeginFrame;
    Assert.WillRaise(
      procedure
      begin
        LScene.Renderer.StretchRaw(0, 0, 640, 480, 4, 4, MakeImage(4, 4, 0), 16, True);
      end, DelphiDoom.Q3Render.Types.EQ3RenderException);
    LScene.Renderer.AbortFrame;
  finally
    LScene.Free;
  end;
end;

procedure TTestQ3StretchRaw.DovrebbeTenereUnNumeroDiTexturePerClient;
var
  LTextures: TRawFakeTextures;
  LKeeper: IQ3TextureStore;
  LScene: TRawScene;
begin
  LTextures := TRawFakeTextures.Create;
  LKeeper := LTextures;
  LScene := TRawScene.Create(LKeeper);
  try
    LScene.Renderer.BeginFrame;
    LScene.Renderer.StretchRaw(0, 0, 320, 240, 4, 4, MakeImage(4, 4, 1), 0, True);
    LScene.Renderer.StretchRaw(320, 0, 320, 240, 4, 4, MakeImage(4, 4, 2), 3, True);
    LScene.Renderer.EndFrame('one');
    LScene.Renderer.BeginFrame;
    LScene.Renderer.StretchRaw(0, 0, 320, 240, 4, 4, MakeImage(4, 4, 3), 0, True);
    LScene.Renderer.EndFrame('two');
    Assert.AreEqual<Integer>(3, LTextures.Uploads.Count);
    Assert.AreNotEqual(LTextures.Uploads[0], LTextures.Uploads[1], 'two clients, two textures');
    Assert.AreEqual(LTextures.Uploads[0], LTextures.Uploads[2], 'the same client keeps its texture');
    // the same frame again (not dirty): drawn from the texture as it is; another size is sent whatever dirty says
    LScene.Renderer.BeginFrame;
    LScene.Renderer.StretchRaw(0, 0, 320, 240, 4, 4, MakeImage(4, 4, 3), 0, False);
    LScene.Renderer.EndFrame('three');
    Assert.AreEqual<Integer>(3, LTextures.Uploads.Count);
    LScene.Renderer.BeginFrame;
    LScene.Renderer.StretchRaw(0, 0, 320, 240, 8, 4, MakeImage(8, 4, 4), 0, False);
    LScene.Renderer.EndFrame('four');
    Assert.AreEqual<Integer>(4, LTextures.Uploads.Count);
    Assert.AreEqual('8x4', LTextures.Sizes[3]);
  finally
    LScene.Free;
  end;
end;

procedure TTestQ3StretchRaw.DovrebbeDareUnNumeroNuovoDopoIlCambioDiMondo;
var
  LTextures: TRawFakeTextures;
  LKeeper: IQ3TextureStore;
  LScene: TRawScene;

  function EmptyWorld: IQ3RenderWorld;
  begin
    Result := TQ3RenderWorld.Create(nil, Default(TBspRenderTree), Default(TBspVisibility), Default(TBspLightGrid),
      nil, nil, nil, nil, 0, 0, 0, nil, nil, nil, nil, 1);
  end;

begin
  LTextures := TRawFakeTextures.Create;
  LKeeper := LTextures;
  LScene := TRawScene.Create(LKeeper);
  try
    LScene.Renderer.Backend.SetWorld(EmptyWorld);
    LScene.Renderer.BeginFrame;
    LScene.Renderer.StretchRaw(0, 0, 320, 240, 4, 4, MakeImage(4, 4, 1), 0, True);
    LScene.Renderer.EndFrame('one');
    // another world: R_DeleteTextures
    LScene.Renderer.Backend.SetWorld(EmptyWorld);
    Assert.AreEqual(1, LTextures.Deletions);
    LScene.Renderer.BeginFrame;
    LScene.Renderer.StretchRaw(0, 0, 320, 240, 4, 4, MakeImage(4, 4, 2), 0, True);
    LScene.Renderer.EndFrame('two');
    Assert.AreEqual<Integer>(2, LTextures.Uploads.Count);
    Assert.IsTrue(LTextures.Uploads[1] > LTextures.Uploads[0], 'a number is never given again');
  finally
    LScene.Free;
  end;
end;

procedure TTestQ3StretchRaw.DovrebbeDisegnareSenzaDepositoDiTexture;
var
  LScene: TRawScene;
begin
  LScene := TRawScene.Create(nil);
  try
    LScene.Renderer.BeginFrame;
    LScene.Renderer.StretchRaw(0, 0, 640, 480, 2, 2, MakeImage(2, 2, 0), 0, False);
    LScene.Renderer.EndFrame('raw');
    Assert.IsTrue(LScene.Calls.Contains('glEnd'), 'the quad is drawn even with no texture made');
  finally
    LScene.Free;
  end;
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3StretchRaw);

end.
