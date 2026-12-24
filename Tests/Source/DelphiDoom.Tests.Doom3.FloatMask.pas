{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the headless Doom 3 program - the floating point       }
{  exceptions are masked for the whole life of the engine, as in the original  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.FloatMask;

{$I DelphiDoom.Doom3.inc}

{$WARN SYMBOL_PLATFORM OFF}

interface

uses
  System.Math, DUnitX.TestFramework, DelphiDoom.Wad.Fs.Intf, DelphiDoom.Doom3.Engine,
  DelphiDoom.Tests.Wad.MemoryWriteDisk;

type
  [TestFixture]
  [Category('Doom3')]
  TTestDoom3FloatMask = class
  strict private
    FSavedMask: TArithmeticExceptionMask;
    FSavedSseMask: TSSEExceptionMask;
    FDisk: TMemoryWriteDisk;
    FDiskRef: IGameDisk;
    function CreateEngine: TD3Engine;
    class function SseBits(const AMask: TSSEExceptionMask): Byte; static;
    class function FpuBits(const AMask: TArithmeticExceptionMask): Byte; static;
  public
    [Setup]
    procedure Setup;
    [TearDown]
    procedure TearDown;
    [Test]
    procedure DovrebbeMascherareFpuESseConIlMotoreVivoEPoiRimetterle;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.Clock.ManualClock, DelphiDoom.Doom3.Types;

procedure TTestDoom3FloatMask.Setup;
var
  LSseMask: TSSEExceptionMask;
  LDefault: TArithmeticExceptionMask;
begin
  // the masks of a Delphi program: invalid, division by zero and overflow raise
  LDefault := [exDenormalized, exUnderflow, exPrecision];
  Byte(LSseMask) := Byte(LDefault);
  FSavedSseMask := GetSSEExceptionMask;
  FSavedMask := SetExceptionMask(LDefault);
  SetSSEExceptionMask(LSseMask);
  FDisk := TMemoryWriteDisk.Create;
  FDiskRef := FDisk;
end;

procedure TTestDoom3FloatMask.TearDown;
begin
  FDiskRef := nil;
  SetExceptionMask(FSavedMask);
  SetSSEExceptionMask(FSavedSseMask);
end;

function TTestDoom3FloatMask.CreateEngine: TD3Engine;
var
  LEnvironment: TD3EngineEnvironment;
begin
  LEnvironment := Default(TD3EngineEnvironment);
  LEnvironment.Clock := TManualClock.Create;
  LEnvironment.Disk := FDiskRef;
  LEnvironment.DiskWriter := FDisk;
  LEnvironment.Output :=
    procedure(const AText: string)
    begin
    end;
  LEnvironment.BasePath := 'c:\doom3';
  LEnvironment.SavePath := 'c:\save';
  Result := TD3Engine.Create(LEnvironment);
end;

class function TTestDoom3FloatMask.FpuBits(const AMask: TArithmeticExceptionMask): Byte;
begin
  Result := Byte(AMask);
end;

class function TTestDoom3FloatMask.SseBits(const AMask: TSSEExceptionMask): Byte;
begin
  Result := Byte(AMask);
end;

procedure TTestDoom3FloatMask.DovrebbeMascherareFpuESseConIlMotoreVivoEPoiRimetterle;
var
  LEngine: TD3Engine;
  LFpuBefore: Byte;
  LSseBefore: Byte;
begin
  LFpuBefore := FpuBits(GetExceptionMask);
  LSseBefore := SseBits(GetSSEExceptionMask);

  LEngine := CreateEngine;
  try
    Assert.AreEqual(FpuBits(exAllArithmeticExceptions), FpuBits(GetExceptionMask), 'FPU');
    Assert.AreEqual(FpuBits(exAllArithmeticExceptions), SseBits(GetSSEExceptionMask), 'SSE');
  finally
    LEngine.Free;
  end;

  Assert.AreEqual(LFpuBefore, FpuBits(GetExceptionMask), 'FPU dopo');
  Assert.AreEqual(LSseBefore, SseBits(GetSSEExceptionMask), 'SSE dopo');
end;

end.
