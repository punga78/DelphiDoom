{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - WAV e lump DMX                            }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.SoundConverter;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DelphiDoom.Mcp.SoundConverter.Intf;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpSoundConverter = class
  strict private
    FConverter: IMcpSoundConverter;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRidareLoStessoWavDaWavALumpAWav;
    [Test]
    procedure DovrebbeMescolareIDueCanaliInUno;
    [Test]
    procedure DovrebbeTenereLaFrequenzaDelFile;
    [Test]
    procedure DovrebbeRifiutareCioCheNonEUnSuono;
    [Test]
    procedure DovrebbeRifiutareDiEsportareCioCheNonEDmx;
  end;

implementation

uses
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Resource.Types,
  DelphiDoom.Mcp.DmxSound,
  DelphiDoom.Mcp.Factory,
  DelphiDoom.Tests.Mcp.ResourceData;

{ TTestMcpSoundConverter }

procedure TTestMcpSoundConverter.Setup;
begin
  FConverter := TMcpFactory.CreateSoundConverter;
end;

procedure TTestMcpSoundConverter.TearDown;
begin
  FConverter := nil;
end;

procedure TTestMcpSoundConverter.DovrebbeRidareLoStessoWavDaWavALumpAWav;
var
  LSamples: TArray<SmallInt>;
  LIndex: Integer;
  LWav: TBytes;
  LBack: TBytes;
begin
  // samples that 8 bit can hold: the low byte is 0
  SetLength(LSamples, 300);
  for LIndex := 0 to High(LSamples) do
    LSamples[LIndex] := SmallInt(((LIndex * 37) mod 256 - 128) * 256);
  LWav := TMcpTestResources.Wav16(LSamples, 1, 11025);
  LBack := FConverter.ExportToWav(FConverter.ImportToDmx(LWav).Lump).Wav;
  Assert.AreEqual(Integer(Length(LWav)), Integer(Length(LBack)));
  Assert.IsTrue(CompareMem(@LWav[0], @LBack[0], Length(LWav)), 'il WAV non e'' lo stesso');
end;

procedure TTestMcpSoundConverter.DovrebbeMescolareIDueCanaliInUno;
var
  LSound: TMcpImportedSound;
  LSamples: TBytes;
  LRate: Integer;
begin
  // left 0x4000, right -0x4000: the mean is silence (128); left and right 0x7F00: 255
  LSound := FConverter.ImportToDmx(TMcpTestResources.Wav16([$4000, -$4000, $7F00, $7F00], 2, 11025));
  Assert.AreEqual(2, LSound.SourceChannels);
  Assert.AreEqual(2, LSound.SampleCount);
  Assert.IsTrue(TMcpDmxSound.TryDecode(LSound.Lump, LSamples, LRate));
  Assert.AreEqual(128, Integer(LSamples[0]));
  Assert.AreEqual(255, Integer(LSamples[1]));
end;

procedure TTestMcpSoundConverter.DovrebbeTenereLaFrequenzaDelFile;
var
  LSound: TMcpImportedSound;
begin
  LSound := FConverter.ImportToDmx(TMcpTestResources.Wav16([0, 100, 200], 1, 22050));
  Assert.AreEqual(22050, LSound.SampleRate);
  Assert.AreEqual(22050, FConverter.ExportToWav(LSound.Lump).SampleRate);
end;

procedure TTestMcpSoundConverter.DovrebbeRifiutareCioCheNonEUnSuono;
begin
  Assert.WillRaise(
    procedure
    begin
      FConverter.ImportToDmx(TBytes.Create(1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12));
    end, EMcpToolException);
end;

procedure TTestMcpSoundConverter.DovrebbeRifiutareDiEsportareCioCheNonEDmx;
begin
  Assert.WillRaise(
    procedure
    begin
      FConverter.ExportToWav(TBytes.Create(1, 2, 3));
    end, EMcpToolException);
end;

end.
