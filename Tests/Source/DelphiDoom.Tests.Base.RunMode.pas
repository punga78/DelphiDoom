{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of TEngineRunMode (-nowindow, issue #47)                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Base.RunMode;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils,
  DUnitX.TestFramework,
  DelphiDoom.CommandLine.ProgramEnvironment.Intf;

type
  /// <summary>
  ///   The run mode read from the arguments of the process: -nowindow in any case and in any place, never the
  ///   argument 0 (the program)
  /// </summary>
  [TestFixture]
  [Category('base')]
  TTestBaseRunMode = class
  strict private
    /// <summary>A fake environment whose argument 0 is the program and the others are AArguments</summary>
    class function Environment(const AArguments: array of string): IProgramEnvironment; static;
  public
    [Test]
    procedure DovrebbeEssereConFinestraSenzaArgomenti;
    [Test]
    procedure DovrebbeEssereSenzaFinestraConNoWindow;
    [Test]
    procedure DovrebbeIgnorareMaiuscoleEMinuscole;
    [Test]
    procedure DovrebbeTrovareNoWindowInMezzoAgliAltri;
    [Test]
    procedure DovrebbeIgnorareIlNomeDelProgramma;
    [Test]
    procedure DovrebbeIgnorareOpzioniSimili;
    [Test]
    procedure DovrebbeRifiutareUnAmbienteNil;
  end;

implementation

uses
  DelphiDoom.Engine.RunMode,
  DelphiDoom.Engine.RunMode.Intf;

type
  /// <summary>The arguments of a process; the files and the drives are never asked by the run mode</summary>
  TFakeProgramEnvironment = class(TInterfacedObject, IProgramEnvironment)
  strict private
    FArguments: TArray<string>;
  public
    constructor Create(const AArguments: TArray<string>);
    function ArgumentCount: Integer;
    function Argument(AIndex: Integer): string;
    function FileExists(const AFileName: string): Boolean;
    function ExpandFileName(const AFileName: string): string;
    function FileNameOf(const APath: string): string;
    function IsProgramOnCdRom: Boolean;
    function IsCdRomDrive(ADrive: Char): Boolean;
    function TryReadDefaultFile(const AFileName: string; out AText: string): Boolean;
    procedure WriteDefaultFile(const AFileName, AText: string);
  end;

{ TFakeProgramEnvironment }

constructor TFakeProgramEnvironment.Create(const AArguments: TArray<string>);
begin
  inherited Create;
  FArguments := AArguments;
end;

function TFakeProgramEnvironment.ArgumentCount: Integer;
begin
  // ParamCount: the argument 0 is not counted
  Result := Length(FArguments) - 1;
end;

function TFakeProgramEnvironment.Argument(AIndex: Integer): string;
begin
  Result := FArguments[AIndex];
end;

function TFakeProgramEnvironment.FileExists(const AFileName: string): Boolean;
begin
  Result := False;
end;

function TFakeProgramEnvironment.ExpandFileName(const AFileName: string): string;
begin
  Result := AFileName;
end;

function TFakeProgramEnvironment.FileNameOf(const APath: string): string;
begin
  Result := APath;
end;

function TFakeProgramEnvironment.IsProgramOnCdRom: Boolean;
begin
  Result := False;
end;

function TFakeProgramEnvironment.IsCdRomDrive(ADrive: Char): Boolean;
begin
  Result := False;
end;

function TFakeProgramEnvironment.TryReadDefaultFile(const AFileName: string; out AText: string): Boolean;
begin
  AText := '';
  Result := False;
end;

procedure TFakeProgramEnvironment.WriteDefaultFile(const AFileName, AText: string);
begin
  // the run mode never writes
end;

{ TTestBaseRunMode }

class function TTestBaseRunMode.Environment(const AArguments: array of string): IProgramEnvironment;
var
  LArguments: TArray<string>;
  LIndex: Integer;
begin
  SetLength(LArguments, Length(AArguments) + 1);
  LArguments[0] := 'C:\Games\Doom32.exe';
  for LIndex := 0 to High(AArguments) do
    LArguments[LIndex + 1] := AArguments[LIndex];
  Result := TFakeProgramEnvironment.Create(LArguments);
end;

procedure TTestBaseRunMode.DovrebbeEssereConFinestraSenzaArgomenti;
var
  LMode: IEngineRunMode;
begin
  LMode := TEngineRunMode.Create(Environment([]));
  Assert.IsFalse(LMode.IsWindowless);
end;

procedure TTestBaseRunMode.DovrebbeEssereSenzaFinestraConNoWindow;
var
  LMode: IEngineRunMode;
begin
  LMode := TEngineRunMode.Create(Environment(['-nowindow']));
  Assert.IsTrue(LMode.IsWindowless);
end;

procedure TTestBaseRunMode.DovrebbeIgnorareMaiuscoleEMinuscole;
var
  LMode: IEngineRunMode;
begin
  // M_CheckParm of the engine ignores the case: the run mode does the same
  LMode := TEngineRunMode.Create(Environment(['-NoWindow']));
  Assert.IsTrue(LMode.IsWindowless);
end;

procedure TTestBaseRunMode.DovrebbeTrovareNoWindowInMezzoAgliAltri;
var
  LMode: IEngineRunMode;
begin
  LMode := TEngineRunMode.Create(Environment(['-iwad', 'DOOM1.WAD', '-nowindow', '-autodemo', '1', '100']));
  Assert.IsTrue(LMode.IsWindowless);
end;

procedure TTestBaseRunMode.DovrebbeIgnorareIlNomeDelProgramma;
var
  LMode: IEngineRunMode;
begin
  LMode := TEngineRunMode.Create(TFakeProgramEnvironment.Create(TArray<string>.Create('-nowindow')));
  Assert.IsFalse(LMode.IsWindowless);
end;

procedure TTestBaseRunMode.DovrebbeIgnorareOpzioniSimili;
var
  LMode: IEngineRunMode;
begin
  // an option is a whole argument: the value of another option or a longer name is not -nowindow
  LMode := TEngineRunMode.Create(Environment(['-nowindows', 'nowindow', '-file', 'x-nowindow.wad']));
  Assert.IsFalse(LMode.IsWindowless);
end;

procedure TTestBaseRunMode.DovrebbeRifiutareUnAmbienteNil;
begin
  Assert.WillRaise(
    procedure
    begin
      TEngineRunMode.Create(nil).Free;
    end, EArgumentNilException);
end;

end.
