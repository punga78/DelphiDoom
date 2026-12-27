{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 program - a keyboard and a cursor of the    }
{  system that are not real                                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.FakeSystemDevices;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.Input.Types, DelphiDoom.Input.Intf;

type
  /// <summary>
  ///   The keyboard and the cursor of the system in one fake: the cursor in pixels of the screen, no button (the
  ///   window gives them); it counts the starts and the stops
  /// </summary>
  TFakeSystemDevices = class(TInterfacedObject, IKeyboardDevice, IMouseDevice)
  strict private
    FStates: TKeyStates;
    FX: Integer;
    FY: Integer;
    FStarts: Integer;
    FStops: Integer;
  public
    /// <summary>Counts a start</summary>
    procedure Initialize;
    /// <summary>Counts a stop</summary>
    procedure Shutdown;
    /// <summary>The keys set by the test</summary>
    function ReadState(var AStates: TKeyStates): Boolean;
    /// <summary>Nothing</summary>
    procedure SetActive(AActive: Boolean);
    /// <summary>False</summary>
    function IsCapsLockOn: Boolean;
    /// <summary>The cursor set by the test</summary>
    procedure GetPosition(out AX, AY: Integer);
    /// <summary>Moves the cursor</summary>
    procedure SetPosition(AX, AY: Integer);
    /// <summary>False: the buttons come from the window, not from GetKeyState</summary>
    function IsButtonDown(AButton: TMouseButton): Boolean;
    /// <summary>Holds or releases a virtual key</summary>
    procedure SetKey(const AVirtualKey: Integer; const ADown: Boolean);
    /// <summary>The cursor, in pixels of the screen</summary>
    property X: Integer read FX write FX;
    /// <summary>The cursor, in pixels of the screen</summary>
    property Y: Integer read FY write FY;
    /// <summary>How many times a device was started</summary>
    property Starts: Integer read FStarts;
    /// <summary>How many times a device was stopped</summary>
    property Stops: Integer read FStops;
  end;

implementation

{ TFakeSystemDevices }

procedure TFakeSystemDevices.Initialize;
begin
  Inc(FStarts);
end;

procedure TFakeSystemDevices.Shutdown;
begin
  Inc(FStops);
end;

function TFakeSystemDevices.ReadState(var AStates: TKeyStates): Boolean;
begin
  AStates := FStates;
  Result := True;
end;

procedure TFakeSystemDevices.SetActive(AActive: Boolean);
begin
end;

function TFakeSystemDevices.IsCapsLockOn: Boolean;
begin
  Result := False;
end;

procedure TFakeSystemDevices.GetPosition(out AX, AY: Integer);
begin
  AX := FX;
  AY := FY;
end;

procedure TFakeSystemDevices.SetPosition(AX, AY: Integer);
begin
  FX := AX;
  FY := AY;
end;

function TFakeSystemDevices.IsButtonDown(AButton: TMouseButton): Boolean;
begin
  Result := False;
end;

procedure TFakeSystemDevices.SetKey(const AVirtualKey: Integer; const ADown: Boolean);
begin
  if ADown then
    FStates[AVirtualKey] := KEYSTATE_DOWN
  else
    FStates[AVirtualKey] := 0;
end;

end.
