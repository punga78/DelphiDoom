{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 headless program - the header of a save     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.SaveGameHeader;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework, DelphiDoom.Scanner.IdDict, DelphiDoom.Doom3.SaveGameHeader;

type
  /// <summary>
  ///   TD3SaveGameHeader: the bytes of idFile::WriteString, WriteInt and idDict::WriteToFileHandle written by hand, the
  ///   reading back, a file that ends inside the header, the versions that can be restored
  /// </summary>
  [TestFixture]
  [Category('Doom3')]
  TTestDoom3SaveGameHeader = class
  strict private
    FInfo: TIdDict;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    /// <summary>The bytes of the header, as the original writes them, and the 32 dictionaries</summary>
    [Test]
    procedure DovrebbeScrivereIByteDellOriginale;
    /// <summary>What is written is read back; the body starts after the header</summary>
    [Test]
    procedure DovrebbeRileggereCioCheScrive;
    /// <summary>Bytes that end inside the header are not a save</summary>
    [Test]
    procedure UnFileTroncatoNonDovrebbeEssereUnSalvataggio;
    /// <summary>A negative length of a string reads an empty string and nothing else (idFile::ReadString)</summary>
    [Test]
    procedure UnaLunghezzaNegativaDovrebbeDareUnTestoVuoto;
    /// <summary>Only the version of this build: not those of the original (17 was also of the old saves)</summary>
    [Test]
    [TestCase('originale', '17')]
    [TestCase('originaleVecchia', '16')]
    [TestCase('zero', '0')]
    procedure NonDovrebbeRipristinareLeAltreVersioni(const AVersion: Integer);
    /// <summary>The version of this build, and neither the one before nor the one after</summary>
    [Test]
    procedure DovrebbeRipristinareSoloLaPropriaVersione;
  end;

implementation

const
  // WriteString( "DOOM 3" ), WriteInt( SAVEGAME_VERSION ), WriteString( "game/a" )
  HEAD: array[0..23] of Byte = (6, 0, 0, 0, Ord('D'), Ord('O'), Ord('O'), Ord('M'), Ord(' '), Ord('3'),
    TD3SaveGameHeader.SAVEGAME_VERSION, 0, 0, 0,
    6, 0, 0, 0, Ord('g'), Ord('a'), Ord('m'), Ord('e'), Ord('/'), Ord('a'));
  // the dictionary of the client 0: one pair, each string with its terminator
  DICT: array[0..13] of Byte = (1, 0, 0, 0, Ord('h'), Ord('e'), Ord('a'), Ord('l'), Ord('t'), Ord('h'), 0, Ord('9'),
    Ord('9'), 0);
  // the 31 other clients: a count of zero each
  EMPTY_DICT_SIZE = 4;

procedure TTestDoom3SaveGameHeader.Setup;
begin
  FInfo := TIdDict.Create;
  FInfo.SetValue('health', '99');
end;

procedure TTestDoom3SaveGameHeader.TearDown;
begin
  FreeAndNil(FInfo);
end;

procedure TTestDoom3SaveGameHeader.DovrebbeScrivereIByteDellOriginale;
var
  LBytes: TBytes;
  LIndex: Integer;
begin
  LBytes := TD3SaveGameHeader.Write('game/a', [FInfo]);
  Assert.AreEqual(Integer(Length(HEAD) + Length(DICT) + 31 * EMPTY_DICT_SIZE), Integer(Length(LBytes)));
  for LIndex := 0 to High(HEAD) do
    Assert.AreEqual(HEAD[LIndex], LBytes[LIndex], Format('byte %d of the head', [LIndex]));
  for LIndex := 0 to High(DICT) do
    Assert.AreEqual(DICT[LIndex], LBytes[Length(HEAD) + LIndex], Format('byte %d of the dictionary', [LIndex]));
  for LIndex := Length(HEAD) + Length(DICT) to High(LBytes) do
    Assert.AreEqual(Byte(0), LBytes[LIndex], 'the counts of the empty dictionaries');
end;

procedure TTestDoom3SaveGameHeader.DovrebbeRileggereCioCheScrive;
var
  LBytes: TBytes;
  LRead: TIdDict;
  LFields: TD3SaveGameHeaderFields;
begin
  LBytes := TD3SaveGameHeader.Write('game/mars_city1', [FInfo]) + TBytes.Create(1, 2, 3);
  LRead := TIdDict.Create;
  try
    Assert.IsTrue(TD3SaveGameHeader.Read(LBytes, LRead, LFields));
    Assert.AreEqual('DOOM 3', string(LFields.GameName));
    Assert.AreEqual(TD3SaveGameHeader.SAVEGAME_VERSION, LFields.Version);
    Assert.AreEqual('game/mars_city1', string(LFields.MapName));
    Assert.AreEqual('99', string(LRead.GetString('health')));
    Assert.AreEqual(Integer(Length(LBytes) - 3), LFields.BodyOffset);
  finally
    LRead.Free;
  end;
end;

procedure TTestDoom3SaveGameHeader.UnFileTroncatoNonDovrebbeEssereUnSalvataggio;
var
  LBytes: TBytes;
  LFields: TD3SaveGameHeaderFields;
begin
  LBytes := TD3SaveGameHeader.Write('game/a', [FInfo]);
  Assert.IsFalse(TD3SaveGameHeader.Read(Copy(LBytes, 0, Length(LBytes) - 1), nil, LFields), 'the last dictionary');
  Assert.IsFalse(TD3SaveGameHeader.Read(Copy(LBytes, 0, 12), nil, LFields), 'inside the version');
  Assert.IsFalse(TD3SaveGameHeader.Read(nil, nil, LFields), 'no bytes');
end;

procedure TTestDoom3SaveGameHeader.UnaLunghezzaNegativaDovrebbeDareUnTestoVuoto;
var
  LBytes: TBytes;
  LFields: TD3SaveGameHeaderFields;
begin
  LBytes := TD3SaveGameHeader.Write('game/a', []);
  // the length of the game name becomes -1: nothing is read for it, the next four bytes are the version
  LBytes := TBytes.Create($FF, $FF, $FF, $FF) + Copy(LBytes, 10, MaxInt);
  Assert.IsTrue(TD3SaveGameHeader.Read(LBytes, nil, LFields));
  Assert.AreEqual('', string(LFields.GameName));
  Assert.AreEqual(TD3SaveGameHeader.SAVEGAME_VERSION, LFields.Version);
  Assert.AreEqual('game/a', string(LFields.MapName));
end;

procedure TTestDoom3SaveGameHeader.NonDovrebbeRipristinareLeAltreVersioni(const AVersion: Integer);
begin
  Assert.IsFalse(TD3SaveGameHeader.CanRestoreVersion(AVersion));
  Assert.IsTrue(TD3SaveGameHeader.VersionMismatchText(AVersion).Contains(Format('version %d,', [AVersion])));
end;

procedure TTestDoom3SaveGameHeader.DovrebbeRipristinareSoloLaPropriaVersione;
begin
  Assert.IsTrue(TD3SaveGameHeader.CanRestoreVersion(TD3SaveGameHeader.SAVEGAME_VERSION));
  Assert.IsFalse(TD3SaveGameHeader.CanRestoreVersion(TD3SaveGameHeader.SAVEGAME_VERSION - 1));
  Assert.IsFalse(TD3SaveGameHeader.CanRestoreVersion(TD3SaveGameHeader.SAVEGAME_VERSION + 1));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestDoom3SaveGameHeader);

end.
