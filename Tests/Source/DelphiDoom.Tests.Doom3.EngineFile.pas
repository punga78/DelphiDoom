{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 headless program - an open file of the engine
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.EngineFile;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Wad.Fs.Write.Intf, DelphiDoom.Tests.Doom3.FakeWriteFile;

type
  [TestFixture]
  [Category('Doom3')]
  TTestD3EngineFile = class
  public
    [Test]
    procedure DovrebbeLeggereAPezziFinoAllaFine;
    [Test]
    procedure DovrebbeNonLeggereDaUnFileVuoto;
    [Test]
    procedure DovrebbeNonScrivereInUnFileApertoInLettura;
    [Test]
    procedure DovrebbeScrivereNelFileDelloScrittore;
    [Test]
    procedure DovrebbeScrivereZeroByte;
    [Test]
    procedure DovrebbeNonLeggereDaUnFileApertoInScrittura;
    [Test]
    procedure DovrebbeSvuotareIBufferDelloScrittore;
    [Test]
    procedure DovrebbeAccettareFlushSenzaScrittore;
  end;

implementation

uses
  DelphiDoom.Doom3.EngineFile, DelphiDoom.D3Host.Intf;

procedure TTestD3EngineFile.DovrebbeLeggereAPezziFinoAllaFine;
var
  LFile: ID3CommonFile;
  LBuffer: array[0..3] of Byte;
begin
  LFile := TD3EngineFile.CreateForReading(TBytes.Create(1, 2, 3, 4, 5));
  Assert.AreEqual(3, LFile.Read(LBuffer, 3));
  Assert.AreEqual(1, Integer(LBuffer[0]));
  Assert.AreEqual(2, LFile.Read(LBuffer, 4));
  Assert.AreEqual(4, Integer(LBuffer[0]));
  Assert.AreEqual(5, Integer(LBuffer[1]));
  Assert.AreEqual(0, LFile.Read(LBuffer, 4));
end;

procedure TTestD3EngineFile.DovrebbeNonLeggereDaUnFileVuoto;
var
  LFile: ID3CommonFile;
  LByte: Byte;
begin
  LFile := TD3EngineFile.CreateForReading(nil);
  Assert.AreEqual(0, LFile.Read(LByte, 1));
end;

procedure TTestD3EngineFile.DovrebbeNonScrivereInUnFileApertoInLettura;
var
  LFile: ID3CommonFile;
  LByte: Byte;
begin
  LByte := 1;
  LFile := TD3EngineFile.CreateForReading(TBytes.Create(1));
  Assert.AreEqual(-1, LFile.Write(LByte, 1));
end;

procedure TTestD3EngineFile.DovrebbeScrivereNelFileDelloScrittore;
var
  LTarget: TFakeGameWriteFile;
  LKeep: IGameWriteFile;
  LFile: ID3CommonFile;
  LBuffer: array[0..1] of Byte;
begin
  LTarget := TFakeGameWriteFile.Create;
  LKeep := LTarget;
  LFile := TD3EngineFile.CreateForWriting(LKeep);
  LBuffer[0] := 9;
  LBuffer[1] := 8;
  Assert.AreEqual(2, LFile.Write(LBuffer, 2));
  Assert.AreEqual(2, Integer(Length(LTarget.Data)));
  Assert.AreEqual(9, Integer(LTarget.Data[0]));
  Assert.AreEqual(8, Integer(LTarget.Data[1]));
end;

procedure TTestD3EngineFile.DovrebbeScrivereZeroByte;
var
  LFile: ID3CommonFile;
  LByte: Byte;
begin
  LByte := 0;
  LFile := TD3EngineFile.CreateForWriting(TFakeGameWriteFile.Create);
  Assert.AreEqual(0, LFile.Write(LByte, 0));
end;

procedure TTestD3EngineFile.DovrebbeNonLeggereDaUnFileApertoInScrittura;
var
  LFile: ID3CommonFile;
  LByte: Byte;
begin
  LFile := TD3EngineFile.CreateForWriting(TFakeGameWriteFile.Create);
  Assert.AreEqual(0, LFile.Read(LByte, 1));
end;

procedure TTestD3EngineFile.DovrebbeSvuotareIBufferDelloScrittore;
var
  LTarget: TFakeGameWriteFile;
  LKeep: IGameWriteFile;
  LFile: ID3CommonFile;
begin
  LTarget := TFakeGameWriteFile.Create;
  LKeep := LTarget;
  LFile := TD3EngineFile.CreateForWriting(LKeep);
  LFile.Flush;
  LFile.ForceFlush;
  Assert.AreEqual(2, LTarget.Flushes);
end;

procedure TTestD3EngineFile.DovrebbeAccettareFlushSenzaScrittore;
var
  LFile: ID3CommonFile;
  LByte: Byte;
begin
  LFile := TD3EngineFile.CreateForReading(TBytes.Create(7));
  LFile.Flush;
  LFile.ForceFlush;
  Assert.AreEqual(1, LFile.Read(LByte, 1));
end;

end.
