{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a fake script object and    }
{  thread for the states of idWeapon                                          }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.FakeWeaponScripts;

{$I DelphiDoom.D3Game.inc}

interface

uses
  System.Classes, DelphiDoom.D3Game.ActorScripts.Intf;

type
  /// <summary>A thread that writes what it is asked and is done (or not) as it is told</summary>
  TD3FakeWeaponThread = class(TInterfacedObject, ID3ScriptThread)
  strict private
    FLog: TStringList;
  public
    /// <summary>What Execute answers</summary>
    Done: Boolean;
    /// <summary>A thread that writes to that log</summary>
    constructor Create(const ALog: TStringList);
    /// <summary>Writes CALL and the name</summary>
    function CallFunction(const AEntityNumber: Integer; const AName: AnsiString): Boolean;
    /// <summary>Writes EXECUTE; true if Done</summary>
    function Execute: Boolean;
    /// <summary>Never waiting</summary>
    function IsWaiting: Boolean;
    /// <summary>Writes END</summary>
    procedure EndThread;
    /// <summary>Writes DONE</summary>
    procedure DoneProcessing;
    /// <summary>Writes WARNING and the text</summary>
    procedure Warning(const AText: AnsiString);
  end;

  /// <summary>A script object with some functions and booleans</summary>
  // stile-ok: S05 il finto del thread nasce solo dal finto degli script
  TD3FakeWeaponScripts = class(TInterfacedObject, ID3ActorScripts)
  strict private
    FLog: TStringList;
    FFunctions: TStringList;
    FBooleans: TStringList;
  public
    /// <summary>The last thread created</summary>
    Thread: TD3FakeWeaponThread;
    /// <summary>The functions of the object; the log is shared with the thread</summary>
    constructor Create(const ALog: TStringList; const AFunctions: array of string);
    /// <summary>Frees the lists</summary>
    destructor Destroy; override;
    /// <summary>A new fake thread, kept in Thread</summary>
    function CreateThread(const AName: AnsiString): ID3ScriptThread;
    /// <summary>One of the functions given</summary>
    function HasFunction(const AEntityNumber: Integer; const AName: AnsiString): Boolean;
    /// <summary>weapon_test</summary>
    function GetTypeName(const AEntityNumber: Integer): AnsiString;
    /// <summary>Writes CLEAR</summary>
    procedure ClearObject(const AEntityNumber: Integer);
    /// <summary>Keeps the value</summary>
    procedure SetBoolean(const AEntityNumber: Integer; const AName: AnsiString; const AValue: Boolean);
    /// <summary>The value kept, false if none</summary>
    function GetBoolean(const AEntityNumber: Integer; const AName: AnsiString): Boolean;
    /// <summary>Nothing</summary>
    procedure SetFloat(const AEntityNumber: Integer; const AName: AnsiString; const AValue: Single);
    /// <summary>Nothing</summary>
    procedure Deconstruct(const AEntityNumber: Integer);
  end;


implementation

uses
  System.SysUtils;

{ TD3FakeWeaponThread }

constructor TD3FakeWeaponThread.Create(const ALog: TStringList);
begin
  inherited Create;
  FLog := ALog;
end;

function TD3FakeWeaponThread.CallFunction(const AEntityNumber: Integer; const AName: AnsiString): Boolean;
begin
  FLog.Add('CALL ' + string(AName));
  Result := True;
end;

function TD3FakeWeaponThread.Execute: Boolean;
begin
  FLog.Add('EXECUTE');
  Result := Done;
end;

function TD3FakeWeaponThread.IsWaiting: Boolean;
begin
  Result := False;
end;

procedure TD3FakeWeaponThread.EndThread;
begin
  FLog.Add('END');
end;

procedure TD3FakeWeaponThread.DoneProcessing;
begin
  FLog.Add('DONE');
end;

procedure TD3FakeWeaponThread.Warning(const AText: AnsiString);
begin
  FLog.Add('WARNING ' + string(AText));
end;

{ TD3FakeWeaponScripts }

constructor TD3FakeWeaponScripts.Create(const ALog: TStringList; const AFunctions: array of string);
var
  LName: string;
begin
  inherited Create;
  FLog := ALog;
  FFunctions := TStringList.Create;
  for LName in AFunctions do
    FFunctions.Add(LName);
  FBooleans := TStringList.Create;
end;

destructor TD3FakeWeaponScripts.Destroy;
begin
  FBooleans.Free;
  FFunctions.Free;
  inherited Destroy;
end;

function TD3FakeWeaponScripts.CreateThread(const AName: AnsiString): ID3ScriptThread;
begin
  Thread := TD3FakeWeaponThread.Create(FLog);
  Result := Thread;
end;

function TD3FakeWeaponScripts.HasFunction(const AEntityNumber: Integer; const AName: AnsiString): Boolean;
begin
  Result := FFunctions.IndexOf(string(AName)) >= 0;
end;

function TD3FakeWeaponScripts.GetTypeName(const AEntityNumber: Integer): AnsiString;
begin
  Result := 'weapon_test';
end;

procedure TD3FakeWeaponScripts.ClearObject(const AEntityNumber: Integer);
begin
  FLog.Add('CLEAR');
end;

procedure TD3FakeWeaponScripts.SetBoolean(const AEntityNumber: Integer; const AName: AnsiString;
  const AValue: Boolean);
begin
  FBooleans.Values[string(AName)] := BoolToStr(AValue, True);
end;

function TD3FakeWeaponScripts.GetBoolean(const AEntityNumber: Integer; const AName: AnsiString): Boolean;
begin
  Result := FBooleans.Values[string(AName)] = 'True';
end;

procedure TD3FakeWeaponScripts.SetFloat(const AEntityNumber: Integer; const AName: AnsiString; const AValue: Single);
begin
end;

procedure TD3FakeWeaponScripts.Deconstruct(const AEntityNumber: Integer);
begin
end;

end.
