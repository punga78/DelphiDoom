{******************************************************************************}
{                                                                              }
{  DelphiDoom: test del server MCP - MIDI, MUS e XMI in lump                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Mcp.MusicConverter;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DelphiDoom.Mcp.MusicConverter.Intf;

type
  [TestFixture]
  [Category('Mcp')]
  TTestMcpMusicConverter = class
  strict private
    FConverter: IMcpMusicConverter;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeRiconoscereIFormati;
    [Test]
    procedure DovrebbeConvertireUnMidiInMus;
    [Test]
    procedure DovrebbeTenereUnMidiComeMidi;
    [Test]
    procedure DovrebbeTenereUnMusComEra;
    [Test]
    procedure DovrebbeRifiutareDiFareMidiDaUnMus;
    [Test]
    procedure DovrebbeRifiutareCioCheNonEMusica;
  end;

implementation

uses
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Resource.Types,
  DelphiDoom.Mcp.Factory,
  DelphiDoom.Tests.Mcp.ResourceData;

{ TTestMcpMusicConverter }

procedure TTestMcpMusicConverter.Setup;
begin
  FConverter := TMcpFactory.CreateMusicConverter;
end;

procedure TTestMcpMusicConverter.TearDown;
begin
  FConverter := nil;
end;

procedure TTestMcpMusicConverter.DovrebbeRiconoscereIFormati;
begin
  Assert.AreEqual(Ord(TMcpMusicFormat.Midi), Ord(FConverter.Detect(TMcpTestResources.SimpleMidi)));
  Assert.AreEqual(Ord(TMcpMusicFormat.Mus), Ord(FConverter.Detect(TMcpTestResources.SimpleMus)));
  Assert.AreEqual(Ord(TMcpMusicFormat.Unknown), Ord(FConverter.Detect(TBytes.Create(1, 2, 3, 4, 5, 6, 7, 8))));
  Assert.AreEqual(Ord(TMcpMusicFormat.Unknown), Ord(FConverter.Detect(nil)));
end;

procedure TTestMcpMusicConverter.DovrebbeConvertireUnMidiInMus;
var
  LMusic: TMcpImportedMusic;
begin
  LMusic := FConverter.Convert(TMcpTestResources.SimpleMidi, TMcpMusicFormat.Mus, 0);
  Assert.AreEqual(Ord(TMcpMusicFormat.Midi), Ord(LMusic.SourceFormat));
  Assert.AreEqual(Ord(TMcpMusicFormat.Mus), Ord(FConverter.Detect(LMusic.Lump)));
end;

procedure TTestMcpMusicConverter.DovrebbeTenereUnMidiComeMidi;
var
  LMidi: TBytes;
  LMusic: TMcpImportedMusic;
begin
  LMidi := TMcpTestResources.SimpleMidi;
  LMusic := FConverter.Convert(LMidi, TMcpMusicFormat.Midi, 0);
  Assert.AreEqual(Integer(Length(LMidi)), Integer(Length(LMusic.Lump)));
  Assert.IsTrue(CompareMem(@LMidi[0], @LMusic.Lump[0], Length(LMidi)));
end;

procedure TTestMcpMusicConverter.DovrebbeTenereUnMusComEra;
var
  LMus: TBytes;
  LMusic: TMcpImportedMusic;
begin
  LMus := TMcpTestResources.SimpleMus;
  LMusic := FConverter.Convert(LMus, TMcpMusicFormat.Mus, 0);
  Assert.AreEqual(Integer(Length(LMus)), Integer(Length(LMusic.Lump)));
  Assert.IsTrue(CompareMem(@LMus[0], @LMusic.Lump[0], Length(LMus)));
end;

procedure TTestMcpMusicConverter.DovrebbeRifiutareDiFareMidiDaUnMus;
begin
  Assert.WillRaise(
    procedure
    begin
      FConverter.Convert(TMcpTestResources.SimpleMus, TMcpMusicFormat.Midi, 0);
    end, EMcpToolException);
end;

procedure TTestMcpMusicConverter.DovrebbeRifiutareCioCheNonEMusica;
begin
  Assert.WillRaise(
    procedure
    begin
      FConverter.Convert(TBytes.Create(1, 2, 3, 4, 5, 6, 7, 8), TMcpMusicFormat.Mus, 0);
    end, EMcpToolException);
end;

end.
