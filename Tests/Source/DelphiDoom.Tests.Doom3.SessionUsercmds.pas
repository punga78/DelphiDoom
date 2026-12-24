{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the headless Doom 3 program - the usercmd that the     }
{  session gives to the game                                                   }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.SessionUsercmds;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DUnitX.TestFramework;

type
  [TestFixture]
  [Category('Doom3')]
  TTestDoom3SessionUsercmds = class
  public
    [Test]
    procedure DovrebbeLeggereIDispositiviSenzaComAsyncInput;
    [Test]
    procedure DovrebbeDareIlComandoDelTicConComAsyncInput;
    [Test]
    procedure DovrebbeRifiutareDipendenzeNulle;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.D3Host.Input.Types, DelphiDoom.D3Host.Input.Intf, DelphiDoom.D3Game.Usercmds.Intf,
  DelphiDoom.Doom3.SessionUsercmds;

type
  /// <summary>A generator that says which of its two commands was asked (the sequence: tic number or -1)</summary>
  TFakeUsercmdGenerator = class(TInterfacedObject, ID3UsercmdGenerator)
  public
    /// <summary>Nothing</summary>
    procedure Init;
    /// <summary>Nothing</summary>
    procedure InitForNewMap;
    /// <summary>Nothing</summary>
    procedure Shutdown;
    /// <summary>Nothing</summary>
    procedure Clear;
    /// <summary>Nothing</summary>
    procedure ClearAngles;
    /// <summary>Nothing</summary>
    procedure InhibitUsercmd(const ASubsystem: Integer; const AInhibit: Boolean);
    /// <summary>A command whose sequence is the tic</summary>
    function TicCmd(const ATicNumber: Integer): TD3Usercmd;
    /// <summary>Nothing</summary>
    procedure UsercmdInterrupt;
    /// <summary>UB_NONE</summary>
    function CommandStringUsercmdData(const ACommand: AnsiString): Integer;
    /// <summary>0</summary>
    function GetNumUserCommands: Integer;
    /// <summary>Empty</summary>
    function GetUserCommandName(const AIndex: Integer): AnsiString;
    /// <summary>Zeros</summary>
    procedure MouseState(out AX, AY, AButton: Integer; out ADown: Boolean);
    /// <summary>0</summary>
    function ButtonState(const AKey: Integer): Integer;
    /// <summary>0</summary>
    function KeyState(const AKey: Integer): Integer;
    /// <summary>A command whose sequence is -1</summary>
    function GetDirectUsercmd: TD3Usercmd;
  end;

  /// <summary>com_asyncInput, and nothing else</summary>
  TFakeAsyncInputCVars = class(TInterfacedObject, ID3CVarValues)
  strict private
    FAsyncInput: Boolean;
  public
    /// <summary>0</summary>
    function GetFloat(const AName: AnsiString): Single;
    /// <summary>0</summary>
    function GetInteger(const AName: AnsiString): Integer;
    /// <summary>com_asyncInput; false for every other cvar</summary>
    function GetBool(const AName: AnsiString): Boolean;
    /// <summary>The value of com_asyncInput</summary>
    property AsyncInput: Boolean read FAsyncInput write FAsyncInput;
  end;

procedure TFakeUsercmdGenerator.Init;
begin
end;

procedure TFakeUsercmdGenerator.InitForNewMap;
begin
end;

procedure TFakeUsercmdGenerator.Shutdown;
begin
end;

procedure TFakeUsercmdGenerator.Clear;
begin
end;

procedure TFakeUsercmdGenerator.ClearAngles;
begin
end;

procedure TFakeUsercmdGenerator.InhibitUsercmd(const ASubsystem: Integer; const AInhibit: Boolean);
begin
end;

function TFakeUsercmdGenerator.TicCmd(const ATicNumber: Integer): TD3Usercmd;
begin
  Result := Default(TD3Usercmd);
  Result.Sequence := ATicNumber;
end;

procedure TFakeUsercmdGenerator.UsercmdInterrupt;
begin
end;

function TFakeUsercmdGenerator.CommandStringUsercmdData(const ACommand: AnsiString): Integer;
begin
  Result := UB_NONE;
end;

function TFakeUsercmdGenerator.GetNumUserCommands: Integer;
begin
  Result := 0;
end;

function TFakeUsercmdGenerator.GetUserCommandName(const AIndex: Integer): AnsiString;
begin
  Result := '';
end;

procedure TFakeUsercmdGenerator.MouseState(out AX, AY, AButton: Integer; out ADown: Boolean);
begin
  AX := 0;
  AY := 0;
  AButton := 0;
  ADown := False;
end;

function TFakeUsercmdGenerator.ButtonState(const AKey: Integer): Integer;
begin
  Result := 0;
end;

function TFakeUsercmdGenerator.KeyState(const AKey: Integer): Integer;
begin
  Result := 0;
end;

function TFakeUsercmdGenerator.GetDirectUsercmd: TD3Usercmd;
begin
  Result := Default(TD3Usercmd);
  Result.Sequence := -1;
end;

function TFakeAsyncInputCVars.GetFloat(const AName: AnsiString): Single;
begin
  Result := 0;
end;

function TFakeAsyncInputCVars.GetInteger(const AName: AnsiString): Integer;
begin
  Result := 0;
end;

function TFakeAsyncInputCVars.GetBool(const AName: AnsiString): Boolean;
begin
  Result := FAsyncInput and (AName = 'com_asyncInput');
end;

procedure TTestDoom3SessionUsercmds.DovrebbeLeggereIDispositiviSenzaComAsyncInput;
var
  LSource: ID3UsercmdSource;
begin
  LSource := TD3SessionUsercmds.Create(TFakeUsercmdGenerator.Create, TFakeAsyncInputCVars.Create);
  Assert.AreEqual(-1, LSource.TicCmd(12).Sequence);
end;

procedure TTestDoom3SessionUsercmds.DovrebbeDareIlComandoDelTicConComAsyncInput;
var
  LCVars: TFakeAsyncInputCVars;
  LCVarsRef: ID3CVarValues;
  LSource: ID3UsercmdSource;
begin
  LCVars := TFakeAsyncInputCVars.Create;
  LCVarsRef := LCVars;
  LCVars.AsyncInput := True;
  LSource := TD3SessionUsercmds.Create(TFakeUsercmdGenerator.Create, LCVarsRef);
  Assert.AreEqual(12, LSource.TicCmd(12).Sequence);
end;

procedure TTestDoom3SessionUsercmds.DovrebbeRifiutareDipendenzeNulle;
begin
  Assert.WillRaise(
    procedure
    begin
      TD3SessionUsercmds.Create(nil, TFakeAsyncInputCVars.Create).Free;
    end, EArgumentNilException);
  Assert.WillRaise(
    procedure
    begin
      TD3SessionUsercmds.Create(TFakeUsercmdGenerator.Create, nil).Free;
    end, EArgumentNilException);
end;

initialization
  TDUnitX.RegisterTestFixture(TTestDoom3SessionUsercmds);

end.
