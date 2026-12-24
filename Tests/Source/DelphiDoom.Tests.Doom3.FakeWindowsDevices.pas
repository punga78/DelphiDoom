{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 program - fake keyboard, mouse, screen and  }
{  gate of Framework\Sistema\Input                                             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Doom3.FakeWindowsDevices;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.Input.Types, DelphiDoom.Input.Intf;

type
  /// <summary>Keyboard, mouse, screen of 640 x 480 and gate in one fake that the test drives</summary>
  TFakeWindowsDevices = class(TInterfacedObject, IKeyboardDevice, IMouseDevice, IScreenSize, IInputGate)
  strict private
    FStates: TKeyStates;
    FX: Integer;
    FY: Integer;
    FButtons: array[TMouseButton] of Boolean;
    FAllowed: Boolean;
    FReadable: Boolean;
  public
    /// <summary>The input is allowed, the keyboard readable, the cursor at the centre</summary>
    constructor Create;
    /// <summary>Nothing</summary>
    procedure Initialize;
    /// <summary>Nothing</summary>
    procedure Shutdown;
    /// <summary>The keys set by the test; false when not readable</summary>
    function ReadState(var AStates: TKeyStates): Boolean;
    /// <summary>Nothing</summary>
    procedure SetActive(AActive: Boolean);
    /// <summary>False</summary>
    function IsCapsLockOn: Boolean;
    /// <summary>The cursor set by the test</summary>
    procedure GetPosition(out AX, AY: Integer);
    /// <summary>Moves the cursor</summary>
    procedure SetPosition(AX, AY: Integer);
    /// <summary>The buttons set by the test</summary>
    function IsButtonDown(AButton: TMouseButton): Boolean;
    /// <summary>640</summary>
    function GetWidth: Integer;
    /// <summary>480</summary>
    function GetHeight: Integer;
    /// <summary>Whether the test allows the input</summary>
    function IsInputAllowed: Boolean;
    /// <summary>Holds or releases a virtual key</summary>
    procedure SetKey(const AVirtualKey: Integer; const ADown: Boolean);
    /// <summary>Holds or releases a button</summary>
    procedure SetButton(const AButton: TMouseButton; const ADown: Boolean);
    /// <summary>Whether the input is allowed</summary>
    property Allowed: Boolean read FAllowed write FAllowed;
    /// <summary>Whether the keyboard can be read</summary>
    property Readable: Boolean read FReadable write FReadable;
    /// <summary>The cursor</summary>
    property X: Integer read FX write FX;
    /// <summary>The cursor</summary>
    property Y: Integer read FY write FY;
  end;

implementation

constructor TFakeWindowsDevices.Create;
begin
  inherited Create;
  FAllowed := True;
  FReadable := True;
  FX := 320;
  FY := 240;
end;

procedure TFakeWindowsDevices.Initialize;
begin
end;

procedure TFakeWindowsDevices.Shutdown;
begin
end;

function TFakeWindowsDevices.ReadState(var AStates: TKeyStates): Boolean;
begin
  Result := FReadable;
  if Result then
    AStates := FStates;
end;

procedure TFakeWindowsDevices.SetActive(AActive: Boolean);
begin
end;

function TFakeWindowsDevices.IsCapsLockOn: Boolean;
begin
  Result := False;
end;

procedure TFakeWindowsDevices.GetPosition(out AX, AY: Integer);
begin
  AX := FX;
  AY := FY;
end;

procedure TFakeWindowsDevices.SetPosition(AX, AY: Integer);
begin
  FX := AX;
  FY := AY;
end;

function TFakeWindowsDevices.IsButtonDown(AButton: TMouseButton): Boolean;
begin
  Result := FButtons[AButton];
end;

function TFakeWindowsDevices.GetWidth: Integer;
begin
  Result := 640;
end;

function TFakeWindowsDevices.GetHeight: Integer;
begin
  Result := 480;
end;

function TFakeWindowsDevices.IsInputAllowed: Boolean;
begin
  Result := FAllowed;
end;

procedure TFakeWindowsDevices.SetKey(const AVirtualKey: Integer; const ADown: Boolean);
begin
  if ADown then
    FStates[AVirtualKey] := KEYSTATE_DOWN
  else
    FStates[AVirtualKey] := 0;
end;

procedure TFakeWindowsDevices.SetButton(const AButton: TMouseButton; const ADown: Boolean);
begin
  FButtons[AButton] := ADown;
end;

end.
