{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Quake III program - the calendar                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Quake3.Calendar;
{$I DelphiDoom.Tests.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Quake3')]
  TTestQ3SystemCalendar = class
  public
    [Test]
    procedure UnGiornoNotoDovrebbeDareLaStruttDelC;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Quake3.Calendar, DelphiDoom.Q3Host.Services.Intf;

{ TTestQ3SystemCalendar }

procedure TTestQ3SystemCalendar.UnGiornoNotoDovrebbeDareLaStruttDelC;
var
  LTime: TQ3HostRealTime;
  LSeconds: Integer;
begin
  // giovedi' 19 novembre 2026, 13:45:30
  LSeconds := TQ3SystemCalendar.Decode(EncodeDate(2026, 11, 19) + EncodeTime(13, 45, 30, 0), LTime);
  Assert.AreEqual(30, LTime.Second);
  Assert.AreEqual(45, LTime.Minute);
  Assert.AreEqual(13, LTime.Hour);
  Assert.AreEqual(19, LTime.DayOfMonth);
  // i mesi partono da 0 e gli anni dal 1900
  Assert.AreEqual(10, LTime.Month);
  Assert.AreEqual(126, LTime.Year);
  Assert.AreEqual(4, LTime.DayOfWeek);
  Assert.AreEqual(322, LTime.DayOfYear);
  Assert.AreEqual(0, LTime.IsDst);
  // time( NULL ) e' in UTC: un'ora piu' tardi sono 3600 secondi in piu' qualunque sia il fuso
  Assert.AreEqual(LSeconds + 3600, TQ3SystemCalendar.Decode(EncodeDate(2026, 11, 19) + EncodeTime(14, 45, 30, 0), LTime));
end;

initialization
  TDUnitX.RegisterTestFixture(TTestQ3SystemCalendar);

end.
