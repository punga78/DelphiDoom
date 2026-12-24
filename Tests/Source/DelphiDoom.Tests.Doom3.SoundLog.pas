{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 headless program - the log of the sound cache
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.SoundLog;

{$I DelphiDoom.Doom3.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Doom3')]
  TTestD3SoundLog = class
  public
    [Test]
    procedure DovrebbeStampareLeInformazioniEAvvisarePerAvvisiEdErrori;
    [Test]
    procedure DovrebbeNonScrivereGliAvvisiPerSviluppatori;
  end;

implementation

uses
  DelphiDoom.Doom3.SoundLog, DelphiDoom.Logging.Intf, DelphiDoom.IdLib.Core.Intf, DelphiDoom.Tests.IdLib.Fakes;

procedure TTestD3SoundLog.DovrebbeStampareLeInformazioniEAvvisarePerAvvisiEdErrori;
var
  LRecorder: TIdLibLogRecorder;
  LKeep: IIdLibLog;
  LLog: ILog;
begin
  LRecorder := TIdLibLogRecorder.Create;
  LKeep := LRecorder;
  LLog := TD3SoundLog.Create(LKeep);
  LLog.Info('info');
  LLog.Warning('warning');
  LLog.Error('error');
  Assert.AreEqual(3, Integer(LRecorder.Entries.Count), LRecorder.Entries.Text);
  Assert.Contains(LRecorder.Entries[0], 'info');
  Assert.Contains(LRecorder.Entries[1], 'warning');
  Assert.Contains(LRecorder.Entries[2], 'error');
end;

procedure TTestD3SoundLog.DovrebbeNonScrivereGliAvvisiPerSviluppatori;
var
  LRecorder: TIdLibLogRecorder;
  LKeep: IIdLibLog;
  LLog: ILog;
begin
  LRecorder := TIdLibLogRecorder.Create;
  LKeep := LRecorder;
  LLog := TD3SoundLog.Create(LKeep);
  LLog.DevWarning('quiet');
  Assert.AreEqual(0, Integer(LRecorder.Entries.Count));
end;

end.
