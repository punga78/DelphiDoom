{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 session - a fake gui                        }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Host.SessionGuiFake;

{$I DelphiDoom.D3Host.inc}

interface

uses
  System.Classes, System.Generics.Collections, DelphiDoom.D3Host.Types, DelphiDoom.D3Host.SessionMenu.Intf;

type
  /// <summary>A gui that writes every call and gives the commands it is told, one per HandleEvent</summary>
  TFakeSessionGui = class(TInterfacedObject, ID3SessionGui)
  strict private
    FName: AnsiString;
    FState: TDictionary<AnsiString, AnsiString>;
    FCommands: TQueue<AnsiString>;
    FCalls: TStringList;
  public
    /// <summary>A gui of that name with an empty state</summary>
    constructor Create(const AName: AnsiString);
    /// <summary>Frees what it recorded</summary>
    destructor Destroy; override;
    /// <summary>The command that the next HandleEvent gives</summary>
    procedure QueueCommand(const ACommand: AnsiString);
    /// <summary>The fake <c>GetName</c>: recorded or answered from the state of the fake</summary>
    function GetName: AnsiString;
    /// <summary>The fake <c>HandleEvent</c>: recorded or answered from the state of the fake</summary>
    function HandleEvent(const AEvent: TD3SysEvent; const ATime: Integer): AnsiString;
    /// <summary>The fake <c>Activate</c>: recorded or answered from the state of the fake</summary>
    function Activate(const AActivate: Boolean; const ATime: Integer): AnsiString;
    /// <summary>The fake <c>HandleNamedEvent</c>: recorded or answered from the state of the fake</summary>
    procedure HandleNamedEvent(const AName: AnsiString);
    /// <summary>The fake <c>StateChanged</c>: recorded or answered from the state of the fake</summary>
    procedure StateChanged(const ATime: Integer; const ARedraw: Boolean);
    /// <summary>The fake <c>SetStateString</c>: recorded or answered from the state of the fake</summary>
    procedure SetStateString(const AName, AValue: AnsiString);
    /// <summary>The fake <c>SetStateInt</c>: recorded or answered from the state of the fake</summary>
    procedure SetStateInt(const AName: AnsiString; const AValue: Integer);
    /// <summary>The fake <c>SetStateFloat</c>: recorded or answered from the state of the fake</summary>
    procedure SetStateFloat(const AName: AnsiString; const AValue: Single);
    /// <summary>The fake <c>GetStateString</c>: recorded or answered from the state of the fake</summary>
    function GetStateString(const AName: AnsiString): AnsiString;
    /// <summary>The fake <c>GetStateInt</c>: recorded or answered from the state of the fake</summary>
    function GetStateInt(const AName: AnsiString): Integer;
    /// <summary>The fake <c>GetStateFloat</c>: recorded or answered from the state of the fake</summary>
    function GetStateFloat(const AName: AnsiString): Single;
    /// <summary>The fake <c>GetStateBool</c>: recorded or answered from the state of the fake</summary>
    function GetStateBool(const AName: AnsiString): Boolean;
    /// <summary>The fake <c>DeleteStateVar</c>: recorded or answered from the state of the fake</summary>
    procedure DeleteStateVar(const AName: AnsiString);
    /// <summary>The fake <c>SetKeyBindingNames</c>: recorded or answered from the state of the fake</summary>
    procedure SetKeyBindingNames;
    /// <summary>The fake <c>Redraw</c>: recorded or answered from the state of the fake</summary>
    procedure Redraw(const ATime: Integer);
    /// <summary>What the fake keeps: Calls</summary>
    property Calls: TStringList read FCalls;
  end;

implementation

uses
  System.SysUtils;

{ TFakeSessionGui }

constructor TFakeSessionGui.Create(const AName: AnsiString);
begin
  inherited Create;
  FName := AName;
  FState := TDictionary<AnsiString, AnsiString>.Create;
  FCommands := TQueue<AnsiString>.Create;
  FCalls := TStringList.Create;
end;

destructor TFakeSessionGui.Destroy;
begin
  FCalls.Free;
  FCommands.Free;
  FState.Free;
  inherited Destroy;
end;

procedure TFakeSessionGui.QueueCommand(const ACommand: AnsiString);
begin
  FCommands.Enqueue(ACommand);
end;

function TFakeSessionGui.GetName: AnsiString;
begin
  Result := FName;
end;

function TFakeSessionGui.HandleEvent(const AEvent: TD3SysEvent; const ATime: Integer): AnsiString;
begin
  FCalls.Add(Format('event %d %d %d at %d', [AEvent.EvType, AEvent.EvValue, AEvent.EvValue2, ATime]));
  Result := '';
  if FCommands.Count > 0 then
    Result := FCommands.Dequeue;
end;

function TFakeSessionGui.Activate(const AActivate: Boolean; const ATime: Integer): AnsiString;
begin
  FCalls.Add(Format('activate %s', [BoolToStr(AActivate, True)]));
  Result := '';
end;

procedure TFakeSessionGui.HandleNamedEvent(const AName: AnsiString);
begin
  FCalls.Add('named ' + string(AName));
end;

procedure TFakeSessionGui.StateChanged(const ATime: Integer; const ARedraw: Boolean);
begin
  FCalls.Add('statechanged');
end;

procedure TFakeSessionGui.SetStateString(const AName, AValue: AnsiString);
begin
  FState.AddOrSetValue(AName, AValue);
end;

procedure TFakeSessionGui.SetStateInt(const AName: AnsiString; const AValue: Integer);
begin
  FState.AddOrSetValue(AName, AnsiString(IntToStr(AValue)));
end;

procedure TFakeSessionGui.SetStateFloat(const AName: AnsiString; const AValue: Single);
begin
  FState.AddOrSetValue(AName, AnsiString(FloatToStr(AValue, TFormatSettings.Invariant)));
end;

function TFakeSessionGui.GetStateString(const AName: AnsiString): AnsiString;
begin
  if not FState.TryGetValue(AName, Result) then
    Result := '';
end;

function TFakeSessionGui.GetStateInt(const AName: AnsiString): Integer;
begin
  Result := StrToIntDef(string(GetStateString(AName)), 0);
end;

function TFakeSessionGui.GetStateFloat(const AName: AnsiString): Single;
begin
  Result := StrToFloatDef(string(GetStateString(AName)), 0, TFormatSettings.Invariant);
end;

function TFakeSessionGui.GetStateBool(const AName: AnsiString): Boolean;
begin
  Result := GetStateInt(AName) <> 0;
end;

procedure TFakeSessionGui.DeleteStateVar(const AName: AnsiString);
begin
  FState.Remove(AName);
end;

procedure TFakeSessionGui.SetKeyBindingNames;
begin
  FCalls.Add('bindings');
end;

procedure TFakeSessionGui.Redraw(const ATime: Integer);
begin
  FCalls.Add(Format('redraw at %d', [ATime]));
end;

end.
