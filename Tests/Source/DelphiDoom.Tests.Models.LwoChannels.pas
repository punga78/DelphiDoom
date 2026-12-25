{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the 3D models library - the channels of the LightWave  }
{  surfaces, the envelopes and the clips                                       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Models.LwoChannels;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  System.Classes,
  DUnitX.TestFramework,
  DelphiDoom.Models.Static.Lwo.Types,
  DelphiDoom.Models.Static.Lwo.Channel.Types;

type
  /// <summary>
  ///   channels.lwo and channels.lwob (Tools\Verifica\251\Make-LwoSamples.ps1) read by TLwoReader
  ///   against lwo_channels.golden.txt, the dump of the real Model_lwo.cpp of Doom 3
  ///   (Tools\Verifica\251\Build-Harness-Lwo.ps1)
  /// </summary>
  [TestFixture]
  [Category('Models')]
  TTestLwoChannels = class
  strict private
    FLines: TStringList;
    procedure Dump(const AObject: TLwoObject);
    procedure DumpEnvelope(AIndex: Integer; const AEnvelope: TLwoEnvelope);
    procedure DumpClip(AIndex: Integer; const AClip: TLwoClip);
    procedure DumpSurface(AIndex: Integer; const ASurface: TLwoSurface);
    procedure DumpParam(const AName: string; const AParam: TLwoTParam);
    procedure DumpTextures(const AChannel: string; const ATextures: TArray<TLwoTexture>);
    procedure DumpPlugins(const AKind: string; const APlugins: TArray<TLwoPlugin>);
    function ReadFails(const AType, AChunkId: AnsiString; const AData: TBytes): string;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [TestCase('LWO2', 'channels.lwo')]
    [TestCase('LWOB', 'channels.lwob')]
    procedure DovrebbeLeggereICanaliComeIlCpp(const AFile: string);
    [Test]
    procedure DovrebbeRifiutareUnoSpanSenzaChiave;
    [Test]
    procedure DovrebbeRifiutareUnSottoChunkDiTramaPrimaDellaTrama;
    [Test]
    procedure DovrebbeRifiutareIDatiDiUnoShaderCheNonCe;
    [Test]
    procedure DovrebbeRifiutareUnaClipTroncata;
  end;

implementation

uses
  DelphiDoom.Models.Static.Types,
  DelphiDoom.Models.Static.Lwo.Reader,
  DelphiDoom.Tests.Models.StaticBuilders;

function Hex(AValue: Single): string;
var
  LBits: Cardinal absolute AValue;
begin
  Result := '#' + IntToHex(LBits, 8);
end;

function Quoted(const AText: AnsiString): string;
begin
  Result := '"' + string(AText) + '"';
end;

function Bytes(const AData: TArray<Byte>): string;
var
  LByte: Byte;
begin
  Result := 'x';
  for LByte in AData do
    Result := Result + IntToHex(LByte, 2);
end;

function EParam(const AParam: TLwoEParam): string;
begin
  Result := Hex(AParam.Value) + '@' + IntToStr(AParam.Envelope);
end;

function VParam(const AParam: TLwoVParam): string;
begin
  Result := Format('%s,%s,%s@%d', [Hex(AParam.Value[0]), Hex(AParam.Value[1]), Hex(AParam.Value[2]),
    AParam.Envelope]);
end;

{ TTestLwoChannels }

procedure TTestLwoChannels.Setup;
begin
  FLines := TStringList.Create;
end;

procedure TTestLwoChannels.TearDown;
begin
  FreeAndNil(FLines);
end;

procedure TTestLwoChannels.DumpPlugins(const AKind: string; const APlugins: TArray<TLwoPlugin>);
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(APlugins) do
    FLines.Add(Format('%s %d %s %s %d %s', [AKind, LIndex, Quoted(APlugins[LIndex].Ord),
      Quoted(APlugins[LIndex].Name), APlugins[LIndex].Flags, Bytes(APlugins[LIndex].Data)]));
end;

procedure TTestLwoChannels.DumpEnvelope(AIndex: Integer; const AEnvelope: TLwoEnvelope);
var
  LKey: TLwoKey;
begin
  FLines.Add(Format('env %d index %d type %d name %s behavior %d %d', [AIndex, AEnvelope.Index, AEnvelope.Kind,
    Quoted(AEnvelope.Name), AEnvelope.Behavior[0], AEnvelope.Behavior[1]]));
  for LKey in AEnvelope.Keys do
    FLines.Add(Format('key %s %s %s tcb %s %s %s param %s %s %s %s', [Hex(LKey.Value), Hex(LKey.Time),
      IntToHex(LKey.Shape, 8), Hex(LKey.Tension), Hex(LKey.Continuity), Hex(LKey.Bias), Hex(LKey.Param[0]),
      Hex(LKey.Param[1]), Hex(LKey.Param[2]), Hex(LKey.Param[3])]));
  DumpPlugins('cfilter', AEnvelope.Filters);
end;

procedure TTestLwoChannels.DumpClip(AIndex: Integer; const AClip: TLwoClip);
begin
  FLines.Add(Format('clip %d index %d type %s %s %s %s %s %d %d %d %d %d %d %d %d', [AIndex, AClip.Index,
    IntToHex(AClip.Kind, 8), Quoted(AClip.Name), Quoted(AClip.Suffix), Quoted(AClip.Server), Bytes(AClip.Data),
    AClip.Digits, AClip.Flags, AClip.Offset, AClip.Start, AClip.Stop, AClip.CrossIndex, AClip.Low, AClip.High]));
  FLines.Add(Format('time %s %s %s cont %s brit %s satr %s hue %s gamm %s neg %d', [Hex(AClip.StartTime),
    Hex(AClip.Duration), Hex(AClip.FrameRate), EParam(AClip.Contrast), EParam(AClip.Brightness),
    EParam(AClip.Saturation), EParam(AClip.Hue), EParam(AClip.Gamma), AClip.Negative]));
  DumpPlugins('ifilter', AClip.ImageFilters);
  DumpPlugins('pfilter', AClip.PixelFilters);
end;

procedure TTestLwoChannels.DumpTextures(const AChannel: string; const ATextures: TArray<TLwoTexture>);
var
  LIndex, LKey: Integer;
  LTexture: TLwoTexture;
  LMap: TLwoTMap;
  LImage: TLwoImageMap;
  LGradient: TLwoGradient;
begin
  for LIndex := 0 to High(ATextures) do
  begin
    LTexture := ATextures[LIndex];
    LMap := LTexture.Map;
    FLines.Add(Format('tex %s %d %s %s %s opac %s %d en %d neg %d axis %d', [AChannel, LIndex, Quoted(LTexture.Ord),
      IntToHex(LTexture.Kind, 8), IntToHex(LTexture.Channel, 8), EParam(LTexture.Opacity), LTexture.OpacityType,
      LTexture.Enabled, LTexture.Negative, LTexture.Axis]));
    FLines.Add(Format('map size %s center %s rotate %s fall %d %s ref %s coord %d', [VParam(LMap.Size),
      VParam(LMap.Center), VParam(LMap.Rotate), LMap.FallType, VParam(LMap.Falloff), Quoted(LMap.RefObject),
      LMap.CoordSys]));
    case LTexture.Kind of
      $494D4150:
        begin
          LImage := LTexture.ImageMap;
          FLines.Add(Format('imap clip %d proj %d vmap %s axis %d wrap %d %d %s %s aa %s %d pb %d stck %s amp %s',
            [LImage.Clip, LImage.Projection, Quoted(LImage.VMapName), LImage.Axis, LImage.WrapWidthType,
            LImage.WrapHeightType, EParam(LImage.WrapWidth), EParam(LImage.WrapHeight),
            Hex(LImage.AntialiasStrength), LImage.AntialiasFlags, LImage.PixelBlend, EParam(LImage.Stack),
            EParam(LImage.Amplitude)]));
        end;
      $50524F43:
        FLines.Add(Format('proc axis %d value %s %s %s name %s data %s', [LTexture.Procedural.Axis,
          Hex(LTexture.Procedural.Value[0]), Hex(LTexture.Procedural.Value[1]), Hex(LTexture.Procedural.Value[2]),
          Quoted(LTexture.Procedural.Name), Bytes(LTexture.Procedural.Data)]));
      $47524144:
        begin
          LGradient := LTexture.Gradient;
          FLines.Add(Format('grad %s %s %s %s %d', [Quoted(LGradient.ParamName), Quoted(LGradient.ItemName),
            Hex(LGradient.Start), Hex(LGradient.Stop), LGradient.RepeatMode]));
          for LKey := 0 to High(LGradient.Keys) do
            FLines.Add(Format('gkey %d %s %s %s %s %s', [LKey, Hex(LGradient.Keys[LKey].Value),
              Hex(LGradient.Keys[LKey].Rgba[0]), Hex(LGradient.Keys[LKey].Rgba[1]),
              Hex(LGradient.Keys[LKey].Rgba[2]), Hex(LGradient.Keys[LKey].Rgba[3])]));
          for LKey := 0 to High(LGradient.Interpolation) do
            FLines.Add(Format('ikey %d %d', [LKey, LGradient.Interpolation[LKey]]));
        end;
    end;
  end;
end;

procedure TTestLwoChannels.DumpParam(const AName: string; const AParam: TLwoTParam);
begin
  FLines.Add(Format('%s %s@%d', [AName, Hex(AParam.Value), AParam.Envelope]));
  DumpTextures(AName, AParam.Textures);
end;

procedure TTestLwoChannels.DumpSurface(AIndex: Integer; const ASurface: TLwoSurface);
var
  LChannels: TLwoSurfaceChannels;
begin
  LChannels := ASurface.Channels;
  FLines.Add(Format('surf %d %s source %s color %s %s %s@%d smooth %s', [AIndex, Quoted(ASurface.Name),
    Quoted(LChannels.SourceName), Hex(ASurface.Red), Hex(ASurface.Green), Hex(ASurface.Blue),
    LChannels.ColorEnvelope, Hex(ASurface.Smooth)]));
  DumpTextures('color', LChannels.ColorTextures);
  DumpParam('lumi', LChannels.Luminosity);
  DumpParam('diff', LChannels.Diffuse);
  DumpParam('spec', LChannels.Specularity);
  DumpParam('glos', LChannels.Glossiness);
  DumpParam('refl', LChannels.Reflection.Value);
  FLines.Add(Format('reflmap %d %d %s', [LChannels.Reflection.Options, LChannels.Reflection.Clip,
    Hex(LChannels.Reflection.SeamAngle)]));
  DumpParam('tran', LChannels.Transparency.Value);
  FLines.Add(Format('tranmap %d %d %s', [LChannels.Transparency.Options, LChannels.Transparency.Clip,
    Hex(LChannels.Transparency.SeamAngle)]));
  DumpParam('eta', LChannels.Eta);
  DumpParam('trnl', LChannels.Translucency);
  DumpParam('bump', LChannels.Bump);
  FLines.Add(Format('side %d alpha %s %d clrh %s clrf %s adtr %s shrp %s glow %s line %d %d %s',
    [LChannels.SideFlags, Hex(LChannels.Alpha), LChannels.AlphaMode, EParam(LChannels.ColorHilite),
    EParam(LChannels.ColorFilter), EParam(LChannels.AdditiveTransparency), EParam(LChannels.DiffuseSharpness),
    EParam(LChannels.Glow), LChannels.Line.Enabled, LChannels.Line.Flags, EParam(LChannels.Line.Size)]));
  DumpPlugins('shader', LChannels.Shaders);
end;

procedure TTestLwoChannels.Dump(const AObject: TLwoObject);
var
  LIndex: Integer;
begin
  for LIndex := 0 to High(AObject.Envelopes) do
    DumpEnvelope(LIndex, AObject.Envelopes[LIndex]);
  for LIndex := 0 to High(AObject.Clips) do
    DumpClip(LIndex, AObject.Clips[LIndex]);
  for LIndex := 0 to High(AObject.Surfaces) do
    DumpSurface(LIndex, AObject.Surfaces[LIndex]);
end;

procedure TTestLwoChannels.DovrebbeLeggereICanaliComeIlCpp(const AFile: string);
var
  LGolden: TStringList;
  LReader: TLwoReader;
  LStart, LIndex: Integer;
begin
  LReader := TLwoReader.Create;
  try
    Dump(LReader.Read(StaticDataFile(AFile)));
  finally
    LReader.Free;
  end;
  LGolden := TStringList.Create;
  try
    LGolden.Text := TEncoding.ASCII.GetString(StaticDataFile('lwo_channels.golden.txt'));
    LStart := LGolden.IndexOf('file ' + AFile) + 1;
    Assert.IsTrue(LStart > 0, AFile + ' is not in the golden file');
    LIndex := 0;
    while (LStart + LIndex < LGolden.Count) and not LGolden[LStart + LIndex].StartsWith('file ') do
    begin
      Assert.IsTrue(LIndex < FLines.Count, 'missing: ' + LGolden[LStart + LIndex]);
      Assert.AreEqual(LGolden[LStart + LIndex], FLines[LIndex], False, Format('line %d', [LIndex]));
      Inc(LIndex);
    end;
    Assert.AreEqual(LIndex, FLines.Count);
  finally
    LGolden.Free;
  end;
end;

/// <summary>Reads a form with one chunk and returns the message of the error</summary>
function TTestLwoChannels.ReadFails(const AType, AChunkId: AnsiString; const AData: TBytes): string;

  function BigEndian(AValue: Integer): TBytes;
  begin
    Result := TBytes.Create(Byte(AValue shr 24), Byte(AValue shr 16), Byte(AValue shr 8), Byte(AValue));
  end;

var
  LReader: TLwoReader;
  LBytes: TBytes;
begin
  Result := '';
  LBytes := BytesOf(RawByteString('FORM')) + BigEndian(Length(AData) + 12) + BytesOf(RawByteString(AType)) +
    BytesOf(RawByteString(AChunkId)) + BigEndian(Length(AData)) + AData;
  LReader := TLwoReader.Create;
  try
    try
      LReader.Read(LBytes);
    except
      on E: EStaticModelException do
        Result := E.Message;
    end;
  finally
    LReader.Free;
  end;
end;

procedure TTestLwoChannels.DovrebbeRifiutareUnoSpanSenzaChiave;
var
  LData: TBytes;
begin
  // index 1, then SPAN with a LINE shape
  LData := TBytes.Create(0, 1) + BytesOf(RawByteString('SPAN')) + TBytes.Create(0, 4) +
    BytesOf(RawByteString('LINE'));
  Assert.Contains(ReadFails('LWO2', 'ENVL', LData), 'a span without a key');
end;

procedure TTestLwoChannels.DovrebbeRifiutareUnSottoChunkDiTramaPrimaDellaTrama;
var
  LData: TBytes;
begin
  // the surface "a", then TOPC
  LData := TBytes.Create(Ord('a'), 0) + BytesOf(RawByteString('TOPC')) + TBytes.Create(0, 4, 0, 0, 0, 0);
  Assert.Contains(ReadFails('LWOB', 'SURF', LData), 'before the texture');
end;

procedure TTestLwoChannels.DovrebbeRifiutareIDatiDiUnoShaderCheNonCe;
var
  LData: TBytes;
begin
  LData := TBytes.Create(Ord('a'), 0) + BytesOf(RawByteString('SDAT')) + TBytes.Create(0, 2, 1, 2);
  Assert.Contains(ReadFails('LWOB', 'SURF', LData), 'shader data before the shader');
end;

procedure TTestLwoChannels.DovrebbeRifiutareUnaClipTroncata;
var
  LData: TBytes;
begin
  // index 1, STIL of four bytes of which only two are there
  LData := TBytes.Create(0, 0, 0, 1) + BytesOf(RawByteString('STIL')) + TBytes.Create(0, 4, Ord('a'), 0);
  Assert.AreNotEqual('', ReadFails('LWO2', 'CLIP', LData));
end;

end.
