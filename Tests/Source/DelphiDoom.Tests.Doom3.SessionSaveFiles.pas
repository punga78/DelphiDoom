{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 headless program - the files of the saves   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.SessionSaveFiles;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DUnitX.TestFramework, DelphiDoom.Doom3.SessionSaveFiles;

type
  /// <summary>TD3SessionSaveFiles.FormatTime: the two forms of Sys_TimeStampToStr</summary>
  [TestFixture]
  [Category('Doom3')]
  TTestDoom3SessionSaveFiles = class
  public
    /// <summary>English: month/day/year, a tab, the hour of 12 with am or pm (the hour 0 and 12 are 12)</summary>
    [Test]
    [TestCase('mezzanotte', '0,5,12/27/2026'#9'12:05am')]
    [TestCase('mattina', '9,30,12/27/2026'#9'09:30am')]
    [TestCase('mezzogiorno', '12,0,12/27/2026'#9'12:00pm')]
    [TestCase('pomeriggio', '13,7,12/27/2026'#9'01:07pm')]
    [TestCase('sera', '23,59,12/27/2026'#9'11:59pm')]
    procedure InIngleseDovrebbeScrivereLOraDiDodici(const AHour, AMinute: Integer; const AExpected: string);
    /// <summary>The other languages: day/month/year, a tab, the hour of 24</summary>
    [Test]
    procedure NelleAltreLingueDovrebbeScrivereLOraDiVentiquattro;
  end;

implementation

uses
  System.DateUtils;

procedure TTestDoom3SessionSaveFiles.InIngleseDovrebbeScrivereLOraDiDodici(const AHour, AMinute: Integer;
  const AExpected: string);
begin
  Assert.AreEqual(AExpected, string(TD3SessionSaveFiles.FormatTime(EncodeDateTime(2026, 12, 27, AHour, AMinute, 0, 0),
    True)));
end;

procedure TTestDoom3SessionSaveFiles.NelleAltreLingueDovrebbeScrivereLOraDiVentiquattro;
begin
  Assert.AreEqual('03/02/2026'#9'00:05', string(TD3SessionSaveFiles.FormatTime(EncodeDateTime(2026, 2, 3, 0, 5, 0, 0),
    False)));
  Assert.AreEqual('27/12/2026'#9'13:07', string(TD3SessionSaveFiles.FormatTime(EncodeDateTime(2026, 12, 27, 13, 7, 0, 0),
    False)));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestDoom3SessionSaveFiles);

end.
