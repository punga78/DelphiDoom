{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the war library - crash.txt of Warcraft32              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.War.AppCrashReport;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, DUnitX.TestFramework;

type
  [TestFixture]
  [Category('war')]
  TTestWarCrashReport = class(TObject)
  public
    [Test]
    procedure DovrebbeScrivereEccezioneMessaggioEIndirizziConLeRoutine;
    [Test]
    procedure DovrebbeDirloSeMancaIlFileMap;
    [Test]
    procedure DovrebbeDirloSeNonCiSonoIndirizzi;
    [Test]
    procedure DovrebbeTrovareIChiamantiDiUnEccezioneVera;
  end;

implementation

uses
  DelphiDoom.War.App.MapSymbols, DelphiDoom.War.App.CrashReport, DelphiDoom.War.App.StackCapture,
  DelphiDoom.Tests.War.AppMapSymbols;

resourcestring
  SProbe = 'probe';

{ TTestWarCrashReport }

procedure TTestWarCrashReport.DovrebbeScrivereEccezioneMessaggioEIndirizziConLeRoutine;
var
  LSymbols: TWarMapSymbols;
  LLines: TArray<string>;
  LText: string;
begin
  LSymbols := TWarMapSymbols.Create;
  try
    LSymbols.Load(SampleMapLines);
    LLines := TWarCrashReport.Build('EWarException', 'The tile 64, 2 is not in the map',
      TArray<NativeUInt>.Create($10163D28, $10001010, $500), $10000000, LSymbols);
  finally
    LSymbols.Free;
  end;
  LText := string.Join(#10, LLines);
  Assert.Contains(LText, 'Exception: EWarException');
  Assert.Contains(LText, 'Message: The tile 64, 2 is not in the map');
  Assert.Contains(LText, '0001:00163D28  DelphiDoom.War.Path.FlowField.TWarFlowField.Sample + $7C');
  Assert.Contains(LText, '0001:00001010  System.Move + $10');
  Assert.DoesNotContain(LText, 'No .map');
  // an address before the code has no place
  Assert.AreEqual('  ' + IntToHex(NativeUInt($500), SizeOf(NativeUInt) * 2), LLines[High(LLines)]);
end;

procedure TTestWarCrashReport.DovrebbeDirloSeMancaIlFileMap;
var
  LText: string;
begin
  LText := string.Join(#10, TWarCrashReport.Build('EWarException', 'x', TArray<NativeUInt>.Create($1234), $1000, nil));
  Assert.Contains(LText, 'No .map file');
  Assert.Contains(LText, '0001:00000234');
end;

procedure TTestWarCrashReport.DovrebbeDirloSeNonCiSonoIndirizzi;
var
  LText: string;
begin
  LText := string.Join(#10, TWarCrashReport.Build('EAbort', 'y', nil, $1000, nil));
  Assert.Contains(LText, 'none kept');
end;

procedure RaiseNested;
begin
  raise EProgrammerNotFound.Create(SProbe);
end;

procedure TTestWarCrashReport.DovrebbeTrovareIChiamantiDiUnEccezioneVera;
var
  LAddresses: TArray<NativeUInt>;
  LCaught: Boolean;
begin
  // the hooks are global: they are taken away at the end (the runner of the tests does not set them)
  LCaught := False;
  TWarStackCapture.Install;
  try
    try
      RaiseNested;
    except
      on E: EProgrammerNotFound do
      begin
        LCaught := True;
        LAddresses := TWarStackCapture.AddressesOf(E);
      end;
    end;
  finally
    Exception.GetExceptionStackInfoProc := nil;
    Exception.GetStackInfoStringProc := nil;
    Exception.CleanUpStackInfoProc := nil;
  end;
  Assert.IsTrue(LCaught);
  Assert.IsTrue(Length(LAddresses) > 0, 'no return address kept');
  Assert.IsTrue(LAddresses[0] >= TWarStackCapture.CodeStart);
end;

end.
